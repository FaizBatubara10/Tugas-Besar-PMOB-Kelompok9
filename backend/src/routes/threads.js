const express = require('express');
const { v4: uuidv4 } = require('uuid');
const db = require('../database/db');
const { authenticate, optionalAuth } = require('../middleware/auth');
const { uploadPhotos, storeFile } = require('../middleware/upload');
const { notifyOnce, actorNameOf } = require('../utils/notify');
const { sendPushToUser } = require('../utils/fcm');

const router = express.Router();

// ─── GET /api/v1/threads ──────────────────────────────────────────────
// List threads (paginated, sorted, filtered)
router.get('/', optionalAuth, async (req, res, next) => {
  try {
    const page = Math.max(1, parseInt(req.query.page || '1', 10));
    const limit = Math.min(20, Math.max(1, parseInt(req.query.limit || '20', 10)));
    const offset = (page - 1) * limit;

    const { community_id, q, sort = 'newest', feed, mine, author, liked } = req.query;
    const conditions = ['t.is_deleted = 0', '(c.id IS NULL OR c.is_deleted = 0)'];
    const params = [];

    // community_id=umum -> hanya utas umum (tanpa komunitas)
    if (community_id === 'umum') {
      conditions.push('t.community_id IS NULL');
    } else if (community_id) {
      conditions.push('t.community_id = ?');
      params.push(community_id);
    }

    // mine=1 -> semua utas milik pengguna yang login (untuk Profil sendiri)
    if (mine === '1') {
      if (req.user) {
        conditions.push('t.author_id = ?');
        params.push(req.user.id);
      } else {
        conditions.push('1 = 0');
      }
    }

    // liked=1 -> utas yang di-upvote pengguna yang login (tab Favorit di Profil).
    if (liked === '1') {
      if (req.user) {
        conditions.push(
          "t.id IN (SELECT target_id FROM votes WHERE target_type = 'thread' AND user_id = ? AND value = 1)",
        );
        params.push(req.user.id);
      } else {
        conditions.push('1 = 0');
      }
    }

    // author=<username> -> utas publik milik pengguna itu (profil pengguna lain).
    // Utas anonim tidak pernah ikut, supaya identitas penulis anonim aman.
    if (author) {
      conditions.push('t.is_anonymous = 0');
      conditions.push('t.author_id = (SELECT id FROM users WHERE username = ?)');
      params.push(String(author).trim().toLowerCase());
    }

    if (q) {
      conditions.push('(t.title LIKE ? OR t.content LIKE ?)');
      params.push(`%${q}%`, `%${q}%`);
    }

    // Tab "Untuk Anda" (komunitas & user yang diikuti)
    if (feed === 'for_you' && req.user) {
      conditions.push(`(
        t.community_id IN (SELECT community_id FROM community_members WHERE user_id = ?)
        OR t.author_id IN (SELECT following_id FROM user_follows WHERE follower_id = ?)
      )`);
      params.push(req.user.id, req.user.id);
    }

    // Filter "Belum Terjawab"
    if (sort === 'unanswered') {
      conditions.push('NOT EXISTS (SELECT 1 FROM comments cx WHERE cx.thread_id = t.id AND cx.is_deleted = 0)');
    }

    const whereClause = conditions.join(' AND ');

    // Sorting
    let orderClause = 't.is_pinned DESC, ';
    if (sort === 'popular') {
      orderClause += '(t.upvotes - t.downvotes) DESC, t.created_at DESC';
    } else {
      orderClause += 't.created_at DESC';
    }

    // Count
    const [countRows] = await db.query(
      `SELECT COUNT(*) as total 
       FROM threads t
       LEFT JOIN communities c ON t.community_id = c.id
       WHERE ${whereClause}`,
      params
    );
    const total = countRows[0].total;

    // Fetch threads
    let selectQuery = `
      SELECT 
        t.id, t.title, t.content, t.community_id, t.is_anonymous,
        CASE WHEN t.is_anonymous = 1 THEN NULL ELSE t.author_id END AS author_id,
        t.is_pinned, t.is_edited, t.upvotes, t.downvotes,
        (SELECT COUNT(*) FROM comments cm WHERE cm.thread_id = t.id AND cm.is_deleted = 0) AS comment_count,
        t.created_at, t.updated_at,
        c.name as community_name,
        CASE 
          WHEN t.is_anonymous = 1 THEN 'Mahasiswa Anonim'
          ELSE u.full_name 
        END as author_name,
        CASE 
          WHEN t.is_anonymous = 1 THEN NULL
          ELSE u.username 
        END as author_username,
        CASE 
          WHEN t.is_anonymous = 1 THEN NULL
          ELSE u.avatar_url 
        END as author_avatar
    `;

    const queryParams = [...params];

    if (req.user) {
      selectQuery += `,
        (SELECT value FROM votes WHERE target_type = 'thread' AND target_id = t.id AND user_id = ?) as user_vote,
        (SELECT 1 FROM user_follows WHERE follower_id = ? AND following_id = t.author_id) as is_followed
      `;
      queryParams.unshift(req.user.id, req.user.id);
    }

    selectQuery += `
      FROM threads t
      LEFT JOIN communities c ON t.community_id = c.id
      JOIN users u ON t.author_id = u.id
      WHERE ${whereClause}
      ORDER BY ${orderClause}
      LIMIT ? OFFSET ?
    `;
    queryParams.push(limit, offset);

    const [threads] = await db.query(selectQuery, queryParams);

    // Attach photos
    if (threads.length > 0) {
      const threadIds = threads.map((t) => t.id);
      const [photos] = await db.query(
        `SELECT thread_id, url FROM thread_photos 
         WHERE thread_id IN (?) ORDER BY position ASC`,
        [threadIds]
      );
      const photoMap = {};
      photos.forEach((p) => {
        if (!photoMap[p.thread_id]) photoMap[p.thread_id] = [];
        photoMap[p.thread_id].push(p.url);
      });
      threads.forEach((t) => {
        t.photos = photoMap[t.id] || [];
      });
    }

    res.json({
      success: true,
      data: threads,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    });
  } catch (err) {
    next(err);
  }
});

