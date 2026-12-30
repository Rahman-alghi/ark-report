# Ark Report — Rencana Aplikasi Pelaporan Kerusakan Kampus

Aplikasi mobile (Flutter) untuk melaporkan kerusakan fasilitas kampus: foto, deskripsi, lokasi, lalu dilacak statusnya oleh admin kampus.

---

## 1. Stack

- **Frontend:** Flutter (Dart)
- **Backend:** Firebase (Spark / gratis) + Cloudinary (free tier)
  - Firebase Auth — registrasi + verifikasi email
  - Cloud Firestore (database bernama `default`) — database
  - Cloudinary — foto laporan (upload unsigned preset `ark-report`)
  - Firebase Cloud Messaging — notifikasi (nice-to-have)
- **Tanpa** Cloud Functions / Blaze (tetap gratis).

### Package Flutter (dipakai)
- `firebase_core`, `firebase_auth`, `cloud_firestore`
- `image_picker` (kamera/galeri) + kompres via `imageQuality`
- `provider` (state management)
- `http` (upload Cloudinary)
- `cached_network_image`, `intl`

---

## 2. Role & Hak Akses

| Role | Hak |
|------|-----|
| **Mahasiswa / Dosen / Staff** | Daftar, lapor kerusakan, lihat laporan sendiri, komentar di laporan sendiri |
| **Admin Kampus** | Lihat & kelola semua laporan di kampusnya, ubah status, kelola daftar gedung kampusnya, komentar |
| **Super Admin** | Kelola data kampus + domain email, kelola admin kampus, kelola semua gedung |

---

## 3. Model Data (Firestore)

```
campuses/{campusId}
  nama, kota, domains: ["ui.ac.id", "student.ui.ac.id"]

buildings/{buildingId}
  campusId, nama

users/{uid}
  nim, nama, email, role: "user"|"admin"|"superAdmin"
  campusId, status: "active"|"expired"|"inactive"
  createdAt, expireAt (createdAt + 6 bulan), emailVerified

reports/{reportId}
  reporterId, campusId, buildingId
  roomLocation   // free text: "Ruang 004, lantai 2, deket lift"
  category, urgency: "biasa"|"mendesak"
  description, photoUrl
  status: "baru"|"diproses"|"selesai"|"ditolak"
  createdAt, updatedAt, adminNote

reports/{reportId}/comments/{commentId}
  authorId, authorName, authorRole, message, createdAt
```

---

## 4. Aturan Bisnis

1. **Registrasi:** pilih kampus → email harus cocok salah satu `campus.domains` → kirim link verifikasi → akun aktif setelah email terverifikasi.
2. **Kampus terkunci di server.** Ganti kampus = hapus akun. Laporan lama tetap, pelapor ditandai `inactive`.
3. **Jangka aktif (expire):** 6 bulan sejak `createdAt`. Lewat dari itu → akun `expired` (read-only / wajib verifikasi ulang). Admin & super admin tidak expire.
4. **Laporan:** gedung wajib dipilih dari kampus pelapor. Lintas kampus ditolak. Gedung/ruangan boleh beda dari homebase asal satu kampus.
5. **Status laporan:** `baru → diproses → selesai / ditolak`. Hanya admin kampus terkait yang boleh mengubah.
6. **Komentar:** terbuka untuk pelapor & admin di laporan terkait.
7. **Online only** (tanpa mode offline).

---

## 5. Alur Utama

**Registrasi & Login**
`Splash → (belum login) Login → Register (data diri + pilih kampus + email) → Verify Email → Home`
`Login → cek emailVerified & expireAt → jika expired/read-only tampilkan peringatan`

**Lapor Kerusakan**
`Home (tombol Lapor) → Form Laporan (foto, kategori, urgensi, gedung dropdown, ruangan free text, deskripsi) → Submit → Detail Laporan`

**Tracking**
`Home → Daftar Laporan Saya → Detail (status, foto, komentar/timeline)`

**Admin**
`Admin Dashboard → Daftar Laporan (filter status/gedung/urgensi) → Detail → Ubah Status + Catatan + Komentar`
`Admin → Kelola Gedung (CRUD gedung kampusnya)`

**Super Admin**
`Kelola Kampus (CRUD + domain email) → Kelola Admin (promote user) → Kelola Gedung`

---

## 6. Daftar Screen

### Auth
- Splash
- Login
- Register (multi-step)
- Verify Email (pending)
- Lupa Password

