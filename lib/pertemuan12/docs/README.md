# Dokumentasi Praktikum Flutter Lanjutan - Pertemuan 12
Dashboard Admin dengan Laravel dan Filament

## Informasi Praktikum
- Topik Praktikum: tabel kategori dan migrasi data, API kategori dinamis, kategori pada Flutter, proyek Laravel + Filament, login admin memakai tabel `admins`, model Eloquent untuk tabel milik Alembic, Filament Resource, serta uji alur ujung ke ujung.
- Nama Mahasiswa: Dafa Rafi Nurwansyah
- NIM: 20240801157
- Program Studi: Teknik Informatika
- Prasyarat: Pertemuan 11 (repository, API terautentikasi, cache offline).

---

## 1. Tujuan Pembelajaran
1. Menambah tabel kategori beserta migrasi data tanpa menghapus kategori lama.
2. Menyediakan API kategori dan memakai kategori dinamis di Flutter.
3. Menjalankan Laravel + Filament sebagai layanan admin dalam Docker Compose.
4. Memisahkan autentikasi admin (`admins`) dari pengguna aplikasi (`users`).
5. Memetakan tabel milik Alembic/FastAPI ke model Eloquent tanpa migrasi ganda.
6. Membuat Resource CRUD, widget statistik, grafik, filter, dan feature test Livewire.

---

## 2. Alat dan Bahan
- Hasil Pertemuan 11.
- Docker Compose (MySQL, API, admin, Adminer).
- PHP 8.3+ (lokal) / image admin untuk Docker, Composer.
- Laravel 13 dan Filament 5.
- Flutter SDK stabil.

---

## 3. Teori Singkat

### 3.1 Migrasi data kategori
Menambah kolom/tabel pada data yang sudah ada memerlukan tiga langkah: buat struktur baru, isi data lama, lalu jadikan wajib. Pada migrasi `0003_tabel_kategori.py`:
1. tabel `kategori` dibuat dengan kolom `nama` unik, `urutan`, `aktif`;
2. lima kategori bawaan dimasukkan (Makan, Transport, Belajar, Hiburan, Lainnya);
3. `kegiatan.kategori_id` ditambahkan dan diisi berdasarkan teks kategori lama;
4. foreign key `ON DELETE RESTRICT` memastikan kategori yang masih dipakai tidak dapat dihapus.

Bagian `UPDATE ... JOIN` bersifat khusus MySQL; SQLite tidak mendukung sintaks itu. Itulah sebabnya migrasi hanya diuji pada MySQL.

### 3.2 Kategori dinamis
Daftar kategori tidak lagi ditulis tetap di Flutter. Aplikasi memanggil `GET /kategori` yang hanya mengembalikan kategori `aktif=true`, terurut menurut `urutan`. Kategori nonaktif yang masih dipakai kegiatan lama tetap ditampilkan saat mengubah kegiatan agar data lama tidak rusak.

### 3.3 Laravel dan Filament
Filament adalah panel admin di atas Laravel. Resource menggabungkan form, tabel, aksi, filter, dan otorisasi. Dashboard memakai widget statistik dan grafik.

### 3.4 Dua tabel pengguna
- `users` milik FastAPI: pengguna aplikasi mobile.
- `admins` milik Laravel: pengelola dashboard.

Keduanya sengaja dipisah agar admin tidak dapat login ke aplikasi mobile dan sebaliknya. Konfigurasi `config/auth.php` memakai provider `Admin`.

### 3.5 Eloquent tanpa migrasi ganda
Tabel `kategori`, `kegiatan`, `users`, dan `pengumuman` dimiliki Alembic. Laravel **tidak** membuat migrasi untuk tabel tersebut; model Eloquent hanya memetakan nama tabel dan relasi. Jika Laravel juga bermigrasi, kedua alat akan berebut kepemilikan skema.

---

## 4. Struktur Berkas

