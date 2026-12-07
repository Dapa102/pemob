# Dokumentasi Praktikum Flutter Lanjutan - Pertemuan 10
Autentikasi JWT dan Data per Pengguna

## Informasi Praktikum
- Topik Praktikum: perbedaan autentikasi dan otorisasi, hash password Argon2, siklus hidup JWT, endpoint register/login/profil, dependency pengguna aktif, isolasi data per pengguna, serta penyimpanan token yang aman di Flutter.
- Nama Mahasiswa: Dafa Rafi Nurwansyah
- NIM: 20240801157
- Program Studi: Teknik Informatika
- Prasyarat: Pertemuan 9 (endpoint `/kegiatan` dan `/laporan`).

---

## 1. Tujuan Pembelajaran
1. Membedakan autentikasi (siapa pengguna) dan otorisasi (data apa yang boleh diakses).
2. Menyimpan password memakai hash Argon2, bukan teks biasa.
3. Menjelaskan struktur dan siklus hidup JWT (`header.payload.signature`, `exp`, `sub`, `jenis`, `jti`).
4. Membuat endpoint register, login, refresh, profil, dan ganti password.
5. Melindungi endpoint dengan dependency sehingga setiap pengguna hanya melihat datanya sendiri.
6. Menyimpan token di `flutter_secure_storage` dan mengirim header `Authorization` otomatis.

---

## 2. Alat dan Bahan
- Hasil Pertemuan 9 di folder `tabungku-cloud/`.
- Docker Engine/Desktop + Docker Compose V2 (untuk MySQL dan API).
- Flutter SDK stabil dan Dart 3.
- Paket Python: `PyJWT`, `pwdlib[argon2]`, `python-multipart`, `email-validator`.
- Paket Flutter: `flutter_secure_storage`.
- Port: 8000 (API), 3307 (MySQL), 8081 (Adminer).

---

## 3. Teori Singkat

### 3.1 Autentikasi vs otorisasi
Autentikasi menjawab **siapa Anda** (login). Otorisasi menjawab **apa yang boleh Anda lakukan** (hanya data milik sendiri). Keduanya harus diperiksa di server; menyembunyikan tombol di aplikasi tidak cukup.

### 3.2 Hash password
Password tidak pernah disimpan apa adanya. Server menyimpan hasil Argon2 yang lambat dan ber-salt. Saat login, password yang diketik di-hash ulang lalu dibandingkan dengan hash tersimpan. Bila database bocor, password asli tetap tidak terbaca.

### 3.3 JWT
JWT berbentuk `header.payload.signature`. Payload hanya di-encode base64, **bukan dienkripsi**, sehingga jangan menyimpan rahasia di dalamnya. Keamanan berasal dari signature yang dibuat dengan `JWT_SECRET`.

| Klaim | Arti |
| --- | --- |
| `sub` | id pengguna pemilik token |
| `jenis` | `access` atau `refresh` |
| `iat` | waktu token dibuat |
| `exp` | waktu token kedaluwarsa |
| `jti` | id unik token; dua token pada detik yang sama tetap berbeda |

Alur: `POST /auth/login` → token → `GET /kegiatan` dengan `Authorization: Bearer <token>` → 200 atau 401.

### 3.4 Isolasi data
Setiap kegiatan memiliki `user_id`. Semua query memakai `WHERE user_id = :id_pengguna_login`. Meminta data milik orang lain dibalas **404**, bukan 403, agar penyerang tidak dapat menebak id mana yang benar-benar ada.

### 3.5 Penyimpanan token di HP
`shared_preferences` menyimpan teks biasa. Token adalah kunci akun, sehingga disimpan di `flutter_secure_storage` yang memakai Android Keystore dan iOS Keychain.

---

## 4. Struktur Berkas

