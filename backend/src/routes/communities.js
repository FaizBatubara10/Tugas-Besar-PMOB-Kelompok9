const express = require('express');
const { v4: uuidv4 } = require('uuid');
const db = require('../database/db');
const { authenticate, optionalAuth } = require('../middleware/auth');

const router = express.Router();

// ─── GET /api/v1/communities ──────────────────────────────────────────
// List all communities (paginated, searchable, category filter)
router.get('/', optionalAuth, async (req, res, next) => {
  try {
    const page = Math.max(1, parseInt(req.query.page || '1', 10));
    const limit = Math.min(20, Math.max(1, parseInt(req.query.limit || '20', 10)));
    const offset = (page - 1) * limit;

    const { q, category } = req.query;
    const conditions = ['c.is_deleted = 0'];
    const params = [];

    if (q) {
      conditions.push('(c.name LIKE ? OR c.description LIKE ?)');
      params.push(`%${q}%`, `%${q}%`);
    }

    if (category) {
      conditions.push('c.category = ?');
      params.push(category);
    }

    const whereClause = conditions.join(' AND ');

    // Total count
    const [countRows] = await db.query(
      `SELECT COUNT(*) as total FROM communities c WHERE ${whereClause}`,
      params
    );
    const total = countRows[0].total;

    // Communities list
    let query = `
      SELECT 
        c.id, c.name, c.description, c.category, c.is_public,
        c.icon_url, c.cover_url, c.creator_id, c.member_count,
        c.created_at, u.full_name as creator_name
    `;

    if (req.user) {
      query += `,
        COALESCE(
          (SELECT role FROM community_members cm WHERE cm.community_id = c.id AND cm.user_id = ?),
          IF(c.creator_id = ?, 'creator', NULL)
        ) as user_role
      `;
      params.unshift(req.user.id, req.user.id);
    }

    query += `
      FROM communities c
      JOIN users u ON c.creator_id = u.id
      WHERE ${whereClause}
      ORDER BY c.member_count DESC, c.created_at DESC
      LIMIT ? OFFSET ?
    `;
    params.push(limit, offset);

    const [rows] = await db.query(query, params);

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

// ─── GET /api/v1/communities/:id ──────────────────────────────────────
// Detail community by ID
router.get('/:id', optionalAuth, async (req, res, next) => {
  try {
    const { id } = req.params;

    let query = `
      SELECT 
        c.id, c.name, c.description, c.category, c.is_public,
        c.icon_url, c.cover_url, c.rules, c.creator_id, c.member_count,
        c.created_at, u.full_name as creator_name
    `;
    const params = [id];

    if (req.user) {
      query += `,
        COALESCE(
          (SELECT role FROM community_members cm WHERE cm.community_id = c.id AND cm.user_id = ?),
          IF(c.creator_id = ?, 'creator', NULL)
        ) as user_role
      `;
      params.unshift(req.user.id, req.user.id);
    }

    query += `
      FROM communities c
      JOIN users u ON c.creator_id = u.id
      WHERE c.id = ? AND c.is_deleted = 0
    `;

    const [rows] = await db.query(query, params);
    if (!rows.length) {
      return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan' });
    }

    res.json({ success: true, data: rows[0] });
  } catch (err) {
    next(err);
  }
});

// ─── POST /api/v1/communities ─────────────────────────────────────────
// Create new community (auth required)
router.post('/', authenticate, async (req, res, next) => {
  const conn = await db.getConnection();
  try {
    const { name, description, category, is_public = true, icon_url, cover_url, rules } = req.body;

    if (!name || !description || !category) {
      return res.status(400).json({
        success: false,
        error: 'Nama, deskripsi, dan kategori wajib diisi',
      });
    }

    const [existing] = await conn.query(
      'SELECT id FROM communities WHERE LOWER(name) = LOWER(?) AND is_deleted = 0',
      [name]
    );
    if (existing.length) {
      return res.status(400).json({ success: false, error: 'Nama komunitas sudah digunakan' });
    }

    await conn.beginTransaction();

    const communityId = uuidv4();
    await conn.query(
      `INSERT INTO communities 
       (id, name, description, category, is_public, icon_url, cover_url, rules, creator_id, member_count)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1)`,
      [
        communityId,
        name.trim(),
        description.trim(),
        category,
        is_public ? 1 : 0,
        icon_url || null,
        cover_url || null,
        rules || null,
        req.user.id,
      ]
    );

    // Creator auto-joins as creator
    const memberId = uuidv4();
    await conn.query(
      `INSERT INTO community_members (id, community_id, user_id, role)
       VALUES (?, ?, ?, 'creator')`,
      [memberId, communityId, req.user.id]
    );

    await conn.commit();

    const [created] = await db.query(
      `SELECT c.*, u.full_name AS creator_name, 'creator' AS user_role
       FROM communities c
       JOIN users u ON c.creator_id = u.id
       WHERE c.id = ?`,
      [communityId]
    );
    res.status(201).json({
      success: true,
      message: 'Komunitas berhasil dibuat',
      data: created[0],
    });
  } catch (err) {
    await conn.rollback();
    next(err);
  } finally {
    conn.release();
  }
});

// ─── PUT /api/v1/communities/:id ──────────────────────────────────────
// Update community (creator only)
router.put('/:id', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;
    const { name, description, category, is_public, icon_url, cover_url, rules } = req.body;

    const [comm] = await db.query(
      'SELECT creator_id FROM communities WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!comm.length) {
      return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan' });
    }
    if (comm[0].creator_id !== req.user.id) {
      return res.status(403).json({ success: false, error: 'Hanya pembuat yang dapat mengubah komunitas' });
    }

    if (name) {
      const [duplicate] = await db.query(
        'SELECT id FROM communities WHERE LOWER(name) = LOWER(?) AND id != ? AND is_deleted = 0',
        [name, id]
      );
      if (duplicate.length) {
        return res.status(400).json({ success: false, error: 'Nama komunitas sudah dipakai' });
      }
    }

    await db.query(
      `UPDATE communities SET
         name = COALESCE(?, name),
         description = COALESCE(?, description),
         category = COALESCE(?, category),
         is_public = COALESCE(?, is_public),
         icon_url = COALESCE(?, icon_url),
         cover_url = COALESCE(?, cover_url),
         rules = COALESCE(?, rules)
       WHERE id = ?`,
      [name, description, category, is_public, icon_url, cover_url, rules, id]
    );

    const [updated] = await db.query(
      `SELECT c.*, u.full_name AS creator_name, 'creator' AS user_role
       FROM communities c
       JOIN users u ON c.creator_id = u.id
       WHERE c.id = ?`,
      [id]
    );
    res.json({
      success: true,
      message: 'Komunitas berhasil diperbarui',
      data: updated[0],
    });
  } catch (err) {
    next(err);
  }
});

// ─── DELETE /api/v1/communities/:id ───────────────────────────────────
// Soft delete community (creator only)
router.delete('/:id', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;

    const [comm] = await db.query(
      'SELECT creator_id FROM communities WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!comm.length) {
      return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan' });
    }
    if (comm[0].creator_id !== req.user.id) {
      return res.status(403).json({ success: false, error: 'Hanya pembuat yang dapat menghapus komunitas' });
    }

    await db.query('UPDATE communities SET is_deleted = 1 WHERE id = ?', [id]);
    res.json({ success: true, message: 'Komunitas berhasil dihapus' });
  } catch (err) {
    next(err);
  }
});

