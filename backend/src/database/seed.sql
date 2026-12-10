-- =====================================================================
-- UnandSpace Seed Data (Data Awal / Dummy Kampus Unand)
-- =====================================================================

USE unandspace;

-- Hapus data lama dengan urutan aman
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE notifications;
TRUNCATE TABLE user_follows;
TRUNCATE TABLE reports;
TRUNCATE TABLE votes;
TRUNCATE TABLE comments;
TRUNCATE TABLE thread_photos;
TRUNCATE TABLE threads;
TRUNCATE TABLE community_members;
TRUNCATE TABLE communities;
TRUNCATE TABLE otp_codes;
TRUNCATE TABLE users;
SET FOREIGN_KEY_CHECKS = 1;

-- ─── 1. USERS (Mahasiswa Universitas Andalas) ────────────────────────
-- Password untuk semua akun demo: "password123"
-- bcrypt hash: $2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy
INSERT INTO users (id, email, password, full_name, username, bio, avatar_url, karma, is_verified) VALUES
('u-faiz-001', 'faiz@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Ahmad Faiz Batubara', 'faizbatubara', 'Mahasiswa Sistem Informasi Unand angkatan 2024. Tech enthusiast & Mobile App Dev.', NULL, 120, 1),
('u-dea-002', 'dea@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Dea Arlia', 'deaarlia', 'Sistem Informasi Unand 2024. UI/UX Designer & Product Enthusiast.', NULL, 85, 1),
('u-syifa-003', 'syifa@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Syifa Khalishah Nugroho', 'syifakhalishah', 'Mahasiswa FTI Unand angkatan 2024. Database & QA Engineer.', NULL, 90, 1),
('u-delvara-004', 'delvara@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Delvara Renjana', 'delvararenjana', 'Sistem Informasi 2024. Pengurus HIMA SI dan penggiat komunitas.', NULL, 110, 1),
('u-rafly-005', 'rafly@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Rafly Pratama', 'raflypratama', 'Teknik Komputer Unand 2023. Suka IoT dan Embedded Systems.', NULL, 45, 1),
('u-annisa-006', 'annisa@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Annisa Putri', 'annisaputri', 'Sistem Informasi 2023. Divisi Acara IS FAIR.', NULL, 65, 1),
('u-rafi-007', 'rafi@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Rafi Kurniawan', 'rafikurniawan', 'Teknik Komputer Unand 2022. Riset Machine Learning & Computer Vision.', NULL, 78, 1),
('u-aisyah-008', 'aisyah@student.unand.ac.id', '$2a$10$SHBhpCBrPTrK0zqiCRnoXemZfAwWzIvntQVgKGBku9/nG9QM4EoQy', 'Aisyah Putri', 'aisyahputri', 'Fakultas Kedokteran Unand 2021. Penggiat advokasi mahasiswa.', NULL, 95, 1);

