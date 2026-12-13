import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:unand_space/config/routing/app_routes.dart';
import 'package:unand_space/services/api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Pesan background diterima: ${message.messageId}');
  debugPrint('Data: ${message.data}');
}

/// Notifikasi lokal dan Firebase Cloud Messaging.
///
/// Dipakai oleh [NotificationViewModel]: tiap kali polling menemukan
/// notifikasi baru, [show] dipanggil dan Android menampilkannya di atas layar.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'unand_space_channel';
  static const String _channelName = 'Notifikasi UnandSpace';

  static bool _localReady = false;
  static bool _fcmReady = false;
  static GlobalKey<NavigatorState>? _navigatorKey;
  static StreamSubscription<String>? _registrationSubscription;

  static final ValueNotifier<String?> installationId = ValueNotifier<String?>(
    null,
  );
  static final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  /// Dipanggil saat pengguna mengetuk notifikasi sistem.
  static void Function(String? payload)? _onTap;

  /// Panggil sekali di `main()` sebelum `runApp`.
  ///
  /// [onTap] dijalankan ketika pengguna mengetuk notifikasi; isinya biasanya
  /// membuka halaman Notifikasi.
  static Future<void> init({
    required GlobalKey<NavigatorState> navigatorKey,
    void Function(String? payload)? onTap,
  }) async {
    _navigatorKey = navigatorKey;
    _onTap = onTap;

    await _initLocalNotifications();
    await _initFcm();
  }

  static Future<void> _initLocalNotifications() async {
    if (_localReady) return;

    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
        onDidReceiveNotificationResponse: (response) =>
            _onTap?.call(response.payload),
      );

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      // Channel dibuat eksplisit dengan importance max supaya heads-up muncul.
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'Komentar, balasan, jawaban terbaik, dan status laporan',
          importance: Importance.max,
        ),
      );

      _localReady = true;
    } catch (e) {
      // Platform tanpa plugin (web, test): abaikan, jangan menjatuhkan app.
      debugPrint('NotificationService.init gagal: $e');
    }
  }

  static Future<void> _initFcm() async {
    if (_fcmReady) return;

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      authorizationStatus.value = settings.authorizationStatus;
      debugPrint('Status izin: ${settings.authorizationStatus}');

      await _registrationSubscription?.cancel();
      _registrationSubscription = messaging.onRegistered.listen(
        (String id) {
          installationId.value = id;
          debugPrint('Firebase Installation ID: $id');
          registerInstallationIdWithBackend(id);
        },
        onError: (Object error) {
          debugPrint('Gagal registrasi ke FCM: $error');
        },
      );

      await messaging.register();
      _listenFcmMessages();
      await _handleInitialMessage();
      _fcmReady = true;
    } catch (e) {
      debugPrint('FCM init gagal: $e');
    }
  }

  static void _listenFcmMessages() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Pesan foreground: ${message.messageId}');
      debugPrint('Data pesan: ${message.data}');
      _showInAppBanner(message);
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
  }

  static Future<void> _handleInitialMessage() async {
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleMessageTap(initialMessage);
    });
  }

  static void _showInAppBanner(RemoteMessage message) {
    final overlayContext = _navigatorKey?.currentState?.overlay?.context;
    if (overlayContext == null) return;

    final title = message.notification?.title ?? 'Notifikasi baru';
    final body = message.notification?.body;
    final theme = Theme.of(overlayContext);
    ScaffoldMessenger.of(overlayContext).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        backgroundColor: theme.colorScheme.inverseSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
        content: Row(
          children: [
            Icon(
              Icons.notifications_active_rounded,
              color: theme.colorScheme.onInverseSurface,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onInverseSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (body != null && body.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onInverseSurface,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _handleMessageTap(RemoteMessage message) {
    final type = message.data['type'];
    if (type == 'notification') {
      _navigatorKey?.currentState?.pushNamed(AppRoutes.notification);
      return;
    }

    debugPrint('Notifikasi tanpa data navigasi: ${message.data}');
  }

  static Future<void> registerInstallationIdWithBackend([
    String? installationIdValue,
  ]) async {
    final id = installationIdValue ?? installationId.value;
    if (id == null || ApiService.instance.token == null) return;

    try {
      await ApiService.instance.put(
        '/notifications/device',
        body: {'installation_id': id},
      );
    } catch (e) {
      debugPrint('Registrasi FID ke backend gagal: $e');
    }
  }

  static Future<void> unregisterInstallationIdWithBackend() async {
    final id = installationId.value;
    if (id == null || ApiService.instance.token == null) return;

    try {
      await ApiService.instance.put(
        '/notifications/device/unregister',
        body: {'installation_id': id},
      );
    } catch (e) {
      debugPrint('Penghapusan FID dari backend gagal: $e');
    }
  }
}