// ─── GET /api/v1/threads/:id ──────────────────────────────────────────
// Get single thread detail
router.get('/:id', optionalAuth, async (req, res, next) => {
  try {
    const { id } = req.params;

    let query = `
      SELECT 
        t.id, t.title, t.content, t.community_id, t.is_anonymous,
        CASE WHEN t.is_anonymous = 1 THEN NULL ELSE t.author_id END AS author_id,
        t.is_pinned, t.is_edited, t.upvotes, t.downvotes,
        (SELECT COUNT(*) FROM comments cm WHERE cm.thread_id = t.id AND cm.is_deleted = 0) AS comment_count,
        t.created_at, t.updated_at,
        c.name as community_name,
        CASE 
          WHEN t.is_anonymous = 1 THEN 'Mahasiswa Anonim'
          ELSE u.full_name 
        END as author_name,
        CASE 
          WHEN t.is_anonymous = 1 THEN NULL
          ELSE u.username 
        END as author_username,
        CASE 
          WHEN t.is_anonymous = 1 THEN NULL
          ELSE u.avatar_url 
        END as author_avatar
    `;
    const params = [id];

    if (req.user) {
      query += `,
        (SELECT value FROM votes WHERE target_type = 'thread' AND target_id = t.id AND user_id = ?) as user_vote,
        (SELECT role FROM community_members WHERE community_id = t.community_id AND user_id = ?) as user_community_role,
        (SELECT 1 FROM user_follows WHERE follower_id = ? AND following_id = t.author_id) as is_followed
      `;
      params.unshift(req.user.id, req.user.id, req.user.id);
    }

    query += `
      FROM threads t
      LEFT JOIN communities c ON t.community_id = c.id
      JOIN users u ON t.author_id = u.id
      WHERE t.id = ? AND t.is_deleted = 0
    `;

    const [rows] = await db.query(query, params);
    if (!rows.length) {
      return res.status(404).json({ success: false, error: 'Utas tidak ditemukan' });
    }

    const thread = rows[0];

    // Photos
    const [photos] = await db.query(
      'SELECT url FROM thread_photos WHERE thread_id = ? ORDER BY position ASC',
      [id]
    );
    thread.photos = photos.map((p) => p.url);

    res.json({ success: true, data: thread });
  } catch (err) {
    next(err);
  }
});

