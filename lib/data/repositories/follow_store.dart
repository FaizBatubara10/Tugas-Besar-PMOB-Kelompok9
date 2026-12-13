import 'package:flutter/foundation.dart';

import 'package:unand_space/data/repositories/thread_repository.dart';

/// Sumber tunggal status "ikuti" ke pengguna lain (tersimpan di server).
/// Beranda, detail utas, dan profil pengguna membaca dari sini, jadi
/// mengikuti dari satu tempat langsung terlihat di tempat lain.
class FollowStore extends ChangeNotifier {
  FollowStore._();
  static final FollowStore instance = FollowStore._();

  final Map<String, bool> _state = {};
  final Set<String> _busy = {};

  bool isFollowing(String? userId) =>
      userId != null && (_state[userId] ?? false);

  bool isBusy(String? userId) => userId != null && _busy.contains(userId);

  /// Mengisi status dari data server (mis. `is_followed` pada daftar utas).
  /// Diabaikan saat permintaan ikuti untuk pengguna itu sedang berjalan.
  void seed(String userId, bool following) {
    if (_busy.contains(userId)) return;
    final current = _state[userId];
    _state[userId] = following;
    if ((current ?? false) != following) notifyListeners();
  }

  /// Mengikuti atau berhenti mengikuti. Tampilan langsung berubah, lalu
  /// dikembalikan bila server menolak. Mengembalikan pesan error, atau null
  /// bila berhasil.
  Future<String?> toggle(String userId) async {
    if (_busy.contains(userId)) return null;
    final wasFollowing = isFollowing(userId);
    _busy.add(userId);
    _state[userId] = !wasFollowing;
    notifyListeners();
    try {
      if (wasFollowing) {
        await ThreadRepository.instance.unfollowUser(userId);
      } else {
        await ThreadRepository.instance.followUser(userId);
      }
      return null;
    } on ThreadException catch (error) {
      _state[userId] = wasFollowing;
      return error.message;
    } finally {
      _busy.remove(userId);
      notifyListeners();
    }
  }

  /// Dipanggil saat logout atau ganti akun.
  void reset() {
    _state.clear();
    _busy.clear();
  }
}