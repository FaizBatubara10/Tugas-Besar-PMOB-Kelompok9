# UnandSpace Backend (Node.js + Express + MySQL)

Backend REST API untuk aplikasi mobile **UnandSpace** (Universitas Andalas) sesuai dengan Product Requirements Document (PRD).

---

## 📁 Struktur Direktori
```
backend/
├── .env                  # Konfigurasi environment (port, database, JWT, SMTP)
├── package.json          # Dependensi Express, MySQL2, JWT, Multer, bcryptjs
├── uploads/              # Folder penyimpanan foto upload (avatar, foto utas)
└── src/
    ├── index.js          # Entry point server Express
    ├── database/
    │   ├── db.js         # Pool koneksi MySQL2
    │   ├── schema.sql    # DDL pembuatan database & semua tabel
    │   ├── seed.sql      # Data awal (dummy) mahasiswa Unand, komunitas, utas
    │   ├── migrate.js    # Script eksekusi schema.sql otomatis
    │   └── seed.js       # Script eksekusi seed.sql otomatis
    ├── middleware/
    │   ├── auth.js       # Middleware verifikasi token JWT
    │   └── upload.js     # Middleware upload foto Multer (maksimal 3MB)
    └── routes/
        ├── auth.js       # Register (@student.unand.ac.id), Login, OTP
        ├── users.js      # Profil user, ubah data diri, ganti password
        ├── communities.js# CRUD komunitas, aturan, moderator
        ├── threads.js    # CRUD utas diskusi, vote, sematkan/pin, anonim
        ├── comments.js   # Komentar bertingkat (max depth 2), vote, accepted answer
        ├── reports.js    # Pelaporan konten, antrean moderasi, pemotongan karma
        ├── notifications.js # Polling notifikasi dan tandai telah dibaca
        └── follows.js    # Follow/unfollow pengguna dan gabung/keluar komunitas
```

---

## 🗄️ Database MySQL

### Cara 1: Menggunakan phpMyAdmin / MySQL Workbench
1. Buka **phpMyAdmin** atau **MySQL Workbench** (pastikan XAMPP/MySQL aktif).
2. Buat database baru bernama `unandspace` (atau langsung import file berikut).
3. Import file `src/database/schema.sql` untuk membuat tabel relasional.
4. Import file `src/database/seed.sql` untuk mengisi data awal mahasiswa, komunitas, dan utas.

### Cara 2: Menggunakan Script Node.js
```bash
cd backend
npm install
npm run db:migrate   # Membuat database & tabel
npm run db:seed      # Mengisi data awal dummy
```

---

## 🚀 Menjalankan Server

```bash
cd backend
npm install
npm start            # atau npm run dev (dengan nodemon)
```
Server akan aktif di `http://localhost:3000`.

### Firebase Cloud Messaging

Backend memakai Firebase Admin SDK untuk mengirim push notification ke
perangkat yang sudah terdaftar. Buat service account dari Firebase Console,
lalu simpan JSON-nya di luar Git dan set environment variable:

```env
GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/firebase-service-account.json
```

Untuk deployment non-Firebase, set variabel environment yang sama pada
server deployment. Jangan commit service account JSON ke repository.

---

## 🔑 Akun Demo (dari seed.sql)
Semua akun demo memiliki password: `password123`

| Email | Nama | Peran |
|---|---|---|
| `faiz@student.unand.ac.id` | Ahmad Faiz Batubara | Pembuat HIMA SI, Anggota |
| `dea@student.unand.ac.id` | Dea Arlia | Pembuat BEM FTI, Moderator HIMA SI |
| `syifa@student.unand.ac.id` | Syifa Khalishah Nugroho | Pembuat AI Study Group |
| `rafly@student.unand.ac.id` | Rafly Pratama | Pembuat UKM Neo Telemetri |
| `annisa@student.unand.ac.id` | Annisa Putri | Pembuat Komunitas Fotografi |

---

## 🌐 Endpoint API Lengkap (`/api/v1`)

### 1. Autentikasi (`/api/v1/auth`)
- `POST /register`: Daftar akun baru (khusus email `@student.unand.ac.id`), mengirim OTP.
- `POST /verify-otp`: Verifikasi kode 6 digit OTP registrasi.
- `POST /login`: Masuk dengan email & password. Mengembalikan JWT token.
- `POST /forgot-password`: Minta OTP reset password.
- `POST /reset-password`: Reset password menggunakan OTP.