// ─── POST /api/v1/threads ─────────────────────────────────────────────
// Create new thread (auth required, supports up to 3 photos)
router.post('/', authenticate, uploadPhotos, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    // community_id bersifat opsional: tanpa komunitas = utas umum.
    const { title, content, is_anonymous = false } = req.body;
    const community_id = req.body.community_id || null;

    if (!title || !content) {
      return res.status(400).json({
        success: false,
        error: 'Judul dan isi utas wajib diisi',
      });
    }

    if (title.trim().length < 5 || title.trim().length > 150) {
      return res.status(400).json({
        success: false,
        error: 'Judul utas harus antara 5 hingga 150 karakter',
      });
    }

    if (community_id) {
      const [comm] = await conn.query(
        'SELECT id FROM communities WHERE id = ? AND is_deleted = 0',
        [community_id]
      );
      if (!comm.length) {
        return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan' });
      }
    }

    await conn.beginTransaction();

    const threadId = uuidv4();
    const insertParams = [
      threadId,
      title.trim(),
      content.trim(),
      community_id,
      req.user.id,
      is_anonymous === 'true' || is_anonymous === true ? 1 : 0,
    ];
    try {
      await conn.query(
        `INSERT INTO threads (id, title, content, community_id, author_id, is_anonymous)
         VALUES (?, ?, ?, ?, ?, ?)`,
        insertParams
      );
    } catch (insertErr) {
      if (insertErr && insertErr.code === 'ER_BAD_NULL_ERROR') {
        await conn.query(
          'ALTER TABLE threads MODIFY COLUMN community_id CHAR(36) DEFAULT NULL'
        );
        await conn.query(
          `INSERT INTO threads (id, title, content, community_id, author_id, is_anonymous)
           VALUES (?, ?, ?, ?, ?, ?)`,
          insertParams
        );
      } else {
        throw insertErr;
      }
    }

    // Save photos if any
    if (req.files && req.files.length > 0) {
      for (let i = 0; i < req.files.length; i++) {
        const photoUrl = await storeFile(req.files[i]);
        await conn.query(
          'INSERT INTO thread_photos (id, thread_id, url, position) VALUES (?, ?, ?, ?)',
          [uuidv4(), threadId, photoUrl, i]
        );
      }
    }

    await conn.commit();

    const [newThread] = await db.query(
      `SELECT t.*, c.name as community_name 
       FROM threads t 
       LEFT JOIN communities c ON t.community_id = c.id 
       WHERE t.id = ?`,
      [threadId]
    );

    res.status(201).json({
      success: true,
      message: 'Utas berhasil dibuat',
      data: newThread[0],
    });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

// ─── PUT /api/v1/threads/:id ──────────────────────────────────────────
// Update thread (author only)
router.put('/:id', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;
    const { title, content } = req.body;

    const [thread] = await db.query(
      'SELECT author_id FROM threads WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!thread.length) {
      return res.status(404).json({ success: false, error: 'Utas tidak ditemukan' });
    }
    if (thread[0].author_id !== req.user.id) {
      return res.status(403).json({ success: false, error: 'Hanya pembuat yang dapat mengedit utas' });
    }

    await db.query(
      `UPDATE threads SET 
         title = COALESCE(?, title),
         content = COALESCE(?, content),
         is_edited = 1
       WHERE id = ?`,
      [title, content, id]
    );

    res.json({ success: true, message: 'Utas berhasil diperbarui' });
  } catch (err) {
    next(err);
  }
});

