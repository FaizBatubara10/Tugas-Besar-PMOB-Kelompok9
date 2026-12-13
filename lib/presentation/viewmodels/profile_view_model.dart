import 'package:flutter/foundation.dart';
import 'package:unand_space/core/utils/validators.dart';
import 'package:unand_space/models/account_profile.dart';
import 'package:unand_space/models/user_profile.dart';
import 'package:unand_space/services/api_service.dart';

/// State management untuk profil pengguna (MVVM).
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel() : _profile = kDemoAccountProfile;

  AccountProfile _profile;
  bool _seeded = false;

  AccountProfile get profile => _profile;

  /// Menyamakan profil dengan akun yang sedang login. Nama langsung dipakai
  /// (tanpa notifyListeners, karena dipanggil dari initState), lalu data
  /// lengkap diambil dari server (GET /users/me). Hanya berjalan sekali per
  /// sesi login; ViewModel ini dibuat ulang setiap logout.
  void seedFrom(String fullName) {
    if (_seeded) return;
    _seeded = true;
    if (fullName.trim().isNotEmpty) {
      _profile = _profile.copyWith(fullName: fullName);
    }
    _loadFromServer();
  }

  Future<void> _loadFromServer() async {
    if (ApiService.instance.token == null) return;
    try {
      final res = await ApiService.instance.get('/users/me');
      if (res is! Map) return;
      final m = Map<String, dynamic>.from(res);
      final rawAvatar = m['avatar_url']?.toString().trim();
      final hasServerAvatar = rawAvatar != null && rawAvatar.isNotEmpty;
      final rawEmail = Validators.normalizeEmail(m['email']?.toString());
      if (rawEmail.isNotEmpty) {
        final cur = UserProfile.current;
        UserProfile.current = UserProfile(
          id: cur.id,
          name: m['full_name']?.toString() ?? cur.name,
          email: rawEmail,
          faculty: cur.faculty,
          batch: cur.batch,
        );
      }
      _profile = _profile.copyWith(
        fullName: m['full_name']?.toString(),
        username: m['username']?.toString() ?? '',
        bio: m['bio']?.toString() ?? '',
        linkedinUrl: m['linkedin_url']?.toString() ?? '',
        avatarAsset: hasServerAvatar ? rawAvatar : null,
        clearAvatar: !hasServerAvatar,
        faculty: _profile.faculty == kDemoAccountProfile.faculty
            ? 'Unand'
            : _profile.faculty,
        major: '',
        year: 0,
        location: '',
        followers: 0,
        following: 0,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Profil GAGAL dimuat: $e');
    }
  }

  /// Mengubah atau menghapus (`path == null`) foto profil secara langsung
  /// dan menyinkronkannya ke server bila memungkinkan.
  Future<void> updateAvatar(String? path) async {
    final trimmed = path?.trim();
    final isRemoving = trimmed == null || trimmed.isEmpty;
    _profile = isRemoving
        ? _profile.copyWith(clearAvatar: true)
        : _profile.copyWith(avatarAsset: trimmed);
    notifyListeners();

    if (ApiService.instance.token == null) return;
    try {
      await ApiService.instance.put('/users/me', body: {
        'avatar_url': isRemoving ? null : trimmed,
      });
    } catch (e) {
      debugPrint('Sinkronisasi avatar ke server dilewati: $e');
    }
  }

  /// Kirim perubahan profil ke server (PUT /users/me). Melempar
  /// [ApiException] jika gagal (mis. username sudah dipakai), sehingga
  /// layar edit bisa menampilkan pesannya dan tetap terbuka.
  Future<AccountProfile> saveToServer(AccountProfile updated) async {
    final res = await ApiService.instance.put('/users/me', body: {
      'full_name': updated.fullName,
      'username': updated.username,
      'bio': updated.bio,
      'linkedin_url': updated.linkedinUrl,
      'avatar_url': updated.avatarAsset,
    });
    var saved = updated;
    if (res is Map) {
      final m = Map<String, dynamic>.from(res);
      saved = updated.copyWith(
        fullName: m['full_name']?.toString(),
        username: m['username']?.toString(),
        bio: m['bio']?.toString() ?? '',
        linkedinUrl: m['linkedin_url']?.toString() ?? '',
        avatarAsset: updated.avatarAsset,
        clearAvatar: updated.avatarAsset == null,
      );
    }
    // Nama di profil login ikut berubah (dipakai di Beranda, form utas, dst).
    final cur = UserProfile.current;
    UserProfile.current = UserProfile(
      id: cur.id,
      name: saved.fullName,
      email: cur.email,
      faculty: cur.faculty,
      batch: cur.batch,
    );
    saveProfile(saved);
    return saved;
  }

  /// Simpan perubahan profil dari EditProfileScreen.
  void saveProfile(AccountProfile updated) {
    _profile = updated;
    notifyListeners();
  }

  /// Toggle ikuti/batal mengikuti dari layar lain (placeholder).
  void toggleFollow() {
    _profile = _profile.copyWith(
      followers: _profile.followers + 1,
    );
    notifyListeners();
  }
}