-- ─── 2. COMMUNITIES ──────────────────────────────────────────────────
INSERT INTO communities (id, name, description, category, is_public, creator_id, member_count, rules) VALUES
('cm-001', 'HIMA Sistem Informasi', 'Wadah mahasiswa Sistem Informasi Unand untuk berbagi info akademik, kegiatan jurusan, dan kolaborasi antar angkatan.', 'hima', 1, 'u-faiz-001', 412, '1. Hormati seluruh anggota forum.\n2. Dilarang membagikan konten berbau SARA atau pornografi.\n3. Gunakan bahasa yang sopan dan santun.\n4. Gunakan fitur anonim secara bijak.'),
('cm-002', 'BEM Fakultas Teknologi Informasi', 'Informasi kegiatan kemahasiswaan, advokasi perkuliahan, dan pengumuman resmi BEM FTI Universitas Andalas.', 'bem', 1, 'u-dea-002', 689, '1. Informasi harus terverifikasi dan bukan hoaks.\n2. Dilarang spam promosi komersil.'),
('cm-003', 'UKM Neo Telemetri', 'Unit Kegiatan Mahasiswa di bidang riset teknologi informasi, robotika, dan rekayasa perangkat lunak Universitas Andalas.', 'ukm', 1, 'u-rafly-005', 231, '1. Diskusi berfokus pada teknologi, robotika, dan coding.\n2. Berbagi source code dengan etika open-source.'),
('cm-004', 'UKM Paduan Suara Mahasiswa', 'Latihan rutin, info audisi dan tampil di acara kampus, terbuka untuk semua tingkat kemampuan bernyanyi.', 'ukm', 1, 'u-annisa-006', 158, '1. Menjaga kekompakan dan saling mendukung.\n2. Info jadwal latihan resmi hanya dari pengurus.'),
('cm-005', 'Kelompok Belajar Algoritma & Struktur Data', 'Diskusi soal latihan coding, persiapan kompetisi pemrograman (Gemastik/ICPC), dan materi kuliah.', 'study_group', 1, 'u-delvara-004', 87, '1. Berbagi solusi dengan penjelasan konsep.\n2. Dilarang meminta atau membagikan joki tugas.'),
('cm-006', 'Riset Kecerdasan Buatan Unand', 'Kelompok riset dan baca paper seputar Machine Learning, Deep Learning, NLP, dan Computer Vision.', 'study_group', 1, 'u-syifa-003', 64, '1. Berbagi referensi paper dan tutorial yang relevan.\n2. Diskusi solutif seputar kendala riset/tugas akhir.'),
('cm-007', 'Komunitas Fotografi Kampus', 'Hunting foto bareng di sekitar kampus Limau Manis, kelas editing, dan pameran karya visual mahasiswa.', 'hobby', 1, 'u-annisa-006', 203, '1. Hargai hak cipta karya foto orang lain.\n2. Kritik yang diberikan harus bersifat membangun.'),
('cm-008', 'Komunitas Futsal & Olahraga', 'Jadwal main bareng futsal, turnamen antar jurusan, dan info sewa lapangan di sekitar kampus Unand.', 'hobby', 1, 'u-rafi-007', 340, '1. Junjung tinggi sportivitas.\n2. Konfirmasi kehadiran main bareng maksimal H-1.'),
('cm-009', 'Karier & Magang Mahasiswa', 'Info lowongan magang MSIB, BUMN, tips menyusun CV ATS-friendly, persiapan wawancara kerja, dan cerita alumni.', 'study_group', 1, 'u-aisyah-008', 521, '1. Pastikan info lowongan berasal dari sumber terpercaya.\n2. Dilarang membagikan loker berbayar atau penipuan.');

-- ─── 3. COMMUNITY MEMBERS & MODERATORS ──────────────────────────────
INSERT INTO community_members (id, community_id, user_id, role) VALUES
-- HIMA SI
('cm-m01', 'cm-001', 'u-faiz-001', 'creator'),
('cm-m02', 'cm-001', 'u-dea-002', 'moderator'),
('cm-m03', 'cm-001', 'u-syifa-003', 'member'),
('cm-m04', 'cm-001', 'u-delvara-004', 'member'),
('cm-m05', 'cm-001', 'u-annisa-006', 'member'),

-- BEM FTI
('cm-m06', 'cm-002', 'u-dea-002', 'creator'),
('cm-m07', 'cm-002', 'u-faiz-001', 'moderator'),
('cm-m08', 'cm-002', 'u-syifa-003', 'member'),
('cm-m09', 'cm-002', 'u-delvara-004', 'member'),

-- UKM Neo Telemetri
('cm-m10', 'cm-003', 'u-rafly-005', 'creator'),
('cm-m11', 'cm-003', 'u-faiz-001', 'member'),
('cm-m12', 'cm-003', 'u-rafi-007', 'member'),

-- Kelompok Belajar Algoritma
('cm-m13', 'cm-005', 'u-delvara-004', 'creator'),
('cm-m14', 'cm-005', 'u-syifa-003', 'moderator'),
('cm-m15', 'cm-005', 'u-faiz-001', 'member'),

-- Riset AI
('cm-m16', 'cm-006', 'u-syifa-003', 'creator'),
('cm-m17', 'cm-006', 'u-rafi-007', 'moderator'),
('cm-m18', 'cm-006', 'u-faiz-001', 'member'),

-- Fotografi
('cm-m19', 'cm-007', 'u-annisa-006', 'creator'),
('cm-m20', 'cm-007', 'u-dea-002', 'member');

-- ─── 4. THREADS (Utas Diskusi Kampus) ───────────────────────────────
INSERT INTO threads (id, title, content, community_id, author_id, is_anonymous, is_pinned, upvotes, downvotes, comment_count, created_at) VALUES
('t-001', 'Info Open Recruitment Kepanitiaan IS FAIR (Information System Fair) 2026', 'Halo rekan-rekan Sistem Informasi! Pendaftaran kepanitiaan IS FAIR 2026 resmi dibuka mulai hari ini hingga akhir pekan. Terdapat 12 divisi mulai dari Acara, Humas, Desain & IT, hingga Perlengkapan. Mahasiswa angkatan 2024 dan 2025 dipersilakan mendaftar melalui tautan di bio Instagram HIMA SI!', 'cm-001', 'u-annisa-006', 0, 1, 35, 1, 3, NOW() - INTERVAL 1 DAY),

