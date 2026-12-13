/// Profil publik pengguna lain (tanpa email atau data akun pribadi).
class PublicProfile {
  const PublicProfile({
    required this.id,
    required this.fullName,
    required this.username,
    this.bio = '',
    this.avatarUrl,
    this.linkedinUrl,
    this.karma = 0,
    this.createdAt,
    this.isMe = false,
    this.followersCount = 0,
    this.followingCount = 0,
    this.isFollowing = false,
  });

  final String id;
  final String fullName;
  final String username;
  final String bio;
  final String? avatarUrl;
  final String? linkedinUrl;
  final int karma;
  final DateTime? createdAt;
  final bool isMe;
  final int followersCount;
  final int followingCount;
  final bool isFollowing;

  PublicProfile copyWith({
    int? followersCount,
    bool? isFollowing,
  }) {
    return PublicProfile(
      id: id,
      fullName: fullName,
      username: username,
      bio: bio,
      avatarUrl: avatarUrl,
      linkedinUrl: linkedinUrl,
      karma: karma,
      createdAt: createdAt,
      isMe: isMe,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }

  factory PublicProfile.fromMap(Map<String, dynamic> m) {
    String? text(Object? v) {
      final t = v?.toString().trim() ?? '';
      return t.isEmpty ? null : t;
    }

    return PublicProfile(
      id: m['id'].toString(),
      fullName: text(m['full_name']) ?? 'Mahasiswa',
      username: text(m['username']) ?? '',
      bio: text(m['bio']) ?? '',
      avatarUrl: text(m['avatar_url']),
      linkedinUrl: text(m['linkedin_url']),
      karma: int.tryParse(m['karma']?.toString() ?? '0') ?? 0,
      createdAt: m['created_at'] != null
          ? DateTime.tryParse(m['created_at'].toString())
          : null,
      isMe: m['is_me'] == true || m['is_me'] == 1,
      followersCount: int.tryParse(m['followers_count']?.toString() ?? '0') ?? 0,
      followingCount: int.tryParse(m['following_count']?.toString() ?? '0') ?? 0,
      isFollowing: m['is_following'] == true || m['is_following'] == 1,
    );
  }

  /// Contoh: "Bergabung Desember 2026".
  String? get joinedLabel {
    final d = createdAt?.toLocal();
    if (d == null) return null;
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return 'Bergabung ${months[d.month - 1]} ${d.year}';
  }
}