### 2. Pengguna (`/api/v1/users`)
- `GET /me`: Data profil pengguna yang sedang login.
- `PUT /me`: Ubah nama lengkap, bio, tautan LinkedIn.
- `PUT /me/avatar`: Unggah foto avatar baru (multipart form-data).
- `PUT /me/password`: Ganti password akun.
- `GET /:id`: Profil publik pengguna (tanpa data sensitif).

### 3. Komunitas (`/api/v1/communities`)
- `GET /`: Daftar semua komunitas (pagination, cari `?q=`, filter `?category=`).
- `GET /:id`: Detail komunitas (termasuk aturan dan peran pengguna).
- `POST /`: Buat komunitas baru (pembuat otomatis menjadi creator).
- `PUT /:id`: Ubah data komunitas (hanya creator).
- `DELETE /:id`: Hapus komunitas secara soft-delete (hanya creator).
- `PUT /:id/rules`: Ubah aturan komunitas (hanya creator).
- `GET /:id/moderators`: Daftar moderator komunitas.
- `POST /:id/moderators`: Angkat anggota menjadi moderator (hanya creator).
- `DELETE /:id/moderators/:userId`: Cabut peran moderator (hanya creator).

### 4. Utas Diskusi (`/api/v1/threads`)
- `GET /`: Daftar utas dengan pagination, tab `?feed=for_you`, filter `?community_id=`, urutan `?sort=newest|popular|unanswered`.
- `GET /:id`: Detail utas beserta foto lampiran.
- `POST /`: Buat utas baru (opsi anonim, lampiran s.d. 3 foto).
- `PUT /:id`: Edit judul/isi utas (hanya pembuat, otomatis ditandai `diedit`).
- `DELETE /:id`: Hapus utas soft-delete (pembuat atau moderator komunitas).
- `POST /:id/pin`: Sematkan utas di komunitas (moderator/creator).
- `DELETE /:id/pin`: Lepas sematan utas.
- `POST /:id/vote`: Beri nilai vote (`value: 1` upvote atau `-1` downvote).

### 5. Komentar (`/api/v1/comments`)
- `GET /thread/:threadId`: Daftar komentar berstruktur hierarki pohon (nested replies, batas 2 tingkat).
- `POST /`: Tulis komentar baru atau balas komentar lain (`parent_id`).
- `PUT /:id`: Edit komentar (hanya pembuat).
- `DELETE /:id`: Hapus komentar soft-delete.
- `POST /:id/vote`: Beri nilai vote pada komentar.
- `POST /:id/accept`: Tandai komentar sebagai jawaban terbaik / *accepted answer* (hanya pembuat utas).

### 6. Pelaporan Konten (`/api/v1/reports`)
- `POST /`: Laporkan utas atau komentar (alasan: spam, hoaks, sara, pelecehan, mendesak, lainnya).
- `GET /mine`: Daftar laporan yang diajukan oleh pengguna login ("Laporan Saya").
- `GET /community/:communityId`: Antrean laporan yang masuk ke komunitas (khusus moderator).
- `PUT /:id/reject`: Tolak laporan (konten tetap tampil).
- `PUT /:id/process`: Proses laporan: konten otomatis dihapus dan **karma penulis yang melanggar dikurangi 5**.

### 7. Notifikasi (`/api/v1/notifications`)
- `GET /`: Daftar notifikasi pengguna (pagination, `?unread_only=true`).
- `GET /unread-count`: Jumlah notifikasi yang belum dibaca.
- `PUT /:id/read`: Tandai 1 notifikasi telah dibaca.
- `PUT /read-all`: Tandai semua notifikasi telah dibaca.

### 8. Follow & Keanggotaan (`/api/v1/follows`)
- `POST /users/:id`: Ikuti pengguna lain.
- `DELETE /users/:id`: Batal ikuti pengguna.
- `POST /communities/:id`: Bergabung ke komunitas.
- `DELETE /communities/:id`: Keluar dari komunitas (creator/moderator tidak bisa keluar).
