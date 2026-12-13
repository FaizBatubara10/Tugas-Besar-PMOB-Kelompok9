require('dotenv').config();
const mysql = require('mysql2/promise');

// true saat berjalan di Vercel (serverless).
const isServerless = !!process.env.VERCEL;

// Pakai 127.0.0.1 (bukan "localhost") agar tidak lambat/gagal karena IPv6 di Windows
const DB_HOST = process.env.DB_HOST || '127.0.0.1';
const DB_NAME = process.env.DB_NAME || 'unandspace';

// DB_SSL=true untuk database online (TiDB Cloud mewajibkan TLS).
const useSsl = String(process.env.DB_SSL || '').toLowerCase() === 'true';

// Di Vercel banyak salinan fungsi bisa berjalan bersamaan, jadi pool dibuat
// kecil agar batas koneksi database tidak cepat habis.
const defaultPool = isServerless ? 3 : 10;

const pool = mysql.createPool({
  host:     DB_HOST,
  port:     parseInt(process.env.DB_PORT || '3306', 10),
  user:     process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: DB_NAME,
  waitForConnections: true,
  connectionLimit: parseInt(process.env.DB_POOL_LIMIT || String(defaultPool), 10),
  connectTimeout: 10000, // gagal cepat (10 detik) kalau MySQL tidak terjangkau
  charset: 'utf8mb4',
  enableKeepAlive: true,
  ...(useSsl
    ? { ssl: { minVersion: 'TLSv1.2', rejectUnauthorized: true } }
    : {}),
});

// Tes koneksi + penyesuaian skema saat server lokal start.
// Dilewati di Vercel: skema sudah ikut saat database diimpor ke TiDB.
if (!isServerless) {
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
      await conn.query(`
        CREATE TABLE IF NOT EXISTS user_fcm_devices (
          id              CHAR(36)     NOT NULL PRIMARY KEY,
          user_id         CHAR(36)     NOT NULL,
          installation_id VARCHAR(255) NOT NULL UNIQUE,
          platform        VARCHAR(20)  NOT NULL DEFAULT 'android',
          created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
          updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
          FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
          INDEX idx_fcm_user (user_id)
        ) ENGINE=InnoDB
          DEFAULT CHARACTER SET utf8mb4
          COLLATE utf8mb4_unicode_ci
      `);
      conn.release();
    })
    .catch((err) => {
      console.error('MySQL GAGAL terhubung:', err.code, err.message);
    });
}

module.exports = pool;
