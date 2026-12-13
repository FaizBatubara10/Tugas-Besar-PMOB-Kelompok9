const jwt = require('jsonwebtoken');

const VERIFY_OPTIONS = { algorithms: ['HS256'] };

/**
 * Required authentication middleware.
 * Extracts and verifies the Bearer token from the Authorization header.
 * Attaches { id, email } to req.user.
 */
const authenticate = (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        error: 'Akses ditolak. Token tidak ditemukan.',
      });
    }

    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, process.env.JWT_SECRET, VERIFY_OPTIONS);

    req.user = { id: decoded.id, email: decoded.email };
    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({
        success: false,
        error: 'Token telah kedaluwarsa.',
      });
    }
    return res.status(401).json({
      success: false,
      error: 'Token tidak valid.',
    });
  }
};

/**
 * Optional authentication middleware.
 * If a valid token is present, attaches user to req.user.
 * If not, continues without failing.
 */
const optionalAuth = (req, _res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (authHeader && authHeader.startsWith('Bearer ')) {
      const token = authHeader.split(' ')[1];
      const decoded = jwt.verify(token, process.env.JWT_SECRET, VERIFY_OPTIONS);
      req.user = { id: decoded.id, email: decoded.email };
    }
  } catch (_err) {
    req.user = null;
  }
  next();
};

module.exports = { authenticate, optionalAuth };