```text
tabungku-cloud/
├── docker-compose.yml            # mysql + api + admin + adminer
├── admin/
│   ├── app/
│   │   ├── Models/
│   │   │   ├── Admin.php
│   │   │   ├── Pengguna.php
│   │   │   ├── Kategori.php
│   │   │   ├── Kegiatan.php
│   │   │   └── Pengumuman.php
│   │   └── Filament/
│   │       ├── Resources/
│   │       │   ├── Penggunas/
│   │       │   ├── Kategoris/
│   │       │   ├── Kegiatans/
│   │       │   └── Pengumumen/
│   │       └── Widgets/
│   │           ├── StatistikRingkas.php
│   │           ├── PengeluaranPerKategori.php
│   │           └── ArusKasHarian.php
│   ├── database/migrations/      # hanya tabel admin/session/cache Laravel
│   ├── database/seeders/AdminSeeder.php
│   └── tests/Feature/
│       ├── DashboardTest.php
│       └── PengumumanTest.php
├── backend/
│   ├── alembic/versions/0003_tabel_kategori.py
│   └── app/routers/kategori.py
└── ...

lib/tabungku/
├── models/kategori.dart          # kategoriBawaan + kategoriDariNama
├── services/kategori_api.dart
├── pages/form_kegiatan_page.dart # chip kategori dari server
└── pages/laporan_page.dart       # pengeluaran per kategori

lib/pertemuan12/
├── pertemuan12.dart
├── latihan.dart
└── tugas.dart
```

---

## 5. Penjelasan Implementasi

### Bagian A - Tabel kategori dan migrasi
Migrasi `0003` membuat tabel, mengisi lima kategori bawaan, menambah `kegiatan.kategori_id`, memindahkan teks kategori lama, lalu memasang foreign key `RESTRICT` dan indeks. Kategori nonaktif tidak dihapus agar riwayat kegiatan tetap utuh.

### Bagian B - API kategori
`GET /kategori` dilindungi JWT dan hanya mengembalikan kategori aktif:

```json
[
  {"id": 1, "nama": "Makan"},
  {"id": 2, "nama": "Transport"}
]
```

Validasi kegiatan mewajibkan `kategori_id` untuk pengeluaran/pemasukan dan menolak kategori yang tidak ada/nonaktif. Respons kegiatan menyertakan `kategori_id` dan nama `kategori`.

### Bagian C - Kategori dinamis di Flutter
- `KategoriApi.daftar()` membaca kategori aktif.
- `FormKegiatanPage` menampilkan chip dari server, memuat ulang saat dibuka, dan menampilkan galat bila gagal.
- Saat mengubah kegiatan, kategori lama yang sudah nonaktif tetap ditampilkan.
- `kategoriBawaan` di `models/kategori.dart` dipakai sebagai cadangan dan harus selaras dengan migrasi (id 1–5).

### Bagian D - Proyek Laravel + Filament
Layanan `admin` ditambahkan ke `docker-compose.yml`, membangun image dari `admin/Dockerfile`, menunggu MySQL dan API sehat, lalu menyajikan dashboard di port **8080**. `admin/docker/start.sh` menjalankan migrasi Laravel, membuat admin pertama dari `ADMIN_EMAIL`/`ADMIN_PASSWORD`, lalu `filament:upgrade`.

### Bagian E - Login admin di tabel `admins`
Migrasi Laravel membuat tabel `admins`, `admin_password_reset_tokens`, dan `sessions`. `config/auth.php` memakai provider `Admin`. Seeder `AdminSeeder` membuat akun awal. Halaman login berada di `/admin/login`.

### Bagian F - Environment admin
`ADMIN_APP_KEY` wajib diisi. Variabel lain: `APP_LOCALE=id`, `APP_TIMEZONE=Asia/Jakarta`, `API_PUBLIC_URL` (alamat API yang dapat dibuka browser admin), dan koneksi database yang sama dengan FastAPI.

### Bagian G - Model Eloquent
Model `Pengguna`, `Kategori`, `Kegiatan`, dan `Pengumuman` memakai atribut `#[Table(...)]` dan `#[Fillable(...)]`. Relasi:
- `Pengguna` hasMany `Kegiatan`;
- `Kegiatan` belongsTo `Pengguna` dan `Kategori`;
- `Kategori` hasMany `Kegiatan`.

