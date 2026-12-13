const express = require('express');
const { v4: uuidv4 } = require('uuid');
const db = require('../database/db');
const { authenticate } = require('../middleware/auth');
const { sendPushToUser } = require('../utils/fcm');

const router = express.Router();

// Helper to create notifications
async function createNotification(conn, { userId, type, title, message, actorId, targetType, targetId }) {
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

// ─── POST /api/v1/reports ─────────────────────────────────────────────
// Submit a report on thread or comment (Workflow FR-04)
router.post('/', authenticate, async (req, res, next) => {
  try {
    const { target_type, target_id, reason, description } = req.body;

    // 1. Validation: target_type must be thread or comment
    if (!['thread', 'comment'].includes(target_type)) {
      return res.status(400).json({
        success: false,
        error: 'Tipe target laporan harus "thread" atau "comment"',
      });
    }

    if (!target_id) {
      return res.status(400).json({ success: false, error: 'target_id wajib disertakan' });
    }

    // 2. Reason validation
    const validReasons = ['spam', 'hoaks', 'sara', 'pelecehan', 'mendesak', 'lainnya'];
    if (!validReasons.includes(reason)) {
      return res.status(400).json({
        success: false,
        error: `Alasan harus salah satu dari: ${validReasons.join(', ')}`,
      });
    }

    // 3. Description mandatory if reason == 'lainnya', max 300 chars
    if (reason === 'lainnya' && (!description || !description.trim())) {
      return res.status(400).json({
        success: false,
        error: 'Keterangan wajib diisi apabila memilih alasan "Lainnya"',
      });
    }

    if (description && description.trim().length > 300) {
      return res.status(400).json({
        success: false,
        error: 'Keterangan maksimal 300 karakter',
      });
    }

    // 4. Duplicate report prevention
    const [existingReport] = await db.query(
      `SELECT id FROM reports 
       WHERE reporter_id = ? AND target_type = ? AND target_id = ?`,
      [req.user.id, target_type, target_id]
    );
    if (existingReport.length > 0) {
      return res.status(400).json({
        success: false,
        error: 'Anda sudah pernah melaporkan konten ini sebelumnya',
      });
    }

    // 5. Find community_id from target
    let communityId = null;
    if (target_type === 'thread') {
      const [t] = await db.query('SELECT community_id FROM threads WHERE id = ?', [target_id]);
      if (!t.length) return res.status(404).json({ success: false, error: 'Utas tidak ditemukan' });
      communityId = t[0].community_id;
    } else {
      const [c] = await db.query(
        `SELECT t.community_id 
         FROM comments cm 
         JOIN threads t ON cm.thread_id = t.id 
         WHERE cm.id = ?`,
        [target_id]
      );
      if (!c.length) return res.status(404).json({ success: false, error: 'Komentar tidak ditemukan' });
      communityId = c[0].community_id;
    }

    const reportId = uuidv4();
    await db.query(
      `INSERT INTO reports (id, reporter_id, community_id, target_type, target_id, reason, description, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'menunggu')`,
      [reportId, req.user.id, communityId, target_type, target_id, reason, description ? description.trim() : null]
    );

    res.status(201).json({
      success: true,
      message: 'Laporan berhasil dikirim dan sedang menunggu peninjauan moderator',
      data: { report_id: reportId, status: 'menunggu' },
    });
  } catch (err) {
    next(err);
  }
});

// ─── GET /api/v1/reports/mine ─────────────────────────────────────────
// List reports filed by current user (Laporan Saya)
router.get('/mine', authenticate, async (req, res, next) => {
  try {
    const page = Math.max(1, parseInt(req.query.page || '1', 10));
    const limit = Math.min(20, Math.max(1, parseInt(req.query.limit || '20', 10)));
    const offset = (page - 1) * limit;

    const [countRows] = await db.query(
      'SELECT COUNT(*) as total FROM reports WHERE reporter_id = ?',
      [req.user.id]
    );
    const total = countRows[0].total;

    const [reports] = await db.query(
      `SELECT 
        r.id, r.target_type, r.target_id, r.reason, r.description,
        r.status, r.moderator_note, r.created_at, r.updated_at,
        c.name as community_name,
        CASE 
          WHEN r.target_type = 'thread' THEN (SELECT title FROM threads WHERE id = r.target_id)
          ELSE (SELECT content FROM comments WHERE id = r.target_id)
        END as target_excerpt
       FROM reports r
       JOIN communities c ON r.community_id = c.id
       WHERE r.reporter_id = ?
       ORDER BY r.created_at DESC
       LIMIT ? OFFSET ?`,
      [req.user.id, limit, offset]
    );

    res.json({
      success: true,
      data: reports,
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

// ─── GET /api/v1/reports/community/:communityId ───────────────────────
// List report queue for a community (Moderator/Creator only)
router.get('/community/:communityId', authenticate, async (req, res, next) => {
  try {
    const { communityId } = req.params;
    const { status } = req.query;

    // Check if user is moderator or creator of the community
    const [member] = await db.query(
      `SELECT role FROM community_members 
       WHERE community_id = ? AND user_id = ? AND role IN ('moderator', 'creator')`,
      [communityId, req.user.id]
    );

    if (!member.length) {
      return res.status(403).json({
        success: false,
        error: 'Hanya moderator komunitas yang dapat melihat antrean laporan',
      });
    }

    const conditions = ['r.community_id = ?'];
    const params = [communityId];

    if (status) {
      conditions.push('r.status = ?');
      params.push(status);
    }

    const [reports] = await db.query(
      `SELECT 
        r.id, r.target_type, r.target_id, r.reason, r.description,
        r.status, r.created_at,
        u.full_name as reporter_name,
        CASE 
          WHEN r.target_type = 'thread' THEN (SELECT title FROM threads WHERE id = r.target_id)
          ELSE (SELECT content FROM comments WHERE id = r.target_id)
        END as target_excerpt,
        CASE 
          WHEN r.target_type = 'thread' THEN (SELECT author_id FROM threads WHERE id = r.target_id)
          ELSE (SELECT author_id FROM comments WHERE id = r.target_id)
        END as target_author_id
       FROM reports r
       JOIN users u ON r.reporter_id = u.id
       WHERE ${conditions.join(' AND ')}
       ORDER BY r.created_at DESC`,
      params
    );

    res.json({ success: true, data: reports });
  } catch (err) {
    next(err);
  }
});

// ─── PUT /api/v1/reports/:id/reject ───────────────────────────────────
// Reject report (moderator only)
router.put('/:id/reject', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { id } = req.params;
    const { moderator_note } = req.body;

    const [report] = await conn.query(
      `SELECT r.id, r.community_id, r.reporter_id, r.status, c.name as community_name
       FROM reports r
       JOIN communities c ON r.community_id = c.id
       WHERE r.id = ?`,
      [id]
    );

    if (!report.length) {
      return res.status(404).json({ success: false, error: 'Laporan tidak ditemukan' });
    }

    const { community_id, reporter_id, community_name } = report[0];

    // Check permission
    const [mod] = await conn.query(
      `SELECT role FROM community_members 
       WHERE community_id = ? AND user_id = ? AND role IN ('moderator', 'creator')`,
      [community_id, req.user.id]
    );
    if (!mod.length) {
      return res.status(403).json({ success: false, error: 'Hanya moderator yang dapat menolak laporan' });
    }

    await conn.beginTransaction();

    await conn.query(
      `UPDATE reports SET 
         status = 'ditolak',
         moderator_id = ?,
         moderator_note = ?
       WHERE id = ?`,
      [req.user.id, moderator_note || null, id]
    );

    // Notify reporter
    const notificationPayload = await createNotification(conn, {
      userId: reporter_id,
      type: 'report_status',
      title: 'Status Laporan Diperbarui',
      message: `Laporan Anda di komunitas "${community_name}" telah ditinjau dan ditolak.`,
      actorId: req.user.id,
      targetType: 'report',
      targetId: id,
    });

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
    res.json({ success: true, message: 'Laporan berhasil ditolak' });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

// ─── PUT /api/v1/reports/:id/process ──────────────────────────────────
// Process report: soft delete content + REDUCE KARMA of author (FR-11)
router.put('/:id/process', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { id } = req.params;
    const { moderator_note } = req.body;

    const [report] = await conn.query(
      `SELECT r.id, r.community_id, r.reporter_id, r.target_type, r.target_id,
              r.status, c.name as community_name
       FROM reports r
       JOIN communities c ON r.community_id = c.id
       WHERE r.id = ?`,
      [id]
    );

    if (!report.length) {
      return res.status(404).json({ success: false, error: 'Laporan tidak ditemukan' });
    }

    const { community_id, reporter_id, target_type, target_id, community_name } = report[0];

    // Check moderator role
    const [mod] = await conn.query(
      `SELECT role FROM community_members 
       WHERE community_id = ? AND user_id = ? AND role IN ('moderator', 'creator')`,
      [community_id, req.user.id]
    );
    if (!mod.length) {
      return res.status(403).json({ success: false, error: 'Hanya moderator yang dapat memproses laporan' });
    }

    await conn.beginTransaction();

    // 1. Soft delete the reported content and find author to reduce karma
    let contentAuthorId = null;
    if (target_type === 'thread') {
      const [t] = await conn.query('SELECT author_id FROM threads WHERE id = ?', [target_id]);
      if (t.length) {
        contentAuthorId = t[0].author_id;
        await conn.query('UPDATE threads SET is_deleted = 1 WHERE id = ?', [target_id]);
      }
    } else if (target_type === 'comment') {
      const [c] = await conn.query('SELECT author_id, thread_id FROM comments WHERE id = ?', [target_id]);
      if (c.length) {
        contentAuthorId = c[0].author_id;
        await conn.query('UPDATE comments SET is_deleted = 1 WHERE id = ?', [target_id]);
        await conn.query(
          'UPDATE threads SET comment_count = GREATEST(0, comment_count - 1) WHERE id = ?',
          [c[0].thread_id]
        );
      }
    }

    // 2. Reduce author's karma by 5 (FR-11: "sistem mengurangi karma penulis konten yang dilanggar")
    if (contentAuthorId) {
      await conn.query(
        'UPDATE users SET karma = karma - 5 WHERE id = ?',
        [contentAuthorId]
      );
    }

    // 3. Update report status to 'diproses'
    await conn.query(
      `UPDATE reports SET 
         status = 'diproses',
         moderator_id = ?,
         moderator_note = ?
       WHERE id = ?`,
      [req.user.id, moderator_note || null, id]
    );

    // 4. Notify reporter
    const notificationPayload = await createNotification(conn, {
      userId: reporter_id,
      type: 'report_status',
      title: 'Laporan Ditindaklanjuti',
      message: `Laporan Anda di komunitas "${community_name}" telah diproses. Konten yang melanggar telah dihapus.`,
      actorId: req.user.id,
      targetType: 'report',
      targetId: id,
    });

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
      message: 'Laporan diproses: konten telah dihapus dan karma pelanggar telah dikurangi.',
    });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

module.exports = router;
