const multer = require('multer');
const path = require('path');
const { v4: uuidv4 } = require('uuid');
const fs = require('fs');

// Ensure uploads directory exists
const uploadDir = path.join(__dirname, '..', '..', 'uploads');
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

// ─── Storage ────────────────────────────────────────────────────────
const storage = multer.diskStorage({
  destination: (_req, _file, cb) => {
    cb(null, uploadDir);
  },
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    cb(null, `${uuidv4()}${ext}`);
  },
});

// ─── File filter – images only ──────────────────────────────────────
const allowedMimeTypes = [
  'image/jpeg',
  'image/png',
  'image/gif',
  'image/webp',
];

const fileFilter = (_req, file, cb) => {
  if (allowedMimeTypes.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(new Error('Hanya file gambar (JPEG, PNG, GIF, WEBP) yang diizinkan.'), false);
  }
};

// ─── Size limit ─────────────────────────────────────────────────────
const maxSizeMB = parseInt(process.env.MAX_PHOTO_SIZE_MB, 10) || 3;
const maxSizeBytes = maxSizeMB * 1024 * 1024;

// ─── Multer instances ───────────────────────────────────────────────
const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: maxSizeBytes },
});

/** Accept up to 3 image files with field name 'photos' */
const uploadPhotos = upload.array('photos', 3);

/** Accept a single image file with field name 'image' */
const uploadSingle = upload.single('image');

module.exports = { uploadPhotos, uploadSingle };
