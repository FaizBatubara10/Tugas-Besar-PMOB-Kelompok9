// Sekali jalan: ubah password yang masih teks biasa menjadi hash bcrypt.
// Dibutuhkan karena login lama menerima password teks biasa; login baru
// hanya menerima hash bcrypt.
//
// Jalankan dari folder backend:  node src/database/rehash-passwords.js
require('dotenv').config();
const bcrypt = require('bcryptjs');
const pool = require('./db');

(async () => {
    try {
        const [rows] = await pool.query(
            `SELECT id, email, password FROM users
       WHERE password NOT LIKE '$2a$%'
         AND password NOT LIKE '$2b$%'
         AND password NOT LIKE '$2y$%'`,
        );

        if (rows.length === 0) {
            console.log('Semua password sudah berupa hash bcrypt. Tidak ada yang diubah.');
            process.exit(0);
        }

        for (const row of rows) {
            const hashed = await bcrypt.hash(row.password, 10);
            await pool.query('UPDATE users SET password = ? WHERE id = ?', [hashed, row.id]);
            console.log(`Di-hash: ${row.email}`);
        }
        console.log(`Selesai. ${rows.length} akun diperbarui.`);
        process.exit(0);
    } catch (err) {
        console.error('Gagal:', err.message);
        process.exit(1);
    }
})();