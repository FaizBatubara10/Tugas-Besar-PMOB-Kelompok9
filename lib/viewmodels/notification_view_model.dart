import 'package:characters/characters.dart';
import 'package:flutter/foundation.dart';

import '../data/thread_repository.dart';
import '../models/notification_item.dart';
import '../models/report.dart';
import '../models/thread_comment.dart';
import '../models/thread_post.dart';
import '../models/user_profile.dart';
import '../repositories/report_repository.dart';

/// Notifikasi mentah sebelum diubah menjadi [NotificationItem].
class _Draft {
  const _Draft({
    required this.id,
    required this.time,
    required this.type,
    required this.actorName,
    required this.message,
    required this.preview,
    required this.destination,
    this.destinationId,
  });

  final String id;
  final DateTime time;
  final NotifType type;
  final String actorName;
  final String message;
  final String preview;
  final NotifDestination destination;
  final String? destinationId;
}

/// ViewModel untuk halaman Notifikasi.
///
/// Notifikasi tidak lagi berupa data dummy. Daftarnya dibentuk dari data asli:
/// - komentar & balasan pada utas / komentar milik pengguna,
/// - penyebutan (@nama) di komentar,
/// - suara (upvote) pada utas dan komentar milik pengguna,
/// - jawaban terbaik yang dipilih pada komentar pengguna,
/// - status laporan yang dibuat pengguna (Menunggu / Dihapus / Ditolak).
///
/// Data utas dan komentar tidak bisa diamati, jadi daftar dibentuk ulang lewat
/// [refresh] (dipanggil saat aplikasi mulai, saat halaman dibuka, dan saat
/// tarik-untuk-memuat-ulang). Status "sudah dibaca" disimpan terpisah di
/// [_readIds] supaya tidak hilang ketika daftar dibentuk ulang. Daftar yang
/// ditampilkan dibatasi [pageSize] item per halaman (NFR-03).
class NotificationViewModel extends ChangeNotifier {
  NotificationViewModel(
    this._reportRepository, {
    String? currentUserName,
  }) : _currentUserName = currentUserName ?? UserProfile.demo.name {
    refresh();
  }

  final ReportRepository _reportRepository;
  final String _currentUserName;

