import 'package:flutter/foundation.dart';

import 'package:unand_space/data/community_dummy_data.dart';
import 'package:unand_space/models/community.dart';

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

  /// Komunitas (peran guest) yang sedang diikuti pada sesi ini.
  final Set<String> _joined = <String>{};

  /// Komunitas yang ditinggalkan (keluar) pada sesi ini.
  final Set<String> _left = <String>{};

  bool isMember(Community community) {
    if (community.myRole != CommunityRole.guest) return true;
    if (_joined.contains(community.id)) return true;
    if (_left.contains(community.id)) return false;
    return community.isJoinedByDefault ||
        _initiallyJoined.contains(community.id);
  }

  /// Hanya pengguna biasa yang boleh keluar. Pembuat dan moderator tidak.
  bool canLeave(Community community) => community.myRole == CommunityRole.guest;

  /// Jumlah anggota yang sudah memperhitungkan aksi gabung/keluar pengguna.
  int memberCountOf(Community community) {
    if (community.myRole != CommunityRole.guest) return community.memberCount;
    final was =
        community.isJoinedByDefault || _initiallyJoined.contains(community.id);
    final now = isMember(community);
    if (now && !was) return community.memberCount + 1;
    if (!now && was) return community.memberCount - 1;
    return community.memberCount;
  }

  /// Komunitas yang diikuti dari daftar [all].
  List<Community> memberOf(Iterable<Community> all) =>
      all.where(isMember).toList();

  void join(Community community) {
    if (community.myRole != CommunityRole.guest) return;
    final changed = _left.remove(community.id) | _joined.add(community.id);
    if (changed) notifyListeners();
  }

  /// Mengembalikan false kalau tidak diizinkan keluar (pembuat / moderator).
  bool leave(Community community) {
    if (!canLeave(community)) return false;
    final wasMember = isMember(community);
    _joined.remove(community.id);
    _left.add(community.id);
    if (wasMember) notifyListeners();
    return true;
  }
}