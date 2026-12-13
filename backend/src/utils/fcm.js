const {
  applicationDefault,
  cert,
  getApps,
  initializeApp,
} = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');

// Sumber kunci Firebase (urutan prioritas):
// 1. FIREBASE_SERVICE_ACCOUNT_BASE64 : isi file JSON dalam base64 (untuk Vercel,
//    karena di sana tidak ada file di disk).
// 2. GOOGLE_APPLICATION_CREDENTIALS  : path ke file JSON (untuk laptop).
function buildCredential() {
  const b64 = process.env.FIREBASE_SERVICE_ACCOUNT_BASE64;
  if (b64) {
    const json = Buffer.from(b64, 'base64').toString('utf8');
    return cert(JSON.parse(json));
  }
  if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    return applicationDefault();
  }
  throw new Error(
    'Kunci Firebase belum diisi (FIREBASE_SERVICE_ACCOUNT_BASE64 atau GOOGLE_APPLICATION_CREDENTIALS)',
  );
}

function getMessagingClient() {
  if (getApps().length === 0) {
    initializeApp({ credential: buildCredential() });
  }
  return getMessaging();
}

async function sendPushToUser(
  db,
  userId,
  { title, body, notificationId, targetType = null, targetId = null },
) {
  try {
    const [devices] = await db.query(
      'SELECT installation_id FROM user_fcm_devices WHERE user_id = ?',
      [userId],
    );
    if (devices.length === 0) return;

    const installationIds = devices.map((device) => device.installation_id);
    const response = await getMessagingClient().sendEachForMulticast({
      tokens: installationIds,
      notification: {
        title,
        body,
      },
      data: {
        type: 'notification',
        notificationId,
        targetType: targetType || '',
        targetId: targetId || '',
      },
      android: {
        notification: {
          channelId: 'unand_space_channel',
          color: '#669900',
        },
      },
    });

    const invalidInstallationIds = [];
    response.responses.forEach((result, index) => {
      if (!result.success) {
        const code = result.error?.code;
        if (
          code === 'messaging/invalid-registration-token' ||
          code === 'messaging/registration-token-not-registered'
        ) {
          invalidInstallationIds.push(installationIds[index]);
        } else {
          console.error('FCM push gagal:', result.error?.message || code);
        }
      }
    });

    if (invalidInstallationIds.length > 0) {
      await db.query(
        'DELETE FROM user_fcm_devices WHERE installation_id IN (?)',
        [invalidInstallationIds],
      );
    }
  } catch (err) {
    console.error('FCM push gagal:', err.message);
  }
}

module.exports = { sendPushToUser };
