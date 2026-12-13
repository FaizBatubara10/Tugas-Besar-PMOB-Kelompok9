const { v4: uuidv4 } = require('uuid');

async function actorNameOf(db, userId) {
  if (!userId) return 'Mahasiswa';
  const [rows] = await db.query(
    'SELECT full_name, username FROM users WHERE id = ? LIMIT 1',
    [userId],
  );
  if (!rows.length) return 'Mahasiswa';
  return rows[0].full_name || rows[0].username || 'Mahasiswa';
}

async function createNotification(
  db,
  { userId, type, title, message, actorId = null, targetType = null, targetId = null },
) {
  if (!userId || (actorId && userId === actorId)) return;
  const id = uuidv4();
  await db.query(
    `INSERT INTO notifications (id, user_id, type, title, message, actor_id, target_type, target_id)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [id, userId, type, title, message, actorId, targetType, targetId],
  );
  return {
    id,
    userId,
    type,
    title,
    message,
    actorId,
    targetType,
    targetId,
  };
}

async function notifyOnce(
  db,
  { userId, type, title, message, actorId = null, targetType = null, targetId = null },
) {
  if (!userId || (actorId && userId === actorId)) return;
  const [existing] = await db.query(
    `SELECT id FROM notifications
     WHERE user_id = ? AND type = ? AND actor_id <=> ? AND target_type <=> ? AND target_id <=> ?
     LIMIT 1`,
    [userId, type, actorId, targetType, targetId],
  );
  if (existing.length > 0) return;
  return createNotification(db, {
    userId,
    type,
    title,
    message,
    actorId,
    targetType,
    targetId,
  });
}

module.exports = { actorNameOf, createNotification, notifyOnce };
