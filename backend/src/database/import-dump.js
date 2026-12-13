// Impor file dump SQL (hasil Export phpMyAdmin) ke TiDB Cloud.
//
// Pakai:
//   $env:IMPORT_HOST = "gateway01.ap-southeast-1.prod.aws.tidbcloud.com"
//   $env:IMPORT_PORT = "4000"
//   $env:IMPORT_USER = "xxxx.root"
//   $env:IMPORT_PASSWORD = Read-Host "Password TiDB"
//   node src\database\import-dump.js "C:\path\unandspace.sql"
//
// Aman: skrip berhenti kalau database tujuan sudah berisi tabel,
// jadi tidak menimpa data yang ada.

const fs = require('fs');
const mysql = require('mysql2/promise');

const DB_NAME = process.env.IMPORT_DB || 'unandspace';

/**
 * Memecah isi dump menjadi pernyataan SQL satu per satu.
 * Titik koma di dalam teks (tanda kutip) tidak dianggap pemisah.
 * Baris komentar (-- dan #) serta blok /* ... *\/ dilewati.
 */
function splitStatements(sql) {
  const out = [];
  let cur = '';
  let i = 0;
  const n = sql.length;

  while (i < n) {
    const ch = sql[i];
    const next = sql[i + 1];

    // Komentar baris: "-- " atau "#"
    if ((ch === '-' && next === '-' && (sql[i + 2] === ' ' || sql[i + 2] === '\n' || sql[i + 2] === '\r')) || ch === '#') {
      while (i < n && sql[i] !== '\n') i++;
      continue;
    }

    // Komentar blok /* ... */ (termasuk /*!40101 ... */)
    if (ch === '/' && next === '*') {
      i += 2;
      while (i < n && !(sql[i] === '*' && sql[i + 1] === '/')) i++;
      i += 2;
      continue;
    }

    // Teks bertanda kutip: ' " `
    if (ch === "'" || ch === '"' || ch === '`') {
      const quote = ch;
      cur += ch;
      i++;
      while (i < n) {
        const c = sql[i];
        cur += c;
        if (c === '\\' && quote !== '`') {
          // karakter escape: salin karakter berikutnya apa adanya
          i++;
          if (i < n) cur += sql[i];
          i++;
          continue;
        }
        if (c === quote) {
          if (sql[i + 1] === quote) {
            // kutip ganda di dalam teks ('' atau "")
            cur += sql[i + 1];
            i += 2;
            continue;
          }
          i++;
          break;
        }
        i++;
      }
      continue;
    }

    if (ch === ';') {
      const stmt = cur.trim();
      if (stmt) out.push(stmt);
      cur = '';
      i++;
      continue;
    }

    cur += ch;
    i++;
  }

  const last = cur.trim();
  if (last) out.push(last);
  return out;
}

async function main() {
  const file = process.argv[2];
  if (!file) {
    console.error('Cara pakai: node src\\database\\import-dump.js "C:\\path\\unandspace.sql"');
    process.exit(1);
  }
  if (!fs.existsSync(file)) {
    console.error(`File tidak ditemukan: ${file}`);
    process.exit(1);
  }

  const { IMPORT_HOST, IMPORT_PORT, IMPORT_USER, IMPORT_PASSWORD } = process.env;
  if (!IMPORT_HOST || !IMPORT_USER || !IMPORT_PASSWORD) {
    console.error('IMPORT_HOST, IMPORT_USER, dan IMPORT_PASSWORD harus diisi dulu.');
    process.exit(1);
  }

  const sql = fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '');
  const statements = splitStatements(sql);
  console.log(`Dump dibaca: ${statements.length} pernyataan SQL.`);

  const conn = await mysql.createConnection({
    host: IMPORT_HOST,
    port: parseInt(IMPORT_PORT || '4000', 10),
    user: IMPORT_USER,
    password: IMPORT_PASSWORD,
    ssl: { minVersion: 'TLSv1.2', rejectUnauthorized: true },
    charset: 'utf8mb4',
  });
  console.log(`Terhubung ke ${IMPORT_HOST}`);

  try {
    await conn.query(
      `CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`,
    );
    await conn.query(`USE \`${DB_NAME}\``);

    const [existing] = await conn.query('SHOW TABLES');
    if (existing.length > 0) {
      console.error(
        `Database "${DB_NAME}" di TiDB sudah berisi ${existing.length} tabel. ` +
          'Impor dibatalkan supaya tidak menimpa data. Kosongkan dulu kalau memang ingin mengulang.',
      );
      process.exit(1);
    }

    await conn.query('SET FOREIGN_KEY_CHECKS = 0');

    let done = 0;
    for (const stmt of statements) {
      const head = stmt.slice(0, 80).replace(/\s+/g, ' ');
      try {
        await conn.query(stmt);
      } catch (err) {
        console.error(`Gagal pada pernyataan #${done + 1}: ${head}...`);
        throw err;
      }
      done++;
    }

    await conn.query('SET FOREIGN_KEY_CHECKS = 1');
    console.log(`${done} pernyataan berhasil dijalankan.`);

    const [tables] = await conn.query('SHOW TABLES');
    console.log('\nIsi database di TiDB:');
    for (const row of tables) {
      const name = Object.values(row)[0];
      const [[c]] = await conn.query(`SELECT COUNT(*) AS jumlah FROM \`${name}\``);
      console.log(`  ${name}: ${c.jumlah}`);
    }
    console.log('\nSelesai.');
  } finally {
    await conn.end();
  }
}

main().catch((err) => {
  console.error(`Impor GAGAL: ${err.message}`);
  process.exit(1);
});