```text
tabungku-cloud/backend/
├── requirements.txt              # PyJWT, pwdlib[argon2], python-multipart, email-validator
├── alembic/versions/
│   └── 0002_users_dan_pemilik_kegiatan.py
├── app/
│   ├── config.py                 # JWT_SECRET, ACCESS_TOKEN_MENIT, REFRESH_TOKEN_MENIT
│   ├── models.py                 # User + relasi Kegiatan.user_id
│   ├── schemas.py                # UserCreate, UserUpdate, Token, GantiPassword
│   ├── security.py               # hash Argon2 + buat/baca token
│   ├── deps.py                   # get_current_user, DbSession, UserAktif
│   └── routers/
│       ├── auth.py               # register, login, refresh, profil, ganti password
│       ├── kegiatan.py           # CRUD terisolasi per pengguna
│       └── laporan.py            # laporan terisolasi per pengguna
└── tests/
    └── test_auth.py

lib/
├── tabungku/
│   ├── services/
│   │   ├── auth_api.dart         # register, login, profil, target, ganti password
│   │   ├── token_storage.dart    # SecureTokenStorage + MemoryTokenStorage (test)
│   │   └── api_client.dart       # header Authorization + auto-refresh
│   ├── state/sesi.dart           # muatSesi, segarkanToken, hapusSesi
│   └── pages/
│       ├── login_page.dart
│       └── register_page.dart
└── pertemuan10/
    ├── pertemuan10.dart          # entry point utama (data masih SQLite)
    ├── latihan.dart
    └── tugas.dart
```

---

## 5. Penjelasan Implementasi

### Bagian A - Dependensi dan kunci rahasia
`JWT_SECRET` wajib diganti melalui `.env`. Nilai bawaan hanya untuk pengembangan dan ditolak saat `APP_ENV=production`. Umur token diatur dengan:

```dotenv
ACCESS_TOKEN_MENIT=15
REFRESH_TOKEN_MENIT=10080
```

`docker-compose.yml` dan `docker-compose.prod.yml` meneruskan kedua variabel itu ke container API.

### Bagian B - Model User dan migrasi 0002
`app/models.py` menambahkan `User` dengan `nama`, `email` unik, `password_hash`, `target_harian`, `aktif`, dan `created_at`. `Kegiatan` mendapat `user_id` dengan `ON DELETE CASCADE` dan indeks.

Migrasi `0002_users_dan_pemilik_kegiatan.py`:
1. membuat tabel `users`;
2. menghapus data kegiatan lama yang belum punya pemilik (data uji Pertemuan 9);
3. menambah `user_id` NOT NULL, indeks, dan foreign key.

Pola "nullable → isi data → NOT NULL" dijelaskan di modul dan dipakai lagi pada migrasi kategori.

### Bagian C - Hash password dan token
`app/security.py` memakai `PasswordHash.recommended()` (Argon2) untuk `hash_password` dan `cek_password`. Token dibuat oleh `_buat_token()` dengan klaim `sub`, `jenis`, `iat`, `exp`, dan `jti`. `baca_token()` memvalidasi signature dan masa berlaku.

### Bagian D - Dependency pengguna aktif
`app/deps.py` menyediakan `get_current_user`:
- membaca token Bearer;
- menolak token yang bukan `jenis=access`;
- menolak token rusak/kedaluwarsa dengan 401;
- menolak akun `aktif=false` dengan 403;
- mengembalikan objek `User` kepada endpoint.

Alias `DbSession` dan `UserAktif` membuat signature endpoint ringkas.

### Bagian E - Endpoint autentikasi
| Method + URL | Fungsi | Kode sukses |
| --- | --- | --- |
| `POST /auth/register` | Daftar akun baru | 201 |
| `POST /auth/login` | Form `username` (email) + `password` | 200 |
| `POST /auth/refresh` | Tukar refresh token dengan pasangan baru | 200 |
| `GET /users/me` | Profil pengguna login | 200 |
| `PATCH /users/me` | Ubah nama / target harian | 200 |
| `POST /auth/ganti-password` | Verifikasi password lama lalu ganti | 204 |

