require('dotenv').config();
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

async function seed() {
  const connection = await mysql.createConnection({
    host:     process.env.DB_HOST || 'localhost',
    port:     parseInt(process.env.DB_PORT || '3306', 10),
    user:     process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'unandspace',
    multipleStatements: true,
  });

  try {
    console.log('Menyuntikkan data dummy (seed data)...');
    const sqlPath = path.join(__dirname, 'seed.sql');
    const sql = fs.readFileSync(sqlPath, 'utf8');

    await connection.query(sql);
    console.log('Data dummy UnandSpace berhasil dimasukkan!');
  } catch (err) {
    console.error('Seeding gagal:', err.message);
  } finally {
    await connection.end();
  }
}

seed();

