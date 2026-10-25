import 'package:flutter/foundation.dart';

import '../data/community_dummy_data.dart';
import '../models/community.dart';

/// Menyimpan komunitas mana saja yang diikuti pengguna, terpisah dari model
/// [Community] supaya model dan fitur moderator tidak ikut berubah.
///
/// Aturan:
/// - Pembuat dan moderator otomatis menjadi anggota (lihat [Community.myRole])
///   dan tidak bisa keluar lewat tombol Gabung/Keluar.
/// - Pengguna biasa (guest) bisa gabung dan keluar dengan bebas.
///
/// Sementara hanya di memori (hilang saat aplikasi ditutup).
class CommunityMembershipViewModel extends ChangeNotifier {
  CommunityMembershipViewModel({
    Set<String> initiallyJoined = kDummyInitiallyJoinedIds,
  }) : _initiallyJoined = Set<String>.of(initiallyJoined) {
    _joined.addAll(_initiallyJoined);
  }

  /// Komunitas (peran guest) yang sudah diikuti sejak awal.
  final Set<String> _initiallyJoined;

  /// Komunitas (peran guest) yang sedang diikuti.
  final Set<String> _joined = <String>{};

  bool isMember(Community community) =>
      community.myRole != CommunityRole.guest ||
      _joined.contains(community.id);

  /// Hanya pengguna biasa yang boleh keluar. Pembuat dan moderator tidak.
  bool canLeave(Community community) => community.myRole == CommunityRole.guest;

  /// Jumlah anggota yang sudah memperhitungkan aksi gabung/keluar pengguna.
  int memberCountOf(Community community) {
    if (community.myRole != CommunityRole.guest) return community.memberCount;
    final was = _initiallyJoined.contains(community.id);
    final now = _joined.contains(community.id);
    if (now && !was) return community.memberCount + 1;
    if (!now && was) return community.memberCount - 1;
    return community.memberCount;
  }

  /// Komunitas yang diikuti dari daftar [all].
  List<Community> memberOf(Iterable<Community> all) =>
      all.where(isMember).toList();

  void join(Community community) {
    if (community.myRole != CommunityRole.guest) return;
    if (_joined.add(community.id)) notifyListeners();
  }

  /// Mengembalikan false kalau tidak diizinkan keluar (pembuat / moderator).
  bool leave(Community community) {
    if (!canLeave(community)) return false;
    if (_joined.remove(community.id)) notifyListeners();
    return true;
  }
}