Pesan login sengaja sama untuk email salah dan password salah: `"Email atau password salah"`. Akun nonaktif dibalas 403.

### Bagian F - Melindungi kegiatan dan laporan
Semua endpoint kegiatan dan laporan memakai `UserAktif`. Query selalu menyertakan filter `user_id`; detail milik pengguna lain menghasilkan 404. Endpoint bukti struk juga memeriksa pemilik sebelum menyentuh berkas.

### Bagian G - Menguji otorisasi
`tests/test_auth.py` dan `tests/test_kegiatan.py` menguji:
- register, email ganda (409), validasi password;
- login benar/salah dan akun nonaktif;
- akses tanpa token (401), token palsu, dan refresh token yang dipakai sebagai access token;
- pengguna A tidak dapat membaca, mengubah, atau menghapus kegiatan pengguna B (404).

### Bagian H - Login di Flutter
- `TokenStorage` menyimpan access token, refresh token, dan profil. `MemoryTokenStorage` dipakai di unit test agar tidak butuh plugin.
- `AuthApi.masuk()` mengirim form login, menyimpan token, lalu memanggil `/users/me`.
- `muatSesi()` memulihkan sesi saat aplikasi dibuka; bila server tidak dapat dihubungi, profil tersimpan tetap dipakai (mode offline).
- `ApiClient` menambahkan header `Authorization` dan menangani 401 (lihat Tugas).
- `TabungKuApp` menampilkan `LoginPage` selama `pengguna.value == null`, dan `ShellPage` setelah login. Tombol Keluar memanggil `hapusSesi()`.
- Inisial nama tampil di `CircleAvatar` pada AppBar.

---

## 6. Latihan Mandiri
1. **Endpoint ganti password** - tersedia `POST /auth/ganti-password` (204) dan dialog "Ganti password" di halaman Pengaturan. Password baru divalidasi minimal 8 karakter, memuat huruf dan angka.
2. **Access token 1 menit** - set `ACCESS_TOKEN_MENIT=1`, login, tunggu, lalu panggil `/users/me`. Responsnya `401 {"detail":"Token tidak valid atau sudah kedaluwarsa"}`. Dengan auto-refresh, request akan disegarkan otomatis bila refresh token masih berlaku.
3. **Validasi password** - aturan yang sama ditulis di Pydantic (`_PasswordValid` dan `GantiPassword`) dan di form Flutter, sehingga klien dan server konsisten.
4. **Inisial nama** - `Pengguna.inisial` mengambil huruf awal nama dan ditampilkan di AppBar.

---

## 7. Tugas - Refresh Token

### Backend
- Access token 15 menit, refresh token 7 hari (`ACCESS_TOKEN_MENIT`, `REFRESH_TOKEN_MENIT`).
- Payload memuat `jenis`; `get_current_user` menolak refresh token.
- `POST /auth/refresh` hanya menerima token `jenis=refresh`, menolak access token, token kedaluwarsa, pengguna yang dihapus, dan akun nonaktif.
- Setiap token mendapat `jti` unik sehingga dua token yang dibuat pada detik yang sama tidak identik.

### Flutter
`ApiClient` (decorator atas `http.Client`) melakukan:
1. Menambahkan `Authorization: Bearer <access token>`.
2. Bila respons 401 dan URL bukan `/auth/login`, `/auth/register`, atau `/auth/refresh`, meminta token baru.
3. Menyimpan `Future` refresh di variabel **static** sehingga beberapa request 401 bersamaan hanya memicu **satu** permintaan refresh.
4. Mengulang request asli satu kali dengan token baru.
5. Bila refresh ditolak (401/403), memanggil `hapusSesi()` (auto-logout).
6. Bila server tidak dapat dihubungi saat refresh, **tidak logout** agar pengguna tidak terlempar saat jaringan putus.

### Bukti isolasi data
Pengujian otomatis di `tests/test_kegiatan.py` memakai dua akun dan memastikan akun kedua mendapat 404 saat membaca, mengubah, atau menghapus kegiatan akun pertama. Isolasi yang sama diuji untuk laporan dan bukti.

