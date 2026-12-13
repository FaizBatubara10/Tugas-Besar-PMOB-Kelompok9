// Aturan validasi bersama untuk backend (email, username, password).
// Aturan yang sama dipakai juga di Flutter (lib/core/utils/validators.dart).

const MIN_PASSWORD_LENGTH = 8;
const MAX_PASSWORD_BYTES = 72; // batas bcrypt: lebih dari 72 byte diabaikan

// Email kampus: @unand.ac.id dan semua subdomainnya (mis. student.unand.ac.id).
// Email selalu dinormalkan ke huruf kecil (trim + lowercase) sebelum dicek,
// jadi "Faiz@Student.Unand.ac.id" dan "faiz@student.unand.ac.id" sama.
const CAMPUS_EMAIL_RE = /^[a-z0-9._%+-]+@(?:[a-z0-9-]+\.)*unand\.ac\.id$/;
const USERNAME_RE = /^[a-z0-9_.]{3,30}$/;

/**
 * Format email tunggal di seluruh aplikasi: buang spasi di tepi dan jadikan
 * huruf kecil. Aturan yang sama dipakai Flutter (Validators.normalizeEmail).
 */
function normalizeEmail(value) {
    return String(value ?? '').trim().toLowerCase();
}

function isCampusEmail(email) {
    return CAMPUS_EMAIL_RE.test(email);
}

function normalizeUsername(value) {
    return String(value ?? '').trim().toLowerCase();
}

/** Mengembalikan pesan error, atau null jika valid. */
function validateUsername(username) {
    if (!USERNAME_RE.test(username)) {
        return 'Username 3-30 karakter: huruf kecil, angka, titik, atau garis bawah.';
    }
    return null;
}

/** Mengembalikan pesan error, atau null jika valid. */
function validatePassword(password) {
    if (typeof password !== 'string' || password.length === 0) {
        return 'Password wajib diisi.';
    }
    if (password.length < MIN_PASSWORD_LENGTH) {
        return `Password minimal ${MIN_PASSWORD_LENGTH} karakter.`;
    }
    if (Buffer.byteLength(password, 'utf8') > MAX_PASSWORD_BYTES) {
        return `Password terlalu panjang (maksimal ${MAX_PASSWORD_BYTES} byte).`;
    }
    if (!/[A-Za-z]/.test(password) || !/\d/.test(password)) {
        return 'Password harus mengandung huruf dan angka.';
    }
    return null;
}

module.exports = {
    MIN_PASSWORD_LENGTH,
    normalizeEmail,
    isCampusEmail,
    normalizeUsername,
    validateUsername,
    validatePassword,
};