require('dotenv').config();
const mysql = require('mysql2/promise');

// Pakai 127.0.0.1 (bukan "localhost") agar tidak lambat/gagal karena IPv6 di Windows
const DB_HOST = process.env.DB_HOST || '127.0.0.1';
const DB_NAME = process.env.DB_NAME || 'unandspace';

const pool = mysql.createPool({
  host:     DB_HOST,
  port:     parseInt(process.env.DB_PORT || '3306', 10),
  user:     process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: DB_NAME,
  waitForConnections: true,
  connectionLimit: 10,
  connectTimeout: 10000, // gagal cepat (10 detik) kalau MySQL tidak terjangkau
  charset: 'utf8mb4',
});

// Tes koneksi saat server start, sekaligus pastikan kolom community_id nullable
pool
  .getConnection()
  .then(async (conn) => {
    console.log(`MySQL terhubung: ${DB_HOST}/${DB_NAME}`);
    await conn
      .query('ALTER TABLE threads MODIFY COLUMN community_id CHAR(36) DEFAULT NULL')
      .catch(() => {});
    await conn
      .query('ALTER TABLE reports MODIFY COLUMN community_id CHAR(36) DEFAULT NULL')
      .catch(() => {});
    await conn
      .query('ALTER TABLE users MODIFY COLUMN avatar_url LONGTEXT DEFAULT NULL')
      .catch(() => {});
    conn.release();
  })
  .catch((err) => {
    console.error('MySQL GAGAL terhubung:', err.code, err.message);
  });

module.exports = pool;