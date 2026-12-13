const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const pool = require('../database/db');
const { authenticate } = require('../middleware/auth');
const { sendPushToUser } = require('../utils/fcm');

// All routes require authentication
router.use(authenticate);

function parsePagination(query) {
  let page = parseInt(query.page, 10) || 1;
  let limit = parseInt(query.limit, 10) || 20;
  if (page < 1) page = 1;
  if (limit < 1) limit = 1;
  if (limit > 20) limit = 20;
  const offset = (page - 1) * limit;
  return { page, limit, offset };
}

router.post('/users/:id', async (req, res, next) => {
  try {
    const followingId = req.params.id;
    const followerId = req.user.id;

    if (followerId === followingId) {
      return res.status(400).json({
        success: false,
        error: 'Tidak bisa follow diri sendiri.',
      });
    }

    const [targetUser] = await pool.query('SELECT id, username FROM users WHERE id = ?', [followingId]);
    if (targetUser.length === 0) {
      return res.status(404).json({ success: false, error: 'User tidak ditemukan.' });
    }

    const [existing] = await pool.query(
      'SELECT id FROM user_follows WHERE follower_id = ? AND following_id = ?',
      [followerId, followingId],
    );
    if (existing.length > 0) {
      return res.status(409).json({ success: false, error: 'Sudah mem-follow user ini.' });
    }

    const followId = uuidv4();
    await pool.query(
      'INSERT INTO user_follows (id, follower_id, following_id) VALUES (?, ?, ?)',
      [followId, followerId, followingId],
    );

    const [followerUser] = await pool.query('SELECT username FROM users WHERE id = ?', [followerId]);
    const followerUsername = followerUser[0].username;

    const notifId = uuidv4();
    await pool.query(
      `INSERT INTO notifications (id, user_id, type, title, message, actor_id, target_type, target_id)
       VALUES (?, ?, 'new_follower', ?, ?, ?, 'user', ?)`,
      [
        notifId,
        followingId,
        'Pengikut Baru',
        `${followerUsername} mulai mengikuti Anda.`,
        followerId,
        followerId,
      ],
    );

    await sendPushToUser(pool, followingId, {
      title: 'Pengikut Baru',
      body: `${followerUsername} mulai mengikuti Anda.`,
      notificationId: notifId,
      targetType: 'user',
      targetId: followerId,
    });

    res.status(201).json({
      success: true,
      message: 'Berhasil follow user.',
      data: { id: followId },
    });
  } catch (err) {
    next(err);
  }
});

router.delete('/users/:id', async (req, res, next) => {
  try {
    const followingId = req.params.id;
    const followerId = req.user.id;

    const [result] = await pool.query(
      'DELETE FROM user_follows WHERE follower_id = ? AND following_id = ?',
      [followerId, followingId],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ success: false, error: 'Anda tidak mem-follow user ini.' });
    }

    res.json({ success: true, message: 'Berhasil unfollow user.' });
  } catch (err) {
    next(err);
  }
});

router.get('/users/:id/followers', async (req, res, next) => {
  try {
    const userId = req.params.id;
    const { page, limit, offset } = parsePagination(req.query);

    const [[{ total }]] = await pool.query(
      'SELECT COUNT(*) AS total FROM user_follows WHERE following_id = ?',
      [userId],
    );

    const [rows] = await pool.query(
      `SELECT u.id, u.full_name, u.username, u.avatar_url, u.bio, uf.created_at AS followed_at
       FROM user_follows uf
       JOIN users u ON u.id = uf.follower_id
       WHERE uf.following_id = ?
       ORDER BY uf.created_at DESC
       LIMIT ? OFFSET ?`,
      [userId, limit, offset],
    );

    res.json({
      success: true,
      data: rows,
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

router.get('/users/:id/following', async (req, res, next) => {
  try {
    const userId = req.params.id;
    const { page, limit, offset } = parsePagination(req.query);

    const [[{ total }]] = await pool.query(
      'SELECT COUNT(*) AS total FROM user_follows WHERE follower_id = ?',
      [userId],
    );

    const [rows] = await pool.query(
      `SELECT u.id, u.full_name, u.username, u.avatar_url, u.bio, uf.created_at AS followed_at
       FROM user_follows uf
       JOIN users u ON u.id = uf.following_id
       WHERE uf.follower_id = ?
       ORDER BY uf.created_at DESC
       LIMIT ? OFFSET ?`,
      [userId, limit, offset],
    );

    res.json({
      success: true,
      data: rows,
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

router.post('/communities/:id', async (req, res, next) => {
  try {
    const communityId = req.params.id;
    const userId = req.user.id;

    const [community] = await pool.query(
      'SELECT id FROM communities WHERE id = ? AND is_deleted = 0',
      [communityId],
    );
    if (community.length === 0) {
      return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan.' });
    }

    const [existing] = await pool.query(
      'SELECT id FROM community_members WHERE community_id = ? AND user_id = ?',
      [communityId, userId],
    );
    if (existing.length > 0) {
      return res.status(409).json({ success: false, error: 'Anda sudah menjadi anggota komunitas ini.' });
    }

    const memberId = uuidv4();
    await pool.query(
      `INSERT INTO community_members (id, community_id, user_id, role) VALUES (?, ?, ?, 'member')`,
      [memberId, communityId, userId],
    );

    await pool.query(
      'UPDATE communities SET member_count = member_count + 1 WHERE id = ?',
      [communityId],
    );

    res.status(201).json({
      success: true,
      message: 'Berhasil bergabung dengan komunitas.',
      data: { id: memberId },
    });
  } catch (err) {
    next(err);
  }
});

router.delete('/communities/:id', async (req, res, next) => {
  try {
    const communityId = req.params.id;
    const userId = req.user.id;

    const [membership] = await pool.query(
      'SELECT id, role FROM community_members WHERE community_id = ? AND user_id = ?',
      [communityId, userId],
    );
    if (membership.length === 0) {
      return res.status(404).json({ success: false, error: 'Anda bukan anggota komunitas ini.' });
    }

    const { role } = membership[0];
    if (role === 'creator' || role === 'moderator') {
      return res.status(403).json({
        success: false,
        error: 'Creator atau moderator tidak dapat meninggalkan komunitas.',
      });
    }

    await pool.query(
      'DELETE FROM community_members WHERE community_id = ? AND user_id = ?',
      [communityId, userId],
    );

    await pool.query(
      'UPDATE communities SET member_count = GREATEST(member_count - 1, 0) WHERE id = ?',
      [communityId],
    );

    res.json({ success: true, message: 'Berhasil meninggalkan komunitas.' });
  } catch (err) {
    next(err);
  }
});

router.get('/communities/:id/members', async (req, res, next) => {
  try {
    const communityId = req.params.id;
    const { page, limit, offset } = parsePagination(req.query);

    const [[{ total }]] = await pool.query(
      'SELECT COUNT(*) AS total FROM community_members WHERE community_id = ?',
      [communityId],
    );

    const [rows] = await pool.query(
      `SELECT u.id, u.full_name, u.username, u.avatar_url, u.bio, cm.role, cm.joined_at
       FROM community_members cm
       JOIN users u ON u.id = cm.user_id
       WHERE cm.community_id = ?
       ORDER BY cm.joined_at ASC
       LIMIT ? OFFSET ?`,
      [communityId, limit, offset],
    );

    res.json({
      success: true,
      data: rows,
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

module.exports = router;