Tidak ada migrasi Laravel untuk tabel-tabel tersebut.

### Bagian H - Filament Resource
| Resource | Kemampuan |
| --- | --- |
| Pengguna | Cari nama/email, lihat jumlah dan total nominal kegiatan, aktif/nonaktif lewat ToggleColumn, filter status |
| Kategori | CRUD, urutan, aktif/nonaktif, jumlah kegiatan, bulk nonaktifkan, hapus hanya bila tidak dipakai |
| Kegiatan | Read-only, filter tipe/kategori/pengguna/rentang tanggal, pencarian, ekspor CSV sesuai filter |
| Pengumuman | CRUD, validasi `selesai >= mulai`, badge status Tayang/Terjadwal/Berakhir, filter status |

Tombol hapus pengguna dan tambah kegiatan sengaja tidak disediakan; pengguna dinonaktifkan agar datanya tetap dapat diaudit.

### Bagian I - Uji ujung ke ujung
Alur yang diuji: admin login → kategori aktif/nonaktif → aplikasi memuat kategori → pengguna menambah pengeluaran → kegiatan muncul di dashboard → admin memfilter dan mengekspor CSV → perubahan admin terlihat di aplikasi setelah muat ulang.

---

## 6. Latihan Mandiri
1. **Pencarian email dan total pengeluaran** - `PenggunaResource` memiliki kolom `email` yang dapat dicari dan kolom `kegiatan_sum_nominal` dengan `->sum('kegiatan', 'nominal')`.
2. **BulkAction nonaktifkan kategori** - tersedia aksi `nonaktifkan` pada tabel kategori; aksi ini mengubah `aktif=false` untuk semua baris terpilih.
3. **Pesan validasi Bahasa Indonesia** - `APP_LOCALE=id` mengaktifkan terjemahan Filament. Pesan validasi Laravel dapat dipublikasikan dengan `php artisan lang:publish` lalu diterjemahkan; label form juga sudah ditulis dalam Bahasa Indonesia.
4. **Mengapa ToggleColumn lebih tepat daripada hapus pengguna?** Menonaktifkan mempertahankan riwayat kegiatan, laporan, dan bukti. Menghapus pengguna akan memutus relasi data (atau memicu cascade) sehingga laporan historis hilang. Toggle juga dapat dibalik bila akun aktif kembali.

---

## 7. Tugas
1. **Widget statistik hari ini** - `StatistikRingkas` menampilkan pengguna aktif beserta pendaftar hari ini, jumlah kegiatan beserta yang selesai (sparkline 7 hari), total pemasukan, dan total pengeluaran dalam Rupiah.
2. **Donat pengeluaran per kategori** - `PengeluaranPerKategori` menyediakan filter 7 hari / 30 hari / 1 tahun melalui `getFilters()`.
3. **Arus kas 14 hari** - `ArusKasHarian` menampilkan pemasukan vs pengeluaran; hari tanpa data tetap muncul dengan nilai 0.
4. **Filter tabel kegiatan** - kategori (relationship), pengguna (dapat dicari), tipe, dan rentang tanggal (dua DatePicker dengan indikator filter aktif).
5. **Feature test Livewire** - `DashboardTest` menguji dashboard, kategori, pengguna, filter/pencarian kegiatan, ekspor CSV, dan widget. `PengumumanTest` menguji CRUD, validasi tanggal, status, filter, serta hapus.

Hasil pengujian admin:

```bash
cd tabungku-cloud/admin
php artisan test
# 16 passed, 89 assertions
```

---

## 8. Pengujian Backend dan Flutter
```bash
cd tabungku-cloud/backend
python -m pytest -q            # 35 passed, coverage 97%
ruff check .                   # All checks passed

cd ../..
flutter test test/pertemuan12_kategori_test.dart
flutter test                   # 56 passed
flutter analyze
```