('t-002', 'Tips dan Pandangan Peminatan Enterprise System di Semester 5?', 'Boleh minta masukan dari kating mengenai peminatan Enterprise System di semester 5? Lebih prospektif fokus ke ERP/SAP atau ke arah IT Governance & Risk Management untuk persiapan magang di BUMN/industri swasta?', 'cm-001', 'u-delvara-004', 1, 0, 24, 0, 2, NOW() - INTERVAL 8 HOUR),

('t-003', 'Prosedur Pengajuan Cuti Akademik Semester Ganjil via Portal SIA Unand', 'Bagi rekan-rekan mahasiswa yang perlu menunda semester karena magang mandiri atau alasan kesehatan, alur permohonan surat cuti akademik sekarang sudah terpusat lewat laman SIA. Pastikan berkas persetujuan dosen PA sudah lengkap sebelum batas akhir registrasi ulang.', 'cm-002', 'u-aisyah-008', 0, 0, 120, 2, 2, NOW() - INTERVAL 5 HOUR),

('t-004', 'Adakah Rekomendasi Dosen Pembimbing untuk Skripsi Machine Learning di FTI?', 'Halo teman-teman semua! Saya berencana mengambil topik skripsi Computer Vision / Machine Learning untuk deteksi penyakit daun tanaman pertanian di Sumbar. Kira-kira laboratorium mana yang paling cocok dan siapa dosen pembimbing yang fokus di bidang ini?', 'cm-006', 'u-rafi-007', 0, 0, 42, 1, 2, NOW() - INTERVAL 3 HOUR),

('t-005', 'Kondisi Parkiran Gedung Kuliah Bersama (GKB) Jam 08.00 Pagi Ini Penuh', 'Teman-teman yang ada jadwal kuliah jam 08.40 di GKB sebaiknya parkir motor di depan gedung PKM atau dekat auditorium. Lahan parkir motor GKB sudah sangat padat sampai ke pinggir jalan akses atas.', 'cm-002', 'u-faiz-001', 1, 0, 89, 3, 1, NOW() - INTERVAL 1 HOUR);

-- ─── 5. COMMENTS (Komentar & Balasan Bertingkat) ────────────────────
INSERT INTO comments (id, thread_id, author_id, parent_id, content, is_anonymous, is_accepted, upvotes, downvotes, depth, created_at) VALUES
-- Komentar pada t-001 (IS FAIR)
('c-t1-01', 't-001', 'u-faiz-001', NULL, 'Apakah mahasiswa yang sedang mengambil semester padat diperbolehkan ikut divisi Humas?', 0, 0, 5, 0, 0, NOW() - INTERVAL 20 HOUR),
('c-t1-02', 't-001', 'u-annisa-006', 'c-t1-01', 'Boleh banget Faiz! Yang terpenting komitmen waktu saat rapat divisi dan hari H acara.', 0, 0, 8, 0, 1, NOW() - INTERVAL 18 HOUR),
('c-t1-03', 't-001', 'u-dea-002', NULL, 'Semangat teman-teman panitia! Yuk ramaikan event tahunan jurusan kita.', 0, 0, 4, 0, 0, NOW() - INTERVAL 12 HOUR),

-- Komentar pada t-002 (Peminatan Enterprise System)
('c-t2-01', 't-002', 'u-syifa-003', NULL, 'Keduanya sangat bagus! Kalau suka analisis proses bisnis dan sistem ERP skala besar, SAP sangat dicari perusahaan FMCG dan BUMN. Tapi kalau tertarik regulasi, audit ISO, dan IT Risk Management, prospek di konsultan IT juga sangat besar.', 0, 1, 15, 0, 0, NOW() - INTERVAL 6 HOUR),
('c-t2-02', 't-002', 'u-rafly-005', 'c-t2-01', 'Setuju, sertifikasi fundamental SAP di lab jurusan sangat membantu waktu screening CV magang.', 0, 0, 7, 0, 1, NOW() - INTERVAL 5 HOUR),

-- Komentar pada t-003 (Cuti Akademik)
('c-t3-01', 't-003', 'u-faiz-001', NULL, 'Terima kasih informasinya min, sangat jelas dan membantu!', 0, 0, 3, 0, 0, NOW() - INTERVAL 4 HOUR),
('c-t3-02', 't-003', 'u-dea-002', 'c-t3-01', 'Sama-sama! Jangan lupa simpan bukti slip bebas pustaka dan lab juga ya.', 0, 0, 2, 0, 1, NOW() - INTERVAL 3 HOUR),

