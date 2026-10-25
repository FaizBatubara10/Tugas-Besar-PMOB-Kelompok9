import 'package:flutter/foundation.dart';
import '../models/account_profile.dart';

/// State management untuk profil pengguna (MVVM).
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel() : _profile = kDemoAccountProfile;

  AccountProfile _profile;
  bool _seeded = false;

  AccountProfile get profile => _profile;

  /// Menyamakan nama profil dengan akun yang sedang login. Hanya berjalan
  /// sekali dan sengaja tidak memanggil [notifyListeners], karena dipanggil
  /// dari initState sebelum frame pertama digambar.
  void seedFrom(String fullName) {
    if (_seeded) return;
    _seeded = true;
    if (fullName.trim().isEmpty) return;
    _profile = _profile.copyWith(fullName: fullName);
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