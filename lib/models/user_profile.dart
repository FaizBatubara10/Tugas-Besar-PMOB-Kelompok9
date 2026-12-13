import 'package:unand_space/core/utils/validators.dart';

/// Data pengguna yang sedang login (dikirim ke form buat utas).
class UserProfile {
  final String? id; // id user di database (null untuk pengguna demo)
  final String name;
  final String email; // email kampus (sudah dinormalkan: trim + huruf kecil)
  final String faculty; // contoh: FTI
  final String batch; // contoh: 24 (angkatan)

  const UserProfile({
    this.id,
    required this.name,
    this.email = '',
    required this.faculty,
    required this.batch,
  });

  /// Pengguna yang sedang login. Diisi oleh halaman login setelah
  /// backend mengembalikan data user; sebelum login berisi [demo].
  static UserProfile current = demo;

  /// Membentuk profil dari objek `user` pada respons POST /auth/login.
  /// Backend belum menyimpan fakultas/angkatan, jadi diberi nilai bawaan.
  factory UserProfile.fromApi(Map<String, dynamic> m) => UserProfile(
        id: m['id']?.toString(),
        name: (m['full_name'] ?? m['username'] ?? 'Mahasiswa').toString(),
        email: Validators.normalizeEmail(m['email']?.toString()),
        faculty: (m['faculty'] ?? 'Unand').toString(),
        batch: (m['batch'] ?? '').toString(),
      );

  /// Pengguna demo (sementara, sampai login terhubung).
  static const UserProfile demo = UserProfile(
    name: 'Delvara Renjana',
    faculty: 'FTI',
    batch: '24',
  );

  String get badge => batch.isEmpty ? faculty : "$faculty '$batch";

  /// Contoh: "FTI | 24"
  String get campusLabel => batch.isEmpty ? faculty : '$faculty | $batch';

  String get initials => initialsOf(name);

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}
