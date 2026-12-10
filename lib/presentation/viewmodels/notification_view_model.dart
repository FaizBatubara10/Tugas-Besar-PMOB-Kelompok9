import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:unand_space/models/notification_item.dart';
import 'package:unand_space/notification_service.dart';
import 'package:unand_space/services/api_service.dart';

/// ViewModel untuk halaman Notifikasi.
///
/// Daftar notifikasi diambil dari backend (tabel `notifications` di MySQL)
/// lewat `GET /notifications`. Status "sudah dibaca" disimpan di server
/// (`PUT /notifications/:id/read` dan `PUT /notifications/read-all`).
/// Daftar dimuat ulang lewat [refresh] (saat aplikasi mulai, saat halaman
/// dibuka, tarik-untuk-memuat-ulang, dan polling berkala). Daftar yang
/// ditampilkan dibatasi [pageSize] item per halaman (NFR-03).
class NotificationViewModel extends ChangeNotifier {
  NotificationViewModel() {
    refresh();
  }

  /// Maksimal item per halaman (NFR-03).
  static const int pageSize = 20;

  /// Semua notifikasi hasil pembentukan, terbaru di atas.
  List<NotificationItem> _all = const [];

  /// Jumlah item yang ditampilkan; bertambah [pageSize] setiap [loadMore].
  int _visibleCount = pageSize;

  bool _isLoading = true;
  String? _errorMessage;
  bool _disposed = false;
  int _generation = 0;

  /// Id notifikasi yang sudah pernah dimunculkan sebagai notifikasi sistem.
  final Set<String> _announcedIds = <String>{};

  /// Refresh pertama hanya mencatat notifikasi lama (tanpa memunculkannya),
  /// supaya HP tidak "meledak" notifikasi setiap aplikasi dibuka.
  bool _baselineDone = false;

  Timer? _pollTimer;

  /// Maksimal notifikasi sistem yang dimunculkan satu per satu sekaligus.
  static const int _maxPopupsPerCheck = 3;

  /// Mulai polling berkala (NFR-09). Tiap [interval], daftar notifikasi
  /// dibentuk ulang; yang baru dimunculkan sebagai notifikasi di atas layar.
  void startPolling({Duration interval = const Duration(seconds: 15)}) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(interval, (_) => refresh());
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Item yang ditampilkan, maksimal [pageSize] per halaman (NFR-03).
  List<NotificationItem> get items =>
      _all.take(_visibleCount).toList(growable: false);

  bool get isLoading => _isLoading;

  /// Pesan kesalahan jika pemuatan gagal (NFR-11), null jika tidak ada.
  String? get errorMessage => _errorMessage;

  /// True jika masih ada notifikasi yang belum ditampilkan.
  bool get hasMore => _all.length > _visibleCount;

  List<NotificationItem> get todayItems =>
      items.where((n) => n.isToday).toList();

  List<NotificationItem> get previousItems =>
      items.where((n) => !n.isToday).toList();

  /// Jumlah belum dibaca dihitung dari SEMUA notifikasi (bukan hanya yang
  /// sudah tampil), supaya badge di menu bawah selalu akurat.
  int get unreadCount => _all.where((n) => !n.isRead).length;