---

## 8. Pengujian
```bash
cd tabungku-cloud/backend
python -m pytest -q
ruff check .

cd ../..
flutter test test/pertemuan10_auth_sesi_test.dart
flutter analyze
```

Hasil yang diperoleh:
- Backend: **35 passed**, cakupan **97%**, `ruff` bersih.
- Flutter: test Pertemuan 10 lulus, termasuk register, login, ganti password, pemulihan sesi, pembersihan data rusak, refresh token, dan auto-refresh.
- Seluruh suite Flutter: **56 passed**.

---

## 9. Menjalankan
```bash
cd tabungku-cloud
cp .env.example .env
docker compose up -d --build

cd ..
flutter run -t lib/pertemuan10/pertemuan10.dart
```

Data kegiatan pada Pertemuan 10 masih memakai SQLite sesuai modul; autentikasi tetap memakai API. Gunakan `latihan.dart` atau `tugas.dart` untuk variasi Latihan/Tugas.

Akun demo (setelah `python scripts/seed_demo.py`): `budi@contoh.id` / `rahasia123`.

---

## 10. Pertanyaan Refleksi
1. **Mengapa pesan login salah dibuat sama?** Agar penyerang tidak dapat membedakan "email tidak terdaftar" dari "password salah". Perbedaan pesan memungkinkan enumerasi akun.
2. **Payload JWT dapat dibaca, apa yang membuatnya aman?** Signature dengan `JWT_SECRET`. Payload yang diubah membuat signature tidak cocok, sehingga token ditolak.
3. **Kelemahan JWT stateless saat mencabut akses?** Token yang sudah diterbitkan tetap berlaku sampai `exp`. Kolom `aktif` diperiksa di setiap request sehingga admin dapat langsung memblokir akun; untuk pencabutan per token perlu daftar token/denylist atau `token_version`.
4. **Mengapa 404, bukan 403?** 403 membocorkan bahwa data itu ada. 404 menyamarkan keberadaan data milik orang lain.
5. **Mengapa bukan shared_preferences?** Token adalah kredensial. Penyimpanan biasa mudah dibaca pada perangkat yang di-root; secure storage memakai Keystore/Keychain.

---

## 11. Troubleshooting
| Masalah | Solusi |
| --- | --- |
| `Form data requires "python-multipart"` | Tambahkan paket lalu build ulang container. |
| `email-validator is not installed` | Tambahkan `email-validator`, build ulang. |
| Semua request 401 setelah `.env` diubah | `JWT_SECRET` berganti; login ulang. |
| Migrasi 0002 gagal foreign key | Pastikan `DELETE FROM kegiatan` berjalan sebelum `add_column`. |
| Login berhasil tetapi tetap di Login | Pastikan `simpanSesi` mengisi `pengguna.value`. |
| `MissingPluginException` secure storage | Hentikan aplikasi, `flutter run` ulang; di test pakai `MemoryTokenStorage`. |
| Refresh berulang tanpa henti | Pastikan 401 dari `/auth/login` dan `/auth/refresh` tidak memicu refresh. |

---

## 12. Catatan Keterbatasan Lingkungan
Docker daemon dan MySQL tidak tersedia pada mesin pengembangan ini, sehingga stack tidak dijalankan saat verifikasi. Yang sudah diverifikasi: seluruh unit test backend (SQLite sementara), test Flutter, dan pemeriksaan statis. Perintah Docker di atas mengikuti konfigurasi yang disediakan dan perlu dijalankan pada mesin dengan Docker aktif.

---

## 13. Referensi
- FastAPI, OAuth2 with Password and JWT: <https://fastapi.tiangolo.com/tutorial/security/oauth2-jwt/>
- RFC 7519 JSON Web Token; debugger <https://jwt.io>
- OWASP Password Storage Cheat Sheet
- `flutter_secure_storage`: <https://pub.dev/packages/flutter_secure_storage>
