const express = require('express');
const router = express.Router();
const bcrypt = require('bcryptjs');
const pool = require('../database/db');
const { authenticate } = require('../middleware/auth');
const { uploadSingle, storeFile } = require('../middleware/upload');
const {
  normalizeUsername,
  validateUsername,
  validatePassword,
} = require('../utils/validators');

// All routes require authentication
router.use(authenticate);

// ─── GET /me ────────────────────────────────────────────────────────
router.get('/me', async (req, res, next) => {
  try {
    const [rows] = await pool.query('SELECT * FROM users WHERE id = ?', [req.user.id]);
    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: 'User tidak ditemukan.',
      });
    }

    const { password: _, ...userProfile } = rows[0];

    res.json({
      success: true,
      data: userProfile,
    });
  } catch (err) {
    next(err);
  }
});

// ─── PUT /me ────────────────────────────────────────────────────────
let avatarColumnChecked = false;
router.put('/me', async (req, res, next) => {
  try {
    if (!avatarColumnChecked) {
      avatarColumnChecked = true;
      await pool
        .query('ALTER TABLE users MODIFY COLUMN avatar_url LONGTEXT DEFAULT NULL')
        .catch(() => { });
    }
    const { full_name, bio, linkedin_url, avatar_url } = req.body;
    // Username memakai aturan yang sama dengan registrasi (huruf kecil).
    const username =
      req.body.username === undefined ? undefined : normalizeUsername(req.body.username);
    if (username !== undefined) {
      const usernameError = validateUsername(username);
      if (usernameError) {
        return res.status(400).json({ success: false, error: usernameError });
      }
    }

    // Check username uniqueness if changing
    if (username) {
      const [existing] = await pool.query(
        'SELECT id FROM users WHERE username = ? AND id != ?',
        [username, req.user.id],
      );
      if (existing.length > 0) {
        return res.status(409).json({
          success: false,
          error: 'Username sudah digunakan.',
        });
      }
    }

    const fields = [];
    const values = [];

    if (full_name !== undefined) { fields.push('full_name = ?'); values.push(full_name); }
    if (username !== undefined) { fields.push('username = ?'); values.push(username); }
    if (bio !== undefined) { fields.push('bio = ?'); values.push(bio); }
    if (linkedin_url !== undefined) { fields.push('linkedin_url = ?'); values.push(linkedin_url); }
    if (avatar_url !== undefined) { fields.push('avatar_url = ?'); values.push(avatar_url); }

    if (fields.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'Tidak ada field yang diupdate.',
      });
    }

    values.push(req.user.id);
    await pool.query(`UPDATE users SET ${fields.join(', ')} WHERE id = ?`, values);

    // Return updated profile
    const [rows] = await pool.query('SELECT * FROM users WHERE id = ?', [req.user.id]);
    const { password: _, ...userProfile } = rows[0];

    res.json({
      success: true,
      message: 'Profil berhasil diupdate.',
      data: userProfile,
    });
  } catch (err) {
    next(err);
  }
});

// ─── PUT /me/avatar ─────────────────────────────────────────────────
router.put('/me/avatar', uploadSingle, async (req, res, next) => {
  try {
    if (!req.file) {
      return res.status(400).json({
        success: false,
        error: 'File gambar wajib diunggah.',
      });
    }

    const avatarUrl = await storeFile(req.file);
    await pool.query('UPDATE users SET avatar_url = ? WHERE id = ?', [avatarUrl, req.user.id]);

    res.json({
      success: true,
      message: 'Avatar berhasil diupdate.',
      data: { avatar_url: avatarUrl },
    });
  } catch (err) {
    next(err);
  }
});

// ─── PUT /me/password ───────────────────────────────────────────────
router.put('/me/password', async (req, res, next) => {
  try {
    const { old_password, new_password } = req.body;

    if (!old_password || !new_password) {
      return res.status(400).json({
        success: false,
        error: 'Password lama dan password baru wajib diisi.',
      });
    }

    const passwordError = validatePassword(new_password);
    if (passwordError) {
      return res.status(400).json({ success: false, error: passwordError });
    }
    if (new_password === old_password) {
      return res.status(400).json({
        success: false,
        error: 'Password baru tidak boleh sama dengan yang lama.',
      });
    }

    const [rows] = await pool.query('SELECT password FROM users WHERE id = ?', [req.user.id]);
    if (rows.length === 0) {
      return res.status(404).json({ success: false, error: 'User tidak ditemukan.' });
    }

    const isMatch = await bcrypt.compare(old_password, rows[0].password);
    if (!isMatch) {
      return res.status(400).json({
        success: false,
        error: 'Password lama salah.',
      });
    }

    const hashedPassword = await bcrypt.hash(new_password, 10);
    await pool.query('UPDATE users SET password = ? WHERE id = ?', [hashedPassword, req.user.id]);

    res.json({
      success: true,
      message: 'Password berhasil diubah.',
    });
  } catch (err) {
    next(err);
  }
});

// ─── GET /search?q=... ──────────────────────────────────────────────
// HARUS di atas '/:id', kalau tidak 'search' dianggap sebagai id.
router.get('/search', async (req, res, next) => {
  console.log('SEARCH HIT', req.query);
  try {
    const q = String(req.query.q || '').trim();
    if (q.length < 2) {
      return res.json({ success: true, data: [] });
    }

    // Escape karakter wildcard LIKE agar input '%' atau '_' tidak diperlakukan sebagai pola
    const safe = q.replace(/[\\%_]/g, '\\$&');

    const [rows] = await pool.query(
      `SELECT id, full_name
       FROM users
       WHERE full_name LIKE CONCAT('%', ?, '%')
       ORDER BY (full_name LIKE CONCAT(?, '%')) DESC, full_name
       LIMIT 10`,
      [safe, safe],
    );

    res.json({ success: true, data: rows });
  } catch (err) {
    next(err);
  }
});

// ─── GET /by-username/:username ─────────────────────────────────────
// Profil publik: hanya kolom yang aman ditampilkan. Email dan password
// TIDAK ikut. Harus berada di atas '/:id' agar tidak tertangkap route itu.
router.get('/by-username/:username', async (req, res, next) => {
  try {
    const username = normalizeUsername(req.params.username);
    const [rows] = await pool.query(
      `SELECT id, full_name, username, bio, avatar_url, linkedin_url, karma, created_at
       FROM users WHERE username = ?`,
      [username],
    );

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: 'Pengguna tidak ditemukan.',
      });
    }

    const target = rows[0];
    const [followers] = await pool.query(
      'SELECT COUNT(*) AS total FROM user_follows WHERE following_id = ?',
      [target.id],
    );
    const [following] = await pool.query(
      'SELECT COUNT(*) AS total FROM user_follows WHERE follower_id = ?',
      [target.id],
    );
    const [mine] = await pool.query(
      'SELECT 1 FROM user_follows WHERE follower_id = ? AND following_id = ? LIMIT 1',
      [req.user.id, target.id],
    );

    res.json({
      success: true,
      data: {
        ...target,
        is_me: String(target.id) === String(req.user.id),
        followers_count: Number(followers[0].total),
        following_count: Number(following[0].total),
        is_following: mine.length > 0,
      },
    });
  } catch (err) {
    next(err);
  }
});

// ─── GET /:id ───────────────────────────────────────────────────────
router.get('/:id', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      `SELECT id, full_name, username, bio, avatar_url, linkedin_url, karma, created_at
       FROM users WHERE id = ?`,
      [req.params.id],
    );

    if (rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: 'User tidak ditemukan.',
      });
    }

    res.json({
      success: true,
      data: rows[0],
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;