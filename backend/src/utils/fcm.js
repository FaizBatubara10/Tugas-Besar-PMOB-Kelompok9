const { applicationDefault, getApps, initializeApp } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');

function getMessagingClient() {
  if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    throw new Error(
      'GOOGLE_APPLICATION_CREDENTIALS belum diisi untuk Firebase Admin',
    );
  }

  if (getApps().length === 0) {
    initializeApp({ credential: applicationDefault() });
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