  bool get allRead => unreadCount == 0;

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }

  /// Muat ulang daftar notifikasi dari backend.
  Future<void> refresh() async {
    // Belum login (tidak ada token): jangan memanggil server.
    if (ApiService.instance.token == null) {
      _isLoading = false;
      if (!_disposed) notifyListeners();
      return;
    }
    final generation = ++_generation;
    try {
      final items = await _fetchFromServer();
      if (_disposed || generation != _generation) return;
      _all = items; // server sudah mengurutkan terbaru di atas
      _errorMessage = null;
      _announceNew(_all);
    } catch (e) {
      if (_disposed || generation != _generation) return;
      debugPrint('Notifikasi GAGAL dimuat: $e');
      _errorMessage = e is ApiException
          ? e.message
          : 'Gagal memuat notifikasi. Periksa koneksi lalu coba lagi.';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Munculkan notifikasi sistem untuk item yang belum pernah diumumkan.
  void _announceNew(List<NotificationItem> items) {
    final fresh = <NotificationItem>[];
    for (final n in items) {
      if (_announcedIds.add(n.id) && _baselineDone && !n.isRead) {
        fresh.add(n);
      }
    }
    _baselineDone = true;
    if (fresh.isEmpty) return;

    // `items` sudah terurut terbaru di atas; tampilkan yang terlama dulu
    // supaya yang terbaru berada paling atas di bilah notifikasi HP.
    final shown = fresh.take(_maxPopupsPerCheck).toList().reversed;
    for (final n in shown) {
      NotificationService.show(
        '${n.actorName} ${n.message}',
        n.preview,
        payload: n.id,
      );
    }

    final rest = fresh.length - _maxPopupsPerCheck;
    if (rest > 0) {
      NotificationService.show(
        'UnandSpace',
        '+$rest notifikasi baru lainnya',
      );
    }
  }

  /// Tampilkan [pageSize] notifikasi berikutnya.
  void loadMore() {
    if (!hasMore) return;
    _visibleCount += pageSize;
    notifyListeners();
  }

  /// Tandai satu notifikasi sebagai sudah dibaca (disimpan di server).
  void markAsRead(String id) {
    final index = _all.indexWhere((n) => n.id == id);
    if (index < 0 || _all[index].isRead) return;
    _all = [
      for (final n in _all) n.id == id ? n.copyWith(isRead: true) : n,
    ];
    notifyListeners();
    ApiService.instance.put('/notifications/$id/read').catchError((Object e) {
      debugPrint('markAsRead GAGAL: $e');
      return null;
    });
  }

  /// Tandai semua notifikasi (termasuk yang belum ditampilkan) sudah dibaca.
  void markAllAsRead() {
    if (_all.every((n) => n.isRead)) return;
    _all = [for (final n in _all) n.copyWith(isRead: true)];
    notifyListeners();
    ApiService.instance.put('/notifications/read-all').catchError((Object e) {
      debugPrint('markAllAsRead GAGAL: $e');
      return null;
    });
  }

  /// Kembalikan item berdasarkan id (untuk keperluan navigasi).
  NotificationItem? getById(String id) {
    for (final n in _all) {
      if (n.id == id) return n;
    }
    return null;
  }

  // ───────────────────────────────────────────────────────────────────────
  // Pengambilan data dari backend
  // ───────────────────────────────────────────────────────────────────────

  static const int _serverPageSize = 20;
  static const int _maxServerPages = 5;

  Future<List<NotificationItem>> _fetchFromServer() async {
    final result = <NotificationItem>[];
    for (var page = 1; page <= _maxServerPages; page++) {
      final res = await ApiService.instance.get(
        '/notifications',
        queryParams: {'page': '$page', 'limit': '$_serverPageSize'},
      );
      if (res is! List) {
        throw const ApiException('Respons notifikasi dari server tidak valid.');
      }
      for (final raw in res) {
        result.add(_fromMap(Map<String, dynamic>.from(raw as Map)));
      }
      if (res.length < _serverPageSize) break;
    }
    return result;
  }

  /// Kata kerja yang dipakai backend setelah nama pelaku, mis.
  /// "Dea membalas komentar Anda ...". Dipakai untuk memisahkan nama
  /// (ditebalkan di layar) dari sisa kalimat.
  static const List<String> _verbs = [
    'membalas',
    'mengomentari',
    'menyukai',
    'menyematkan',
    'mulai mengikuti',
    'mengikuti',
  ];

  NotificationItem _fromMap(Map<String, dynamic> m) {
    final serverType = m['type']?.toString() ?? '';
    final title = m['title']?.toString() ?? '';
    final fullMessage = m['message']?.toString() ?? '';
    final createdAt = m['created_at'] != null
        ? (DateTime.tryParse(m['created_at'].toString()) ?? DateTime.now())
        : DateTime.now();

    String actor = title.isEmpty ? 'UnandSpace' : title;
    String message = fullMessage;
    String preview = '';

    // "Nama kata-kerja ... \"cuplikan\"" -> nama, sisa kalimat, cuplikan.
    for (final verb in _verbs) {
      final idx = fullMessage.indexOf(' $verb ');
      if (idx > 0) {
        actor = fullMessage.substring(0, idx);
        message = fullMessage.substring(idx + 1);
        break;
      }
    }
    final q = message.indexOf('"');
    if (q > 0 && message.trimRight().endsWith('"')) {
      preview = message.substring(q);
      message = message.substring(0, q).trimRight();
      if (message.endsWith(':')) {
        message = message.substring(0, message.length - 1);
      }
    }

    final NotifType type;
    switch (serverType) {
      case 'upvote':
        type = NotifType.like;
      case 'announcement':
      case 'pinned':
        type = NotifType.announcement;
      case 'report_status':
        type = NotifType.moderation;
      case 'new_follower':
        type = NotifType.mention;
      default: // comment, reply, accepted_answer
        type = NotifType.reply;
    }

    final targetType = m['target_type']?.toString();
    final targetId = m['target_id']?.toString();
    NotifDestination destination = NotifDestination.none;
    switch (targetType) {
      case 'thread':
      case 'comment':
        destination = NotifDestination.thread;
      case 'community':
        destination = NotifDestination.community;
      case 'report':
        destination = NotifDestination.myReports;
    }

    return NotificationItem(
      id: m['id'].toString(),
      type: type,
      actorName: actor,
      message: message,
      preview: preview,
      timeAgo: _timeAgo(createdAt),
      isRead: m['is_read'] == 1 || m['is_read'] == true,
      isToday: _isSameDay(createdAt, DateTime.now()),
      destination: destination,
      destinationId: targetId,
    );
  }

  // ───────────────────────────────────────────────────────────────────────
  // Helper
  // ───────────────────────────────────────────────────────────────────────

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    return '${diff.inDays} hari lalu';
  }
}
