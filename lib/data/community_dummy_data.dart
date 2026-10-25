import '../models/community.dart';

/// Data dummy komunitas untuk daftar komunitas (sementara, sampai backend ada).
///
/// `myRole` menentukan status awal pengguna:
/// - [CommunityRole.creator]   : otomatis anggota, tidak bisa keluar
/// - [CommunityRole.moderator] : otomatis anggota
/// - [CommunityRole.guest]     : belum bergabung (kecuali ada di
///   [kDummyInitiallyJoinedIds])
final List<Community> kDummyCommunities = [
  Community(
    id: 'cm-001',
    name: 'HIMA Sistem Informasi',
    description:
        'Wadah mahasiswa Sistem Informasi Unand untuk berbagi info akademik, '
        'kegiatan jurusan, dan kolaborasi antar angkatan.',
    category: CommunityCategory.hima,
    creatorName: 'Pengurus HIMA SI',
    memberCount: 412,
    createdAt: DateTime(2023, 8, 14),
  ),
  Community(
    id: 'cm-002',
    name: 'BEM Fakultas Teknologi Informasi',
    description:
        'Informasi kegiatan, aspirasi mahasiswa, dan pengumuman resmi BEM FTI.',
    category: CommunityCategory.bem,
    creatorName: 'BEM FTI',
    memberCount: 689,
    createdAt: DateTime(2023, 7, 2),
  ),
  Community(
    id: 'cm-003',
    name: 'UKM Pecinta Alam Unand',
    description:
        'Pendakian, bakti sosial lingkungan, dan pelatihan dasar kegiatan alam '
        'terbuka untuk seluruh mahasiswa.',
    category: CommunityCategory.ukm,
    creatorName: 'Mapala Unand',
    memberCount: 231,
    createdAt: DateTime(2022, 11, 20),
  ),
  Community(
    id: 'cm-004',
    name: 'UKM Paduan Suara Mahasiswa',
    description:
        'Latihan rutin, tampil di acara kampus, dan terbuka untuk semua '
        'tingkat kemampuan bernyanyi.',
    category: CommunityCategory.ukm,
    creatorName: 'PSM Unand',
    memberCount: 158,
    createdAt: DateTime(2022, 9, 5),
  ),
  Community(
    id: 'cm-005',
    name: 'Kelompok Belajar Algoritma & Struktur Data',
    description:
        'Diskusi soal latihan, persiapan kompetisi pemrograman, dan berbagi '
        'materi kuliah.',
    category: CommunityCategory.studyGroup,
    creatorName: 'Delvara Renjana',
    memberCount: 87,
    createdAt: DateTime(2024, 2, 10),
    myRole: CommunityRole.creator,
  ),
  Community(
    id: 'cm-006',
    name: 'Riset Kecerdasan Buatan Unand',
    description:
        'Kelompok riset dan baca paper seputar machine learning, NLP, dan '
        'computer vision.',
    category: CommunityCategory.studyGroup,
    creatorName: 'Dea Anggraini',
    memberCount: 64,
    createdAt: DateTime(2024, 3, 18),
    myRole: CommunityRole.moderator,
  ),
  Community(
    id: 'cm-007',
    name: 'Komunitas Fotografi Kampus',
    description:
        'Hunting foto bareng, kelas editing, dan pameran karya mahasiswa.',
    category: CommunityCategory.hobby,
    creatorName: 'Syifa Rahmadani',
    memberCount: 203,
    createdAt: DateTime(2023, 5, 27),
  ),
  Community(
    id: 'cm-008',
    name: 'Komunitas Futsal & Olahraga',
    description:
        'Jadwal main bareng, turnamen antar jurusan, dan info lapangan di '
        'sekitar kampus.',
    category: CommunityCategory.hobby,
    creatorName: 'Rizky Pratama',
    memberCount: 340,
    createdAt: DateTime(2023, 1, 9),
  ),
  Community(
    id: 'cm-009',
    name: 'Karier & Magang Mahasiswa',
    description:
        'Info lowongan magang, tips CV dan wawancara, serta cerita alumni.',
    category: CommunityCategory.studyGroup,
    creatorName: 'Alumni Unand',
    memberCount: 521,
    createdAt: DateTime(2023, 10, 1),
  ),
];

/// Komunitas yang sudah diikuti pengguna demo sejak awal (selain yang
/// perannya creator / moderator).
const Set<String> kDummyInitiallyJoinedIds = {'cm-002', 'cm-007'};