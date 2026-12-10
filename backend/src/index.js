require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');

const app = express();

// ─── Middleware ──────────────────────────────────────────────────────
app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Log setiap request + status + durasi (untuk melacak request dari HP & query lambat)
app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    console.log(
      `${new Date().toISOString()} ${req.method} ${req.originalUrl} -> ${res.statusCode} (${Date.now() - start}ms)`
    );
  });
  next();
});

// Serve uploaded files as static assets
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));

// ─── Routes ─────────────────────────────────────────────────────────
const authRoutes         = require('./routes/auth');
const userRoutes         = require('./routes/users');
const communityRoutes    = require('./routes/communities');
const threadRoutes       = require('./routes/threads');
const commentRoutes      = require('./routes/comments');
const reportRoutes       = require('./routes/reports');
const notificationRoutes = require('./routes/notifications');
const followRoutes       = require('./routes/follows');

app.use('/api/v1/auth',          authRoutes);
app.use('/api/v1/users',         userRoutes);
app.use('/api/v1/communities',   communityRoutes);
app.use('/api/v1/threads',       threadRoutes);
app.use('/api/v1/comments',      commentRoutes);
app.use('/api/v1/reports',       reportRoutes);
app.use('/api/v1/notifications', notificationRoutes);
app.use('/api/v1/follows',       followRoutes);

// ─── Health check ───────────────────────────────────────────────────
app.get('/api/v1/health', (_req, res) => {
  res.json({ success: true, message: 'UnandSpace API is running' });
});

// ─── Global error handler ───────────────────────────────────────────
app.use((err, _req, res, _next) => {
  console.error('Unhandled error:', err);
  const statusCode = err.statusCode || 500;
  res.status(statusCode).json({
    success: false,
    error: err.message || 'Internal Server Error',
  });
});

// ─── Start server ───────────────────────────────────────────────────
const PORT = process.env.PORT || 3000;
// '0.0.0.0' = bisa diakses dari HP lewat WiFi, bukan hanya dari laptop
app.listen(PORT, '0.0.0.0', () => {
  console.log(`UnandSpace API running on port ${PORT}`);
});

module.exports = app;