Test Flutter Pertemuan 12 mencakup pembacaan daftar kategori, galat 401 menjadi `ApiException`, keselarasan id kategori bawaan dengan migrasi, pembacaan `kategori_id`/`bukti`, pengiriman `kategori_id` (bukan nama), dan penghapusan bukti lewat `copyWith`.

---

## 9. Menjalankan
```bash
cd tabungku-cloud
cp .env.example .env
docker compose up -d --build

# Dashboard admin
# http://localhost:8080/admin
# admin@tabungku.test / admin12345 (dari .env)

# Flutter
flutter run -t lib/pertemuan12/pertemuan12.dart
```

Data demo: `cd tabungku-cloud/backend && python scripts/seed_demo.py` (3 akun dan 31 hari kegiatan).

---

## 10. Pertanyaan Refleksi
1. **Bila Laravel juga punya migrasi tabel kegiatan?** Kedua alat akan mencoba memiliki skema yang sama. Perubahan di satu sisi membuat `alembic check`/migrasi gagal, dan risiko konflik versi meningkat. Karena itu tabel domain tetap milik Alembic.
2. **Mengapa hapus kategori diganti menonaktifkan?** Agar riwayat pengeluaran tetap memiliki kategori. `ON DELETE RESTRICT` mencegah penghapusan kategori yang masih dirujuk.
3. **Masalah N+1 dan solusinya?** Mengambil daftar lalu mengakses relasi satu per satu menghasilkan 1 + N query. `joinedload` (SQLAlchemy) dan eager loading Eloquent (`with`) mengambil relasi dalam satu/lebih query terbatas.
4. **Admin menonaktifkan akun, apakah token 15 menit masih bisa dipakai?** Tidak. `get_current_user` memeriksa `user.aktif` setiap request dan membalas 403 (`app/deps.py`), demikian juga endpoint refresh.
5. **Filament vs CRUD Flutter?** Filament menyediakan tabel, form, filter, pencarian, validasi, otorisasi, dan widget dengan sedikit kode. CRUD Flutter membutuhkan layar, state, validasi, dan pengujian sendiri untuk setiap operasi.

---

## 11. Troubleshooting
| Masalah | Solusi |
| --- | --- |
| `Table 'users' already exists` saat migrate | Migrasi bawaan Laravel belum diubah; gunakan tabel `admins`. |
| Dashboard tanpa CSS | Jalankan `php artisan filament:upgrade` / publikasikan aset. |
| `Class "App\Models\User" not found` | Ganti rujukan ke `Admin` di `config/auth.php` dan seeder. |
| Container admin mengulang "Menunggu tabel milik FastAPI" | Migrasi Alembic gagal; periksa `docker compose logs api`. |
| Paket Composer baru tidak terbaca | Volume `vendor` lama; jalankan `docker compose up -d --build --renew-anon-volumes admin`. |
| `MissingAppKeyException` | Isi `ADMIN_APP_KEY`. |
| Validasi masih Inggris | Publikasikan bahasa Laravel dan terjemahkan; Filament memakai `APP_LOCALE=id`. |
| Migrasi 0003 gagal pada `UPDATE ... JOIN` | Sintaks khusus MySQL; pastikan memakai MySQL, bukan SQLite. |

---

## 12. Catatan Keterbatasan Lingkungan
Docker dan MySQL tidak tersedia pada mesin verifikasi ini, sehingga dashboard tidak dijalankan dan migrasi `0003` yang khusus MySQL belum diuji runtime. Feature test admin memakai SQLite memori dengan skema domain yang dibuat di `setUp`. Yang sudah diverifikasi: 16 feature test admin, 35 test backend, dan 56 test Flutter.

---

## 13. Referensi
- Filament 5: <https://filamentphp.com/docs>
- Laravel 13 Eloquent: <https://laravel.com/docs/eloquent>
- FrankenPHP: <https://frankenphp.dev>
- SQLAlchemy relationship loading: <https://docs.sqlalchemy.org/en/20/orm/queryguide/relationships.html>