-- Komentar pada t-004 (Dosen Pembimbing ML)
('c-t4-01', 't-004', 'u-syifa-003', NULL, 'Coba koordinasi dengan dosen di Laboratorium Rekayasa Perangkat Lunak dan Data Science FTI. Beliau aktif membimbing riset AI berbasis citra digital.', 0, 1, 12, 0, 0, NOW() - INTERVAL 2 HOUR),
('c-t4-02', 't-004', 'u-rafi-007', 'c-t4-01', 'Baik kak, terima kasih banyak sarannya! Nanti saya siapkan draf proposalnya dulu.', 0, 0, 4, 0, 1, NOW() - INTERVAL 1 HOUR),

-- Komentar pada t-005 (Parkir GKB)
('c-t5-01', 't-005', 'u-dea-002', NULL, 'Makasih infonya! Tadi hampir telat masuk kelas karena muter nyari parkir.', 0, 0, 6, 0, 0, NOW() - INTERVAL 30 MINUTE);

-- ─── 6. VOTES ───────────────────────────────────────────────────────
INSERT INTO votes (id, user_id, target_type, target_id, value) VALUES
('v-01', 'u-faiz-001', 'thread', 't-001', 1),
('v-02', 'u-dea-002', 'thread', 't-001', 1),
('v-03', 'u-syifa-003', 'thread', 't-001', 1),
('v-04', 'u-dea-002', 'comment', 'c-t2-01', 1),
('v-05', 'u-rafly-005', 'comment', 'c-t2-01', 1),
('v-06', 'u-delvara-004', 'thread', 't-004', 1),
('v-07', 'u-faiz-001', 'comment', 'c-t4-01', 1);

-- ─── 7. USER FOLLOWS ────────────────────────────────────────────────
INSERT INTO user_follows (id, follower_id, following_id) VALUES
('f-01', 'u-faiz-001', 'u-dea-002'),
('f-02', 'u-faiz-001', 'u-annisa-006'),
('f-03', 'u-dea-002', 'u-faiz-001'),
('f-04', 'u-syifa-003', 'u-faiz-001'),
('f-05', 'u-delvara-004', 'u-annisa-006');

-- ─── 8. SAMPLE REPORTS ──────────────────────────────────────────────
INSERT INTO reports (id, reporter_id, community_id, target_type, target_id, reason, description, status) VALUES
('rep-001', 'u-faiz-001', 'cm-001', 'thread', 't-001', 'spam', 'Uji coba fitur pelaporan konten di komunitas.', 'menunggu'),
('rep-002', 'u-dea-002', 'cm-002', 'comment', 'c-t3-01', 'lainnya', 'Komentar tidak melanggar namun diuji coba untuk antrean moderasi.', 'menunggu');

-- ─── 9. SAMPLE NOTIFICATIONS ────────────────────────────────────────
INSERT INTO notifications (id, user_id, type, title, message, actor_id, target_type, target_id, is_read, created_at) VALUES
('notif-01', 'u-annisa-006', 'comment', 'Komentar Baru', 'Ahmad Faiz Batubara mengomentari utas Anda: "Info Open Recruitment Kepanitiaan IS FAIR 2026"', 'u-faiz-001', 'thread', 't-001', 0, NOW() - INTERVAL 20 HOUR),
('notif-02', 'u-faiz-001', 'reply', 'Balasan Baru', 'Annisa Putri membalas komentar Anda di "Info Open Recruitment Kepanitiaan IS FAIR 2026"', 'u-annisa-006', 'thread', 't-001', 1, NOW() - INTERVAL 18 HOUR),
('notif-03', 'u-syifa-003', 'accepted_answer', 'Jawaban Terbaik!', 'Komentar Anda ditandai sebagai jawaban terbaik di utas "Tips dan Pandangan Peminatan Enterprise System di Semester 5?"', 'u-delvara-004', 'thread', 't-002', 0, NOW() - INTERVAL 6 HOUR),
('notif-04', 'u-rafi-007', 'accepted_answer', 'Jawaban Terbaik!', 'Komentar Anda ditandai sebagai jawaban terbaik di utas "Adakah Rekomendasi Dosen Pembimbing untuk Skripsi Machine Learning di FTI?"', 'u-rafi-007', 'thread', 't-004', 1, NOW() - INTERVAL 2 HOUR);
