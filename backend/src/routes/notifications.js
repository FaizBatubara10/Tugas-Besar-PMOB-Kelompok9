const express = require('express');
const { v4: uuidv4 } = require('uuid');
const db = require('../database/db');
const { authenticate } = require('../middleware/auth');

const router = express.Router();

router.put('/device', authenticate, async (req, res, next) => {
  try {
    const installationId = req.body.installation_id?.trim();
    if (!installationId) {
      return res.status(400).json({
        success: false,
        error: 'installation_id wajib diisi',
      });
    }

    await db.query(
      `INSERT INTO user_fcm_devices
       (id, user_id, installation_id, platform)
       VALUES (?, ?, ?, 'android')
       ON DUPLICATE KEY UPDATE
         user_id = VALUES(user_id),
         platform = VALUES(platform),
         updated_at = CURRENT_TIMESTAMP`,
      [uuidv4(), req.user.id, installationId],
    );

    res.json({ success: true, message: 'Perangkat FCM terdaftar' });
  } catch (err) {
    next(err);
  }
});

router.put('/device/unregister', authenticate, async (req, res, next) => {
  try {
    const installationId = req.body.installation_id?.trim();
    if (!installationId) {
      return res.status(400).json({
        success: false,
        error: 'installation_id wajib diisi',
      });
    }

    await db.query(
      'DELETE FROM user_fcm_devices WHERE user_id = ? AND installation_id = ?',
      [req.user.id, installationId],
    );

    res.json({ success: true, message: 'Perangkat FCM dilepas' });
  } catch (err) {
    next(err);
  }
});

// ─── GET /api/v1/notifications ────────────────────────────────────────
// List notifications for current user (paginated)
router.get('/', authenticate, async (req, res, next) => {
  try {
    const page = Math.max(1, parseInt(req.query.page || '1', 10));
    const limit = Math.min(20, Math.max(1, parseInt(req.query.limit || '20', 10)));
    const offset = (page - 1) * limit;

    const { unread_only } = req.query;
    const conditions = ['n.user_id = ?'];
    const params = [req.user.id];

    if (unread_only === 'true') {
      conditions.push('n.is_read = 0');
    }

    const whereClause = conditions.join(' AND ');

    const [countRows] = await db.query(
      `SELECT COUNT(*) as total FROM notifications n WHERE ${whereClause}`,
      params
    );
    const total = countRows[0].total;

    const [notifications] = await db.query(
      `SELECT 
        n.id, n.type, n.title, n.message, n.is_read, n.target_type, n.target_id, n.created_at,
        u.full_name as actor_name, u.avatar_url as actor_avatar
       FROM notifications n
       LEFT JOIN users u ON n.actor_id = u.id
       WHERE ${whereClause}
       ORDER BY n.created_at DESC
       LIMIT ? OFFSET ?`,
      [...params, limit, offset]
    );

    res.json({
      success: true,
      data: notifications,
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

// ─── GET /api/v1/notifications/unread-count ───────────────────────────
// Get count of unread notifications
router.get('/unread-count', authenticate, async (req, res, next) => {
  try {
    const [rows] = await db.query(
      'SELECT COUNT(*) as unread_count FROM notifications WHERE user_id = ? AND is_read = 0',
      [req.user.id]
    );
    res.json({ success: true, data: { unread_count: rows[0].unread_count } });
  } catch (err) {
    next(err);
  }
});

// ─── PUT /api/v1/notifications/:id/read ───────────────────────────────
// Mark single notification as read
router.put('/:id/read', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;
    await db.query(
      'UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?',
      [id, req.user.id]
    );
    res.json({ success: true, message: 'Notifikasi ditandai telah dibaca' });
  } catch (err) {
    next(err);
  }
});

// ─── PUT /api/v1/notifications/read-all ───────────────────────────────
// Mark all notifications as read
router.put('/read-all', authenticate, async (req, res, next) => {
  try {
    await db.query(
      'UPDATE notifications SET is_read = 1 WHERE user_id = ?',
      [req.user.id]
    );
    res.json({ success: true, message: 'Semua notifikasi ditandai telah dibaca' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
