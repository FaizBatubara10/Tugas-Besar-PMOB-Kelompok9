import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notifikasi sistem (heads-up di bagian atas layar HP) tanpa Firebase.
///
/// Dipakai oleh [NotificationViewModel]: tiap kali polling menemukan
/// notifikasi baru, [show] dipanggil dan Android menampilkannya di atas layar.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'unand_space_channel';
  static const String _channelName = 'Notifikasi UnandSpace';

  static bool _ready = false;
  static int _nextId = 0;

  /// Dipanggil saat pengguna mengetuk notifikasi sistem.
  static void Function(String? payload)? _onTap;

  /// Panggil sekali di `main()` sebelum `runApp`.
  ///
  /// [onTap] dijalankan ketika pengguna mengetuk notifikasi; isinya biasanya
  /// membuka halaman Notifikasi.
  static Future<void> init({void Function(String? payload)? onTap}) async {
    if (_ready) return;
    _onTap = onTap;

    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
        onDidReceiveNotificationResponse: (response) =>
            _onTap?.call(response.payload),
      );

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      // Android 13+ wajib meminta izin. Kalau ditolak, aplikasi tetap
      // berjalan; notifikasi hanya tampil di halaman Notifikasi.
      await androidPlugin?.requestNotificationsPermission();

      // Channel dibuat eksplisit dengan importance max supaya heads-up muncul.
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'Komentar, balasan, jawaban terbaik, dan status laporan',
          importance: Importance.max,
        ),
      );

      _ready = true;
    } catch (e) {
      // Platform tanpa plugin (web, test): abaikan, jangan menjatuhkan app.
      debugPrint('NotificationService.init gagal: $e');
    }
  }

  /// Tampilkan satu notifikasi sistem. Aman dipanggil walau [init] gagal.
  static Future<void> show(
    String title,
    String body, {
    String? payload,
  }) async {
    if (!_ready) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        importance: Importance.max, // melayang di atas layar
        priority: Priority.high,
      ),
    );

    try {
      await _plugin.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('NotificationService.show gagal: $e');
    }
  }
}