// ─── DELETE /api/v1/threads/:id ───────────────────────────────────────
// Soft delete thread (author, moderator, or community creator)
router.delete('/:id', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;

    const [rows] = await db.query(
      `SELECT t.author_id, t.community_id, cm.role as user_role
       FROM threads t
       LEFT JOIN community_members cm ON cm.community_id = t.community_id AND cm.user_id = ?
       WHERE t.id = ? AND t.is_deleted = 0`,
      [req.user.id, id]
    );

    if (!rows.length) {
      return res.status(404).json({ success: false, error: 'Utas tidak ditemukan' });
    }

    const { author_id, user_role } = rows[0];
    const canDelete =
      author_id === req.user.id ||
      user_role === 'moderator' ||
      user_role === 'creator';

    if (!canDelete) {
      return res.status(403).json({
        success: false,
        error: 'Anda tidak memiliki wewenang untuk menghapus utas ini',
      });
    }

    await db.query('UPDATE threads SET is_deleted = 1 WHERE id = ?', [id]);
    res.json({ success: true, message: 'Utas berhasil dihapus' });
  } catch (err) {
    next(err);
  }
});

// ─── POST /api/v1/threads/:id/pin ─────────────────────────────────────
// Pin thread (moderator/creator only)
router.post('/:id/pin', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { id } = req.params;

    const [rows] = await conn.query(
      `SELECT t.community_id, cm.role
       FROM threads t
       JOIN community_members cm ON cm.community_id = t.community_id AND cm.user_id = ?
       WHERE t.id = ? AND t.is_deleted = 0`,
      [req.user.id, id]
    );

    if (!rows.length || (rows[0].role !== 'moderator' && rows[0].role !== 'creator')) {
      return res.status(403).json({ success: false, error: 'Hanya moderator yang dapat menyematkan utas' });
    }

    const { community_id } = rows[0];

    await conn.beginTransaction();

    // Unpin other threads in the community
    await conn.query(
      'UPDATE threads SET is_pinned = 0 WHERE community_id = ?',
      [community_id]
    );

    // Pin this thread
    await conn.query('UPDATE threads SET is_pinned = 1 WHERE id = ?', [id]);

    // Beri tahu penulis utas bahwa utasnya disematkan
    const [pinned] = await conn.query(
      'SELECT author_id, title FROM threads WHERE id = ?',
      [id]
    );
    let notificationPayload = null;
    if (pinned.length) {
      const actorName = await actorNameOf(conn, req.user.id);
      notificationPayload = await notifyOnce(conn, {
        userId: pinned[0].author_id,
        type: 'pinned',
        title: 'Utas Disematkan',
        message: `${actorName} menyematkan utas Anda: "${pinned[0].title}"`,
        actorId: req.user.id,
        targetType: 'thread',
        targetId: id,
      });
    }

    await conn.commit();
    if (notificationPayload) {
      await sendPushToUser(db, notificationPayload.userId, {
        title: notificationPayload.title,
        body: notificationPayload.message,
        notificationId: notificationPayload.id,
        targetType: notificationPayload.targetType,
        targetId: notificationPayload.targetId,
      });
    }
    res.json({ success: true, message: 'Utas berhasil disematkan' });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

// ─── DELETE /api/v1/threads/:id/pin ───────────────────────────────────
// Unpin thread (moderator/creator only)
router.delete('/:id/pin', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;

    const [rows] = await db.query(
      `SELECT cm.role
       FROM threads t
       JOIN community_members cm ON cm.community_id = t.community_id AND cm.user_id = ?
       WHERE t.id = ? AND t.is_deleted = 0`,
      [req.user.id, id]
    );

    if (!rows.length || (rows[0].role !== 'moderator' && rows[0].role !== 'creator')) {
      return res.status(403).json({ success: false, error: 'Hanya moderator yang dapat melepas sematan utas' });
    }

    await db.query('UPDATE threads SET is_pinned = 0 WHERE id = ?', [id]);
    res.json({ success: true, message: 'Sematan utas berhasil dilepas' });
  } catch (err) {
    next(err);
  }
});

