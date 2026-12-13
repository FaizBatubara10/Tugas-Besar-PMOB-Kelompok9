const express = require('express');
const crypto = require('crypto');
const router = express.Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { v4: uuidv4 } = require('uuid');
const nodemailer = require('nodemailer');
const pool = require('../database/db');
const {
  normalizeEmail,
  isCampusEmail,
  normalizeUsername,
  validateUsername,
  validatePassword,
} = require('../utils/validators');

const BCRYPT_ROUNDS = 10;

// Hash pembanding supaya waktu respons login sama, baik email-nya ada
// maupun tidak (mencegah penyerang menebak email yang terdaftar).
const DUMMY_HASH = '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy';

// ─── SMTP transporter ──────────────────────────────────────────────
const transporter = nodemailer.createTransport({
  host: process.env.SMTP_HOST,
  port: parseInt(process.env.SMTP_PORT, 10) || 587,
  secure: false,
  auth: {
    user: process.env.SMTP_USER,
    pass: process.env.SMTP_PASS,
  },
});

// ─── Helpers ────────────────────────────────────────────────────────
function generateOTP() {
  // crypto.randomInt aman secara kriptografi (Math.random tidak).
  return String(crypto.randomInt(100000, 1000000));
}

async function sendOTPEmail(email, code, purpose) {
  const subject =
    purpose === 'registration'
      ? 'UnandSpace – Kode Verifikasi Registrasi'
      : 'UnandSpace – Kode Reset Password';

  const text = `Kode OTP Anda: ${code}\n\nKode ini berlaku selama 10 menit.\nJangan bagikan kode ini kepada siapa pun.`;

  await transporter.sendMail({
    from: `"UnandSpace" <${process.env.SMTP_USER}>`,
    to: email,
    subject,
    text,
  });
}

function generateToken(user) {
  return jwt.sign(
    { id: user.id, email: normalizeEmail(user.email) },
    process.env.JWT_SECRET,
    { algorithm: 'HS256', expiresIn: process.env.JWT_EXPIRES_IN || '7d' },
  );
}

// ─── POST /register ────────────────────────────────────────────────
router.post('/register', async (req, res, next) => {
  try {
    const body = req.body || {};
    const email = normalizeEmail(body.email);
    const username = normalizeUsername(body.username);
    const fullName = String(body.full_name ?? '').trim();
    const password = body.password;

    if (!email || !password || !fullName || !username) {
      return res.status(400).json({
        success: false,
        error: 'Email, password, full_name, dan username wajib diisi.',
      });
    }

    if (!isCampusEmail(email)) {
      return res.status(400).json({
        success: false,
        error:
          'Gunakan email kampus Unand (@student.unand.ac.id atau @unand.ac.id).',
      });
    }

    const usernameError = validateUsername(username);
    if (usernameError) {
      return res.status(400).json({ success: false, error: usernameError });
    }

    const passwordError = validatePassword(password);
    if (passwordError) {
      return res.status(400).json({ success: false, error: passwordError });
    }

    // Cek duplikat sengaja TANPA membedakan huruf besar-kecil sebagai
    // pengaman terhadap data lama (email/username input sudah huruf kecil).
    const [existing] = await pool.query(
      'SELECT id FROM users WHERE LOWER(email) = ? OR LOWER(username) = ?',
      [email, username],
    );
    if (existing.length > 0) {
      return res.status(409).json({
        success: false,
        error: 'Email atau username sudah terdaftar.',
      });
    }

    // Hash password lalu simpan user
    const hashedPassword = await bcrypt.hash(password, BCRYPT_ROUNDS);
    const userId = uuidv4();

    await pool.query(
      `INSERT INTO users (id, email, password, full_name, username, karma, is_verified)
       VALUES (?, ?, ?, ?, ?, 0, 0)`,
      [userId, email, hashedPassword, fullName, username],
    );

    // Buat dan simpan OTP
    const code = generateOTP();
    const otpId = uuidv4();
    await pool.query(
      `INSERT INTO otp_codes (id, email, code, purpose, expires_at)
       VALUES (?, ?, ?, 'registration', DATE_ADD(NOW(), INTERVAL 10 MINUTE))`,
      [otpId, email, code],
    );

    await sendOTPEmail(email, code, 'registration');

    res.status(201).json({
      success: true,
      message: 'Registrasi berhasil. Silakan cek email untuk kode OTP.',
      data: { userId, email },
    });
  } catch (err) {
    next(err);
  }
});

