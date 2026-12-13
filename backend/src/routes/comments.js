const express = require('express');
const { v4: uuidv4 } = require('uuid');
const db = require('../database/db');
const { authenticate, optionalAuth } = require('../middleware/auth');
const { sendPushToUser } = require('../utils/fcm');

const router = express.Router();

// Helper to create notifications
async function createNotification(conn, { userId, type, title, message, actorId, targetType, targetId }) {
  if (userId === actorId) return; // Don't notify self
  const id = uuidv4();
  await conn.query(
    `INSERT INTO notifications (id, user_id, type, title, message, actor_id, target_type, target_id)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [id, userId, type, title, message, actorId || null, targetType || null, targetId || null]
  );
  return {
    id,
    userId,
    type,
    title,
    message,
    actorId,
    targetType,
    targetId,
  };
}

// ─── GET /api/v1/comments/thread/:threadId ────────────────────────────
// Get comments for a thread with nested replies
router.get('/thread/:threadId', optionalAuth, async (req, res, next) => {
  try {
    const { threadId } = req.params;
    const { sort = 'score' } = req.query;

    let orderClause = 'c.is_accepted DESC, ';
    if (sort === 'score') {
      orderClause += '(c.upvotes - c.downvotes) DESC, c.created_at ASC';
    } else {
      orderClause += 'c.created_at ASC';
    }

    let query = `
      SELECT 
        c.id, c.thread_id, c.author_id, c.parent_id, c.content,
        c.is_anonymous, c.is_accepted, c.is_edited, c.is_deleted,
        c.upvotes, c.downvotes, c.depth, c.created_at,
        CASE 
          WHEN c.is_deleted = 1 THEN '[Komentar telah dihapus]'
          ELSE c.content 
        END as display_content,
        CASE 
          WHEN c.is_anonymous = 1 THEN 'Mahasiswa Anonim'
          ELSE u.full_name 
        END as author_name,
        CASE 
          WHEN c.is_anonymous = 1 THEN NULL
          ELSE u.username 
        END as author_username,
        CASE 
          WHEN c.is_anonymous = 1 THEN NULL
          ELSE u.avatar_url 
        END as author_avatar
    `;
    const params = [threadId];

    if (req.user) {
      query += `,
        (SELECT value FROM votes WHERE target_type = 'comment' AND target_id = c.id AND user_id = ?) as user_vote
      `;
      params.unshift(req.user.id);
    }

    query += `
      FROM comments c
      JOIN users u ON c.author_id = u.id
      WHERE c.thread_id = ?
      ORDER BY ${orderClause}
    `;

    const [rows] = await db.query(query, params);

    // Build hierarchical tree (depth 0 with nested replies)
    const commentMap = {};
    const rootComments = [];

    rows.forEach((item) => {
      commentMap[item.id] = { ...item, replies: [] };
    });

    rows.forEach((item) => {
      if (item.parent_id && commentMap[item.parent_id]) {
        commentMap[item.parent_id].replies.push(commentMap[item.id]);
      } else if (!item.parent_id) {
        rootComments.push(commentMap[item.id]);
      }
    });

    res.json({ success: true, data: rootComments });
  } catch (err) {
    next(err);
  }
});

// ─── POST /api/v1/comments ────────────────────────────────────────────
// Create comment or reply
router.post('/', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { thread_id, content, parent_id, is_anonymous = false } = req.body;

    if (!thread_id || !content || !content.trim()) {
      return res.status(400).json({ success: false, error: 'thread_id dan content wajib diisi' });
    }

    // Check thread
    const [threads] = await conn.query(
      'SELECT id, author_id, title FROM threads WHERE id = ? AND is_deleted = 0',
      [thread_id]
    );
    if (!threads.length) {
      return res.status(404).json({ success: false, error: 'Utas tidak ditemukan' });
    }
    const thread = threads[0];

    // Determine depth
    let depth = 0;
    let parentComment = null;
    if (parent_id) {
      const [parents] = await conn.query(
        'SELECT id, depth, author_id FROM comments WHERE id = ? AND is_deleted = 0',
        [parent_id]
      );
      if (!parents.length) {
        return res.status(404).json({ success: false, error: 'Komentar induk tidak ditemukan' });
      }
      parentComment = parents[0];
      if (parentComment.depth >= 2) {
        return res.status(400).json({
          success: false,
          error: 'Balasan komentar dibatasi maksimal 2 tingkat',
        });
      }
      depth = parentComment.depth + 1;
    }

    await conn.beginTransaction();

    const commentId = uuidv4();
    await conn.query(
      `INSERT INTO comments 
       (id, thread_id, author_id, parent_id, content, is_anonymous, depth)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        commentId,
        thread_id,
        req.user.id,
        parent_id || null,
        content.trim(),
        is_anonymous === true || is_anonymous === 'true' ? 1 : 0,
        depth,
      ]
    );

    // Increment thread comment_count
    await conn.query(
      'UPDATE threads SET comment_count = comment_count + 1 WHERE id = ?',
      [thread_id]
    );

    // Send notification
    const [actorUser] = await conn.query('SELECT full_name FROM users WHERE id = ?', [req.user.id]);
    const actorName = is_anonymous ? 'Mahasiswa Anonim' : actorUser[0]?.full_name || 'Seseorang';

    let notificationPayload = null;
    if (parentComment) {
      // Notify parent comment author (reply)
      notificationPayload = await createNotification(conn, {
        userId: parentComment.author_id,
        type: 'reply',
        title: 'Balasan Baru',
        message: `${actorName} membalas komentar Anda di "${thread.title}"`,
        actorId: req.user.id,
        targetType: 'thread',
        targetId: thread_id,
      });
    } else {
      // Notify thread author (new comment)
      notificationPayload = await createNotification(conn, {
        userId: thread.author_id,
        type: 'comment',
        title: 'Komentar Baru',
        message: `${actorName} mengomentari utas Anda: "${thread.title}"`,
        actorId: req.user.id,
        targetType: 'thread',
        targetId: thread_id,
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

    const [newComment] = await db.query(
      `SELECT c.*, u.full_name as author_name, u.avatar_url as author_avatar
       FROM comments c
       JOIN users u ON c.author_id = u.id
       WHERE c.id = ?`,
      [commentId]
    );

    res.status(201).json({
      success: true,
      message: 'Komentar berhasil dikirim',
      data: newComment[0],
    });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

// ─── PUT /api/v1/comments/:id ─────────────────────────────────────────
// Update comment (author only)
router.put('/:id', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;
    const { content } = req.body;

    if (!content || !content.trim()) {
      return res.status(400).json({ success: false, error: 'Isi komentar wajib diisi' });
    }

    const [comment] = await db.query(
      'SELECT author_id FROM comments WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!comment.length) {
      return res.status(404).json({ success: false, error: 'Komentar tidak ditemukan' });
    }
    if (comment[0].author_id !== req.user.id) {
      return res.status(403).json({ success: false, error: 'Hanya pembuat yang dapat mengedit komentar' });
    }

    await db.query(
      'UPDATE comments SET content = ?, is_edited = 1 WHERE id = ?',
      [content.trim(), id]
    );

    res.json({ success: true, message: 'Komentar berhasil diperbarui' });
  } catch (err) {
    next(err);
  }
});

// ─── DELETE /api/v1/comments/:id ──────────────────────────────────────
// Soft delete comment
router.delete('/:id', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { id } = req.params;

    const [comment] = await conn.query(
      `SELECT c.author_id, c.thread_id, t.community_id, cm.role
       FROM comments c
       JOIN threads t ON c.thread_id = t.id
       LEFT JOIN community_members cm ON cm.community_id = t.community_id AND cm.user_id = ?
       WHERE c.id = ? AND c.is_deleted = 0`,
      [req.user.id, id]
    );

    if (!comment.length) {
      return res.status(404).json({ success: false, error: 'Komentar tidak ditemukan' });
    }

    const { author_id, thread_id, role } = comment[0];
    const canDelete = author_id === req.user.id || role === 'moderator' || role === 'creator';

    if (!canDelete) {
      return res.status(403).json({
        success: false,
        error: 'Anda tidak memiliki wewenang untuk menghapus komentar ini',
      });
    }

    await conn.beginTransaction();

    await conn.query('UPDATE comments SET is_deleted = 1 WHERE id = ?', [id]);
    await conn.query(
      'UPDATE threads SET comment_count = GREATEST(0, comment_count - 1) WHERE id = ?',
      [thread_id]
    );

    await conn.commit();
    res.json({ success: true, message: 'Komentar berhasil dihapus' });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

// ─── POST /api/v1/comments/:id/vote ───────────────────────────────────
// Vote on comment
router.post('/:id/vote', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { id } = req.params;
    const { value } = req.body;

    if (![1, -1].includes(value)) {
      return res.status(400).json({ success: false, error: 'Nilai vote harus 1 atau -1' });
    }

    const [comment] = await conn.query(
      'SELECT author_id FROM comments WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!comment.length) {
      return res.status(404).json({ success: false, error: 'Komentar tidak ditemukan' });
    }
    if (comment[0].author_id === req.user.id) {
      return res.status(400).json({ success: false, error: 'Tidak dapat vote komentar sendiri' });
    }

    await conn.beginTransaction();

    const [existing] = await conn.query(
      'SELECT id, value FROM votes WHERE user_id = ? AND target_type = \'comment\' AND target_id = ?',
      [req.user.id, id]
    );

    if (existing.length > 0) {
      const oldVal = existing[0].value;
      if (oldVal === value) {
        await conn.query('DELETE FROM votes WHERE id = ?', [existing[0].id]);
        if (value === 1) {
          await conn.query('UPDATE comments SET upvotes = GREATEST(0, upvotes - 1) WHERE id = ?', [id]);
        } else {
          await conn.query('UPDATE comments SET downvotes = GREATEST(0, downvotes - 1) WHERE id = ?', [id]);
        }
      } else {
        await conn.query('UPDATE votes SET value = ? WHERE id = ?', [value, existing[0].id]);
        if (value === 1) {
          await conn.query(
            'UPDATE comments SET upvotes = upvotes + 1, downvotes = GREATEST(0, downvotes - 1) WHERE id = ?',
            [id]
          );
        } else {
          await conn.query(
            'UPDATE comments SET downvotes = downvotes + 1, upvotes = GREATEST(0, upvotes - 1) WHERE id = ?',
            [id]
          );
        }
      }
    } else {
      await conn.query(
        'INSERT INTO votes (id, user_id, target_type, target_id, value) VALUES (?, ?, \'comment\', ?, ?)',
        [uuidv4(), req.user.id, id, value]
      );
      if (value === 1) {
        await conn.query('UPDATE comments SET upvotes = upvotes + 1 WHERE id = ?', [id]);
      } else {
        await conn.query('UPDATE comments SET downvotes = downvotes + 1 WHERE id = ?', [id]);
      }
    }

    await conn.commit();

    const [updated] = await db.query(
      'SELECT upvotes, downvotes FROM comments WHERE id = ?',
      [id]
    );
    const [myVote] = await db.query(
      'SELECT value FROM votes WHERE user_id = ? AND target_type = \'comment\' AND target_id = ?',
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

// ─── POST /api/v1/comments/:id/accept ─────────────────────────────────
// Mark as accepted answer (thread author only)
router.post('/:id/accept', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { id } = req.params;

    const [rows] = await conn.query(
      `SELECT c.id, c.thread_id, c.author_id as comment_author_id, c.is_accepted,
              t.author_id as thread_author_id, t.title as thread_title
       FROM comments c
       JOIN threads t ON c.thread_id = t.id
       WHERE c.id = ? AND c.is_deleted = 0`,
      [id]
    );

    if (!rows.length) {
      return res.status(404).json({ success: false, error: 'Komentar tidak ditemukan' });
    }

    const { thread_id, comment_author_id, is_accepted, thread_author_id, thread_title } = rows[0];

    if (thread_author_id !== req.user.id) {
      return res.status(403).json({
        success: false,
        error: 'Hanya pembuat utas yang dapat menandai jawaban terbaik',
      });
    }

    await conn.beginTransaction();

    let notificationPayload = null;
    if (is_accepted === 1) {
      // Unmark
      await conn.query('UPDATE comments SET is_accepted = 0 WHERE id = ?', [id]);
    } else {
      // Unmark any previously accepted comment in this thread
      await conn.query('UPDATE comments SET is_accepted = 0 WHERE thread_id = ?', [thread_id]);
      // Mark this comment
      await conn.query('UPDATE comments SET is_accepted = 1 WHERE id = ?', [id]);

      // Notify comment author
      notificationPayload = await createNotification(conn, {
        userId: comment_author_id,
        type: 'accepted_answer',
        title: 'Jawaban Terbaik!',
        message: `Komentar Anda ditandai sebagai jawaban terbaik di utas "${thread_title}"`,
        actorId: req.user.id,
        targetType: 'thread',
        targetId: thread_id,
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

    res.json({
      success: true,
      message: is_accepted === 1 ? 'Tanda jawaban terbaik dihapus' : 'Komentar ditandai sebagai jawaban terbaik',
      data: { is_accepted: is_accepted === 1 ? 0 : 1 },
    });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

module.exports = router;