  /// Id notifikasi yang sudah dibaca (hanya di memori).
  final Set<String> _readIds = <String>{};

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
    super.dispose();
  }

  /// Bentuk ulang daftar notifikasi dari data utas, komentar, dan laporan.
  Future<void> refresh() async {
    final generation = ++_generation;
    try {
      final drafts = await _collect();
      if (_disposed || generation != _generation) return;
      drafts.sort((a, b) => b.time.compareTo(a.time));
      _all = drafts.map(_toItem).toList(growable: false);
      _errorMessage = null;
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _errorMessage =
          'Gagal memuat notifikasi. Periksa koneksi lalu coba lagi.';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Tampilkan [pageSize] notifikasi berikutnya.
  void loadMore() {
    if (!hasMore) return;
    _visibleCount += pageSize;
    notifyListeners();
  }

  /// Tandai satu notifikasi sebagai sudah dibaca.
  void markAsRead(String id) {
    if (!_readIds.add(id)) return;
    _all = _all
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList(growable: false);
    notifyListeners();
  }

  /// Tandai semua notifikasi (termasuk yang belum ditampilkan) sudah dibaca.
  void markAllAsRead() {
    _readIds.addAll(_all.map((n) => n.id));
    _all = _all.map((n) => n.copyWith(isRead: true)).toList(growable: false);
    notifyListeners();
  }

  /// Kembalikan item berdasarkan id (untuk keperluan navigasi).
  NotificationItem? getById(String id) {
    for (final n in _all) {
      if (n.id == id) return n;
    }
    return null;
  }

  // ───────────────────────────────────────────────────────────────────────
  // Pembentukan notifikasi
  // ───────────────────────────────────────────────────────────────────────

  NotificationItem _toItem(_Draft d) => NotificationItem(
        id: d.id,
        type: d.type,
        actorName: d.actorName,
        message: d.message,
        preview: d.preview,
        timeAgo: _timeAgo(d.time),
        isRead: _readIds.contains(d.id),
        isToday: _isSameDay(d.time, DateTime.now()),
        destination: d.destination,
        destinationId: d.destinationId,
      );

  Future<List<_Draft>> _collect() async {
    final repo = ThreadRepository.instance;
    final drafts = <_Draft>[];

    for (final thread in repo.threads) {
      final comments = await repo.fetchComments(thread.id);
      drafts.addAll(_fromThread(thread, comments));
    }

    List<Report> reports = const [];
    try {
      reports = await _reportRepository.getMyReports();
    } catch (_) {
      // Laporan gagal dimuat: notifikasi utas tetap ditampilkan.
    }
    drafts.addAll(reports.map(_fromReport));
    return drafts;
  }

  List<_Draft> _fromThread(ThreadPost thread, List<ThreadComment> comments) {
    final me = _currentUserName;
    final drafts = <_Draft>[];
    final byId = <String, ThreadComment>{
      for (final c in comments) c.id: c,
    };

    // Suara pada utas milik pengguna.
    // Waktu suara tidak dicatat, jadi dipakai waktu utas dibuat / diubah.
    if (thread.authorName == me && thread.upvoteCount > 0) {
      drafts.add(_Draft(
        id: 'tl:${thread.id}:${thread.upvoteCount}',
        time: thread.updatedAt ?? thread.createdAt,
        type: NotifType.like,
        actorName: '${thread.upvoteCount} mahasiswa',
        message: 'menyukai utas Anda',
        preview: _snippet(thread.title),
        destination: NotifDestination.thread,
        destinationId: thread.id,
      ));
    }

    for (final c in comments) {
      if (c.isDeleted) continue;

      // Komentar milik pengguna: cek suara dan jawaban terbaik.
      if (c.authorName == me) {
        if (c.upvoteCount > 0) {
          drafts.add(_Draft(
            id: 'cl:${c.id}:${c.upvoteCount}',
            time: c.createdAt,
            type: NotifType.like,
            actorName: '${c.upvoteCount} mahasiswa',
            message: 'menyukai komentar Anda',
            preview: '"${_snippet(c.content)}"',
            destination: NotifDestination.thread,
            destinationId: thread.id,
          ));
        }
        if (thread.acceptedCommentId == c.id && thread.authorName != me) {
          drafts.add(_Draft(
            id: 'acc:${thread.id}:${c.id}',
            time: c.createdAt,
            type: NotifType.reply,
            actorName:
                thread.isAnonymous ? 'Mahasiswa Anonim' : thread.authorName,
            message: 'memilih komentar Anda sebagai jawaban terbaik',
            preview: '"${_snippet(c.content)}"',
            destination: NotifDestination.thread,
            destinationId: thread.id,
          ));
        }
        continue;
      }

      // Komentar orang lain: apakah ditujukan ke pengguna?
      final parent = c.parentId == null ? null : byId[c.parentId];
      final mentioned = _mentions(c.content, me);
      final repliedToMe =
          parent != null && !parent.isDeleted && parent.authorName == me;
      final commentedOnMyThread =
          c.parentId == null && thread.authorName == me;

      final String message;
      final NotifType type;
      if (mentioned) {
        type = NotifType.mention;
        message = 'menandai Anda di "${_snippet(thread.title, 40)}"';
      } else if (repliedToMe) {
        type = NotifType.reply;
        message = 'membalas komentar Anda';
      } else if (commentedOnMyThread) {
        type = NotifType.reply;
        message = 'mengomentari utas Anda';
      } else {
        continue;
      }

      drafts.add(_Draft(
        id: 'c:${c.id}',
        time: c.createdAt,
        type: type,
        actorName: c.authorName,
        message: message,
        preview: '"${_snippet(c.content)}"',
        destination: NotifDestination.thread,
        destinationId: thread.id,
      ));
    }
    return drafts;
  }

  _Draft _fromReport(Report r) {
    // Id laporan demo sudah diawali '#', jadi jangan ditambah lagi.
    final code = r.code ?? (r.id.startsWith('#') ? r.id : '#${r.id}');
    final String message;
    final String preview;
    switch (r.status) {
      case ReportStatus.menunggu:
        message = 'menerima laporan Anda $code';
        preview = 'Laporan Anda sedang menunggu ditinjau moderator.';
      case ReportStatus.diproses:
        message = 'menghapus konten yang Anda laporkan ($code)';
        preview = 'Terima kasih telah menjaga keamanan ruang diskusi Anda.';
      case ReportStatus.ditolak:
        message = 'menolak laporan Anda $code';
        preview = 'Konten dinilai tidak melanggar aturan komunitas.';
    }
    return _Draft(
      id: 'r:${r.id}:${r.status.name}',
      time: r.createdAt,
      type: NotifType.moderation,
      actorName: 'Tim Moderasi',
      message: message,
      preview: preview,
      destination: NotifDestination.myReports,
    );
  }

  // ───────────────────────────────────────────────────────────────────────
  // Helper
  // ───────────────────────────────────────────────────────────────────────

  /// True jika [content] menyebut pengguna lewat "@nama" (nama lengkap atau
  /// nama depan).
  static bool _mentions(String content, String me) {
    final name = me.trim().toLowerCase();
    if (name.isEmpty) return false;
    final text = content.toLowerCase();
    final first = name.split(RegExp(r'\s+')).first;
    return text.contains('@$name') || text.contains('@$first');
  }

  static String _snippet(String text, [int max = 80]) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.characters.length <= max) return clean;
    return '${clean.characters.take(max)}...';
  }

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