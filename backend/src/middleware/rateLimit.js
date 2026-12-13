// Pembatas percobaan sederhana (tanpa dependensi) di memori server.
// Dipakai untuk login / OTP / lupa password agar tidak bisa ditebak berulang.
// Untuk deployment banyak server, ganti dengan express-rate-limit + Redis.

function rateLimit({ windowMs = 15 * 60 * 1000, max = 20, message } = {}) {
  const hits = new Map(); // key -> { count, resetAt }

  // Bersihkan entri kedaluwarsa agar memori tidak terus bertambah.
  const timer = setInterval(() => {
    const now = Date.now();
    for (const [key, v] of hits) {
      if (v.resetAt <= now) hits.delete(key);
    }
  }, windowMs);
  timer.unref();

  return (req, res, next) => {
    const key = req.ip;
    const now = Date.now();
    let entry = hits.get(key);
    if (!entry || entry.resetAt <= now) {
      entry = { count: 0, resetAt: now + windowMs };
      hits.set(key, entry);
    }
    entry.count += 1;

    if (entry.count > max) {
      const retryAfter = Math.ceil((entry.resetAt - now) / 1000);
      res.set('Retry-After', String(retryAfter));
      return res.status(429).json({
        success: false,
        error:
          message ||
          'Terlalu banyak percobaan. Coba lagi dalam beberapa menit.',
      });
    }
    next();
  };
}

module.exports = { rateLimit };