// ─── PUT /api/v1/communities/:id/rules ────────────────────────────────
// Update rules (creator only)
router.put('/:id/rules', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;
    const { rules } = req.body;

    const [comm] = await db.query(
      'SELECT creator_id FROM communities WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!comm.length) {
      return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan' });
    }
    if (comm[0].creator_id !== req.user.id) {
      return res.status(403).json({ success: false, error: 'Hanya pembuat yang dapat mengubah aturan' });
    }

    await db.query('UPDATE communities SET rules = ? WHERE id = ?', [rules, id]);
    res.json({ success: true, message: 'Aturan komunitas berhasil diperbarui' });
  } catch (err) {
    next(err);
  }
});

// ─── GET /api/v1/communities/:id/moderators ───────────────────────────
// List moderators
router.get('/:id/moderators', async (req, res, next) => {
  try {
    const { id } = req.params;
    const [rows] = await db.query(
      `SELECT u.id, u.full_name, u.username, u.avatar_url, cm.role, cm.joined_at
       FROM community_members cm
       JOIN users u ON cm.user_id = u.id
       WHERE cm.community_id = ? AND cm.role IN ('moderator', 'creator')
       ORDER BY cm.role = 'creator' DESC, cm.joined_at ASC`,
      [id]
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    next(err);
  }
});

// ─── POST /api/v1/communities/:id/moderators ──────────────────────────
// Appoint moderator (creator only)
router.post('/:id/moderators', authenticate, async (req, res, next) => {
  try {
    const { id } = req.params;
    const rawIdentifier = (req.body.user_id || req.body.identifier || '').toString().trim();

    if (!rawIdentifier) {
      return res.status(400).json({ success: false, error: 'Nama pengguna atau surel wajib disertakan' });
    }

    const [comm] = await db.query(
      'SELECT creator_id FROM communities WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!comm.length) {
      return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan' });
    }
    if (comm[0].creator_id !== req.user.id) {
      return res.status(403).json({ success: false, error: 'Hanya pembuat yang dapat menunjuk moderator' });
    }

    // Cari user berdasarkan id, username, email, atau full_name
    const [targetUsers] = await db.query(
      `SELECT id, full_name, username, email
       FROM users
       WHERE id = ?
          OR LOWER(username) = LOWER(?)
          OR LOWER(email) = LOWER(?)
          OR LOWER(full_name) = LOWER(?)
          OR LOWER(username) LIKE LOWER(?)
          OR LOWER(email) LIKE LOWER(?)
          OR LOWER(full_name) LIKE LOWER(?)
       ORDER BY
         (id = ?) DESC,
         (LOWER(username) = LOWER(?)) DESC,
         (LOWER(email) = LOWER(?)) DESC,
         (LOWER(full_name) = LOWER(?)) DESC
       LIMIT 1`,
      [
        rawIdentifier,
        rawIdentifier,
        rawIdentifier,
        rawIdentifier,
        `${rawIdentifier}%`,
        `${rawIdentifier}@%`,
        `%${rawIdentifier}%`,
        rawIdentifier,
        rawIdentifier,
        rawIdentifier,
        rawIdentifier,
      ]
    );

    if (!targetUsers.length) {
      return res.status(404).json({
        success: false,
        error: `Pengguna "${rawIdentifier}" tidak ditemukan`,
      });
    }

    const targetUser = targetUsers[0];
    const targetUserId = targetUser.id;

    // Check if user is a member
    const [member] = await db.query(
      'SELECT role FROM community_members WHERE community_id = ? AND user_id = ?',
      [id, targetUserId]
    );

    if (!member.length) {
      // Auto join as moderator
      const memberId = uuidv4();
      await db.query(
        `INSERT INTO community_members (id, community_id, user_id, role)
         VALUES (?, ?, ?, 'moderator')`,
        [memberId, id, targetUserId]
      );
      await db.query('UPDATE communities SET member_count = member_count + 1 WHERE id = ?', [id]);
    } else {
      if (member[0].role === 'moderator' || member[0].role === 'creator') {
        return res.status(400).json({ success: false, error: 'Pengguna sudah menjadi moderator/pembuat' });
      }
      await db.query(
        'UPDATE community_members SET role = \'moderator\' WHERE community_id = ? AND user_id = ?',
        [id, targetUserId]
      );
    }

    res.json({
      success: true,
      message: 'Moderator berhasil ditunjuk',
      data: {
        id: targetUser.id,
        full_name: targetUser.full_name,
        username: targetUser.username,
        role: 'moderator',
      },
    });
  } catch (err) {
    next(err);
  }
});

// ─── DELETE /api/v1/communities/:id/moderators/:userId ────────────────
// Revoke moderator (creator only)
router.delete('/:id/moderators/:userId', authenticate, async (req, res, next) => {
  try {
    const { id, userId } = req.params;

    const [comm] = await db.query(
      'SELECT creator_id FROM communities WHERE id = ? AND is_deleted = 0',
      [id]
    );
    if (!comm.length) {
      return res.status(404).json({ success: false, error: 'Komunitas tidak ditemukan' });
    }
    if (comm[0].creator_id !== req.user.id) {
      return res.status(403).json({ success: false, error: 'Hanya pembuat yang dapat mencabut moderator' });
    }
    if (comm[0].creator_id === userId) {
      return res.status(400).json({ success: false, error: 'Peran pembuat komunitas tidak dapat dicabut' });
    }

    await db.query(
      'UPDATE community_members SET role = \'member\' WHERE community_id = ? AND user_id = ?',
      [id, userId]
    );

    res.json({ success: true, message: 'Peran moderator berhasil dicabut' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;