// ─── POST /api/v1/threads/:id/vote ────────────────────────────────────
// Vote on thread (+1 or -1)
router.post('/:id/vote', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { id } = req.params;
    const { value } = req.body; // 1 or -1

    if (![1, -1].includes(value)) {
      return res.status(400).json({ success: false, error: 'Nilai vote harus 1 atau -1' });
    }

    const [thread] = await conn.query(
      'SELECT author_id, title FROM threads WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!thread.length) {
      return res.status(404).json({ success: false, error: 'Utas tidak ditemukan' });
    }
    if (thread[0].author_id === req.user.id) {
      return res.status(400).json({ success: false, error: 'Tidak dapat vote konten milik sendiri' });
    }

    await conn.beginTransaction();
    let becameUpvote = false; // true jika user baru saja memberi upvote

    const [existing] = await conn.query(
      'SELECT id, value FROM votes WHERE user_id = ? AND target_type = \'thread\' AND target_id = ?',
      [req.user.id, id]
    );

    if (existing.length > 0) {
      const oldVal = existing[0].value;
      if (oldVal === value) {
        // Cancel vote
        await conn.query('DELETE FROM votes WHERE id = ?', [existing[0].id]);
        if (value === 1) {
          await conn.query('UPDATE threads SET upvotes = GREATEST(0, upvotes - 1) WHERE id = ?', [id]);
        } else {
          await conn.query('UPDATE threads SET downvotes = GREATEST(0, downvotes - 1) WHERE id = ?', [id]);
        }
      } else {
        // Switch vote
        await conn.query('UPDATE votes SET value = ? WHERE id = ?', [value, existing[0].id]);
        if (value === 1) {
          becameUpvote = true;
          await conn.query(
            'UPDATE threads SET upvotes = upvotes + 1, downvotes = GREATEST(0, downvotes - 1) WHERE id = ?',
            [id]
          );
        } else {
          await conn.query(
            'UPDATE threads SET downvotes = downvotes + 1, upvotes = GREATEST(0, upvotes - 1) WHERE id = ?',
            [id]
          );
        }
      }
    } else {
      // New vote
      await conn.query(
        'INSERT INTO votes (id, user_id, target_type, target_id, value) VALUES (?, ?, \'thread\', ?, ?)',
        [uuidv4(), req.user.id, id, value]
      );
      if (value === 1) {
        becameUpvote = true;
        await conn.query('UPDATE threads SET upvotes = upvotes + 1 WHERE id = ?', [id]);
      } else {
        await conn.query('UPDATE threads SET downvotes = downvotes + 1 WHERE id = ?', [id]);
      }
    }

    let notificationPayload = null;
    if (becameUpvote) {
      const actorName = await actorNameOf(conn, req.user.id);
      notificationPayload = await notifyOnce(conn, {
        userId: thread[0].author_id,
        type: 'upvote',
        title: 'Utas Disukai',
        message: `${actorName} menyukai utas Anda: "${thread[0].title}"`,
        actorId: req.user.id,
        targetType: 'thread',
        targetId: id,
      });
    }

    await conn.commit();

    if (notificationPayload) {
      await sendPushToUser(db, notificationPayload.userId, {
        title: notificationPayload.title,
        body: notificationPayload.message,
        notificationId: notificationPayload.id,
        targetType: notificationPayload.targetType,
        targetId: notificationPayload.targetId,
      });
    }

    const [updated] = await db.query(
      'SELECT upvotes, downvotes FROM threads WHERE id = ?',
      [id]
    );

    const [myVote] = await db.query(
      'SELECT value FROM votes WHERE user_id = ? AND target_type = \'thread\' AND target_id = ?',
      [req.user.id, id]
    );

    res.json({
      success: true,
      data: {
        upvotes: updated[0].upvotes,
        downvotes: updated[0].downvotes,
        user_vote: myVote.length ? myVote[0].value : null,
      },
    });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

module.exports = router;