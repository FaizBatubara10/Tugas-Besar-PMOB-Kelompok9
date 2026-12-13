const multer = require('multer');
const path = require('path');
const fs = require('fs');
const { v4: uuidv4 } = require('uuid');

// ─── Tempat penyimpanan ─────────────────────────────────────────────
// Foto ditahan di memori dulu (bukan langsung ke disk), lalu dikirim oleh
// storeFile() ke Vercel Blob (online) atau ke folder uploads/ (lokal).
const storage = multer.memoryStorage();

// ─── File filter – hanya gambar ─────────────────────────────────────
const allowedMimeTypes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'];

const fileFilter = (_req, file, cb) => {
  if (allowedMimeTypes.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(new Error('Hanya file gambar (JPEG, PNG, GIF, WEBP) yang diizinkan.'), false);
  }
};

// ─── Batas ukuran ───────────────────────────────────────────────────
// Vercel membatasi isi satu permintaan sekitar 4,5 MB. Dengan maksimal 3 foto
// per utas, batas per foto di Vercel dibuat 1,4 MB agar totalnya tetap muat.
const defaultMaxMB = process.env.VERCEL ? 1.4 : 3;
const maxSizeMB = parseFloat(process.env.MAX_PHOTO_SIZE_MB) || defaultMaxMB;
const maxSizeBytes = Math.floor(maxSizeMB * 1024 * 1024);

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: maxSizeBytes },
});

/** Maksimal 3 gambar dengan nama field 'photos' */
const uploadPhotos = upload.array('photos', 3);

/** Satu gambar dengan nama field 'image' */
const uploadSingle = upload.single('image');

// ─── Simpan file, kembalikan alamatnya ──────────────────────────────
// Online (Vercel Blob): mengembalikan alamat https:// penuh.
// Lokal (tanpa token Blob): disimpan di backend/uploads, mengembalikan
// alamat relatif "/uploads/nama.jpg" seperti sebelumnya.
async function storeFile(file) {
  const ext = path.extname(file.originalname).toLowerCase() || '.jpg';
  const name = `${uuidv4()}${ext}`;

  if (process.env.BLOB_READ_WRITE_TOKEN || process.env.BLOB_STORE_ID) {
    const { put } = await import('@vercel/blob');
    const blob = await put(`uploads/${name}`, file.buffer, {
      access: 'public',
      contentType: file.mimetype,
      addRandomSuffix: false,
    });
    return blob.url;
  }

  const uploadDir = path.join(__dirname, '..', '..', 'uploads');
  fs.mkdirSync(uploadDir, { recursive: true });
  fs.writeFileSync(path.join(uploadDir, name), file.buffer);
  return `/uploads/${name}`;
}

module.exports = { uploadPhotos, uploadSingle, storeFile };