// ─── POST /verify-otp ──────────────────────────────────────────────
router.post('/verify-otp', async (req, res, next) => {
  try {
    const body = req.body || {};
    const email = normalizeEmail(body.email);
    const code = String(body.code ?? '').trim();

    if (!email || !code) {
      return res.status(400).json({
        success: false,
        error: 'Email dan kode OTP wajib diisi.',
      });
    }

    // Hanya OTP untuk registrasi yang boleh dipakai di sini
    const [otpRows] = await pool.query(
      `SELECT * FROM otp_codes
       WHERE LOWER(email) = ? AND code = ? AND purpose = 'registration'
         AND used = 0 AND expires_at > NOW()
       ORDER BY created_at DESC LIMIT 1`,
      [email, code],
    );

    if (otpRows.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'Kode OTP tidak valid atau sudah kedaluwarsa.',
      });
    }

    await pool.query('UPDATE otp_codes SET used = 1 WHERE id = ?', [otpRows[0].id]);
    await pool.query('UPDATE users SET is_verified = 1 WHERE LOWER(email) = ?', [email]);

    const [userRows] = await pool.query(
      'SELECT * FROM users WHERE LOWER(email) = ?',
      [email],
    );
    if (userRows.length === 0) {
      return res.status(404).json({
        success: false,
        error: 'Akun tidak ditemukan.',
      });
    }
    const user = userRows[0];

    const token = generateToken(user);
    const { password: _, ...userProfile } = user;

    res.json({
      success: true,
      message: 'Verifikasi berhasil.',
      data: { token, user: userProfile },
    });
  } catch (err) {
    next(err);
  }
});

// ─── POST /login ────────────────────────────────────────────────────
router.post('/login', async (req, res, next) => {
  try {
    const body = req.body || {};
    // Email/username dinormalkan (trim + huruf kecil) agar konsisten.
    const identifier = normalizeEmail(body.email);
    const password = body.password;

    if (!identifier || typeof password !== 'string' || password.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'Email dan password wajib diisi.',
      });
    }

    // Boleh login dengan email lengkap atau username. Tanpa "@" dianggap
    // sebagai nama depan email mahasiswa (mis. "faiz").
    const emailCandidate = identifier.includes('@')
      ? identifier
      : `${identifier}@student.unand.ac.id`;

    const [rows] = await pool.query(
      `SELECT * FROM users
       WHERE LOWER(email) = ? OR LOWER(username) = ?
       LIMIT 1`,
      [emailCandidate, identifier],
    );

    const user = rows[0];

    // Selalu jalankan bcrypt.compare (pada hash tiruan jika user tidak ada)
    const isMatch = await bcrypt.compare(password, user ? user.password : DUMMY_HASH);

    if (!user || !isMatch) {
      return res.status(401).json({
        success: false,
        error: 'Email atau password salah.',
      });
    }

    if (!user.is_verified) {
      return res.status(403).json({
        success: false,
        error: 'Akun belum diverifikasi. Silakan verifikasi email terlebih dahulu.',
      });
    }

    const token = generateToken(user);
    const { password: _, ...userProfile } = user;

    res.json({
      success: true,
      message: 'Login berhasil.',
      data: { token, user: userProfile },
    });
  } catch (err) {
    next(err);
  }
});

// ─── POST /forgot-password ─────────────────────────────────────────
router.post('/forgot-password', async (req, res, next) => {
  try {
    const email = normalizeEmail((req.body || {}).email);

    if (!email) {
      return res.status(400).json({
        success: false,
        error: 'Email wajib diisi.',
      });
    }

    const [users] = await pool.query(
      'SELECT id FROM users WHERE LOWER(email) = ?',
      [email],
    );
    if (users.length === 0) {
      // Tetap sukses supaya email yang terdaftar tidak bisa ditebak
      return res.json({
        success: true,
        message: 'Jika email terdaftar, kode OTP telah dikirim.',
      });
    }

    const code = generateOTP();
    const otpId = uuidv4();
    await pool.query(
      `INSERT INTO otp_codes (id, email, code, purpose, expires_at)
       VALUES (?, ?, ?, 'reset_password', DATE_ADD(NOW(), INTERVAL 10 MINUTE))`,
      [otpId, email, code],
    );

    await sendOTPEmail(email, code, 'reset_password');

    res.json({
      success: true,
      message: 'Jika email terdaftar, kode OTP telah dikirim.',
    });
  } catch (err) {
    next(err);
  }
});

// ─── POST /reset-password ──────────────────────────────────────────
router.post('/reset-password', async (req, res, next) => {
  try {
    const body = req.body || {};
    const email = normalizeEmail(body.email);
    const code = String(body.code ?? '').trim();
    const newPassword = body.new_password;

    if (!email || !code || !newPassword) {
      return res.status(400).json({
        success: false,
        error: 'Email, kode OTP, dan password baru wajib diisi.',
      });
    }

    const passwordError = validatePassword(newPassword);
    if (passwordError) {
      return res.status(400).json({ success: false, error: passwordError });
    }

    const [otpRows] = await pool.query(
      `SELECT * FROM otp_codes
       WHERE LOWER(email) = ? AND code = ? AND purpose = 'reset_password'
         AND used = 0 AND expires_at > NOW()
       ORDER BY created_at DESC LIMIT 1`,
      [email, code],
    );

    if (otpRows.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'Kode OTP tidak valid atau sudah kedaluwarsa.',
      });
    }

    await pool.query('UPDATE otp_codes SET used = 1 WHERE id = ?', [otpRows[0].id]);

    const hashedPassword = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);
    await pool.query(
      'UPDATE users SET password = ? WHERE LOWER(email) = ?',
      [hashedPassword, email],
    );

    res.json({
      success: true,
      message: 'Password berhasil direset.',
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;