### User
- Home / Dashboard (ringkasan + tombol Lapor)
- Buat Laporan
- Daftar Laporan Saya
- Detail Laporan (status + komentar)
- Profil (info akun, kampus, masa aktif, logout, hapus akun)

### Admin Kampus
- Admin Dashboard (statistik per status/gedung)
- Daftar Laporan (filter)
- Detail Laporan (ubah status + catatan)
- Kelola Gedung

### Super Admin
- Kelola Kampus (+ domain)
- Kelola Admin
- Kelola Gedung (semua kampus)

---

## 7. MVP vs Nice-to-have

**MVP (wajib jadi dulu)**
- Auth: register + verifikasi email + login + cek expire
- Pilih kampus saat register + validasi domain
- Buat laporan (foto + kategori + urgensi + gedung + ruangan + deskripsi)
- Daftar laporan saya + detail + status
- Komentar di laporan
- Admin: daftar laporan + ubah status + catatan
- Admin: kelola gedung
- Super admin: seed kampus + promote admin

**Nice-to-have (kalau ada waktu)**
- Notifikasi push (FCM) saat status berubah
- Grafik/statistik
- Pencarian & filter lanjutan
- Export laporan
- Dark mode

---

## 8. Rencana Struktur Folder (`lib/`)

```
lib/
  main.dart
  app.dart                    // router + theme
  firebase_options.dart
  core/
    constants.dart
    utils/ (validators, image_compressor, date_formatter)
  models/
    user_model.dart
    campus_model.dart
    building_model.dart
    report_model.dart
    comment_model.dart
  services/
    auth_service.dart
    firestore_service.dart
    cloudinary_service.dart
  providers/                  // state management
    auth_provider.dart
  screens/
    auth/ (login, register, verify_email, forgot_password)
    user/ (home, create_report, my_reports, report_detail, profile)
    admin/ (dashboard, report_list, report_detail, manage_buildings)
    superadmin/ (manage_campuses, manage_admins)
  widgets/ (shared: buttons, cards, form fields, empty_state)
```

---

## 9. Checklist Setup Firebase

- [x] Buat project Firebase (plan Spark/gratis)
- [x] Aktifkan Authentication → Email/Password
- [x] Buat Cloud Firestore database bernama `default` (mode production + rules)
- [x] Cloudinary unsigned preset `ark-report` (foto laporan)
- [x] `flutterfire configure` → generate `firebase_options.dart`
- [ ] Daftarkan APK SHA (untuk auth Android)
- [x] Tulis & deploy security rules (user hanya akses data kampusnya, admin sesuai kampus, dst.)

---

## 10. Catatan Teknis

- **Verifikasi email tanpa Dynamic Links:** kirim link → user buka di browser → balik ke app → tombol "Saya sudah verifikasi" → `user.reload()` → cek `emailVerified`.
- **Expire:** cek `expireAt` saat login/app start, bukan scheduler. Tidak butuh Cloud Functions.
- **Foto:** kompres via `imageQuality` 70 sebelum upload ke Cloudinary (unsigned preset) untuk hemat kuota.
- **Keamanan:** password ditangani Firebase Auth (tidak pernah disimpan sendiri). Terapkan Firestore Security Rules agar user tidak bisa akses kampus lain.
- **Hapus akun:** reauth password → set user `inactive` → hapus akun Firebase Auth; laporan tetap tersimpan. Email bisa dipakai daftar ulang (kampus baru).

---

## 11. Akun Testing

Akun di bawah sudah terdaftar di Firebase Auth, email sudah terverifikasi, dan profil Firestore sudah aktif. Password sudah di-reset ulang agar bisa dipakai bersama.

| Role | Email | Password | Kampus | Keterangan |
|------|-------|----------|--------|------------|
| Super Admin | `superadmin@ark-report.app` | `SuperAdmin123!` | Pusat | Kelola kampus, admin, semua gedung |
| Admin Kampus | `admin.test@bsi.ac.id` | `Admin123!` | BSI Margonda | Ubah status laporan + kelola gedung |
| User | `user.test@bsi.ac.id` | `User123!` | BSI Margonda | Buat laporan + komentar |

**Data uji yang tersedia:**
- Kampus: `bsi-margonda` — BSI Margonda, Depok, domain `bsi.ac.id`
- Gedung: `Gedung A`, `Gedung B`, `Gedung C`

> ⚠️ Ini akun testing dengan password plaintext. Jangan dipakai untuk produksi / data asli. Kalau perlu reset, ganti password lewat Firebase Console → Authentication, atau minta super admin.

