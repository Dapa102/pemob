# TabungKu Cloud

Backend, dashboard admin, dan stack deployment untuk aplikasi TabungKu (Pertemuan 8–14). Satu stack menjalankan MySQL, FastAPI, Laravel + Filament, dan Nginx.

## Arsitektur

```text
                         +-----------------------------+
                         |        Docker network       |
  Flutter app  --HTTP--> |  Nginx :80                  |
                         |   ├── /api/  -> FastAPI :8000 -> MySQL 8.4
                         |   └── /      -> Admin   :8080 -> MySQL 8.4
                         +-----------------------------+
```

- **FastAPI** menyediakan REST API ber-JWT untuk aplikasi mobile.
- **Laravel + Filament** menyediakan dashboard admin di tabel `admins` (terpisah dari `users`).
- **Alembic** adalah satu-satunya pemilik skema tabel domain (`users`, `kategori`, `kegiatan`, `pengumuman`). Laravel tidak membuat migrasi untuk tabel tersebut.
- **Nginx** menjadi satu pintu masuk di produksi; MySQL dan layanan internal tidak membuka port ke host.

## Struktur Folder

```text
tabungku-cloud/
├── .env.example
├── docker-compose.yml            # pengembangan
├── docker-compose.prod.yml       # produksi
├── nginx/default.conf
├── scripts/
│   ├── backup.sh
│   └── restore.sh
├── backend/
│   ├── Dockerfile
│   ├── requirements.txt
│   ├── requirements-dev.txt
│   ├── start.sh
│   ├── alembic/
│   │   └── versions/0001…0005
│   ├── app/
│   │   ├── config.py
│   │   ├── security.py
│   │   ├── deps.py
│   │   ├── models.py
│   │   ├── schemas.py
│   │   ├── bukti.py
│   │   ├── main.py
│   │   └── routers/
│   │       ├── auth.py
│   │       ├── health.py
│   │       ├── kegiatan.py
│   │       ├── kategori.py
│   │       ├── laporan.py
│   │       └── pengumuman.py
│   ├── scripts/seed_demo.py
│   └── tests/
└── admin/
    ├── Dockerfile
    ├── app/Filament/
    │   ├── Resources/…
    │   └── Widgets/…
    ├── database/seeders/AdminSeeder.php
    └── tests/Feature/
```

## Prasyarat

- Docker Engine/Desktop + Docker Compose V2.
- RAM Docker minimal 4 GB.
- Flutter SDK stabil (aplikasi mobile ada di root repositori).
- Port pengembangan: 8000 (API), 3307 (MySQL), 8080 (dashboard), 8081 (Adminer).

## Menjalankan Pengembangan

```bash
cd tabungku-cloud
cp .env.example .env
docker compose up -d --build
docker compose ps
```

Tunggu `mysql` **healthy**, lalu `api` dan `admin` sehat.

| Layanan | URL |
| --- | --- |
| API | http://localhost:8000 |
| Swagger UI | http://localhost:8000/docs |
| Health | http://localhost:8000/health |
| Dashboard admin | http://localhost:8080/admin |
| Adminer | http://localhost:8081 |
| MySQL dari laptop | `localhost:3307` |

Data demo:

```bash
docker compose exec api python scripts/seed_demo.py
```

Tiga akun aplikasi (password sama): `budi@contoh.id`, `siti@contoh.id`, `rina@contoh.id` — password `rahasia123`, beserta 31 hari kegiatan.

Admin default dari `.env`: `admin@tabungku.test` / `admin12345`.

## Konfigurasi Penting

| Variabel | Fungsi |
| --- | --- |
| `JWT_SECRET` | Kunci signature JWT; wajib ≥ 32 karakter di produksi |
| `ACCESS_TOKEN_MENIT` | Umur access token (bawaan compose: 15) |
| `REFRESH_TOKEN_MENIT` | Umur refresh token (bawaan compose: 10080 = 7 hari) |
| `MYSQL_*` | Kredensial dan nama database |
| `ADMIN_APP_KEY` | `APP_KEY` Laravel; wajib |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | Admin pertama yang dibuat saat start |
| `API_PUBLIC_URL` | Alamat API yang dapat dibuka browser admin (untuk foto) |
| `PUBLIC_URL` | Alamat publik dashboard (produksi) |
| `UPLOAD_DIR` | Folder bukti struk (volume `/data/uploads`) |
| `CORS_ORIGINS` | Origin Flutter Web yang diizinkan, dipisah koma |

## Endpoint API

Semua endpoint selain auth/health memerlukan header `Authorization: Bearer <access_token>`.

### Autentikasi dan Profil

| Method | URL | Keterangan |
| --- | --- | --- |
| POST | `/auth/register` | JSON `nama`, `email`, `password` → 201 |
| POST | `/auth/login` | Form `username` (email) + `password` → access + refresh token |
| POST | `/auth/refresh` | JSON `refresh_token` → pasangan token baru |
| GET | `/users/me` | Profil pengguna login |
| PATCH | `/users/me` | Ubah `nama` / `target_harian` (0–10.000.000) |
| POST | `/auth/ganti-password` | `password_lama`, `password_baru` → 204 |

Aturan password: 8–72 karakter, memuat huruf dan angka. Login salah dan email tidak terdaftar memakai pesan yang sama. Akun nonaktif → 403.

### Kegiatan

| Method | URL | Keterangan |
| --- | --- | --- |
| GET | `/kegiatan?tanggal=&tipe=&selesai=&q=&kategori_id=&urut=&limit=&offset=` | Daftar terisolasi per pengguna |
| GET | `/kegiatan/{id}` | Detail; milik pengguna lain → 404 |
| POST | `/kegiatan` | 201 |
| PUT | `/kegiatan/{id}` | Ganti seluruh data |
| PATCH | `/kegiatan/{id}` | Ubah sebagian |
| DELETE | `/kegiatan/{id}` | 204 |
| POST | `/kegiatan/{id}/bukti` | Multipart field `berkas` (JPG/PNG/WEBP, maks 2 MB) |
| DELETE | `/kegiatan/{id}/bukti` | Hapus berkas dan kolom `bukti` |

Aturan bisnis: judul tidak boleh kosong; nominal > 0 untuk pemasukan/pengeluaran; pengeluaran/pemasukan wajib `kategori_id` aktif; `tipe=tanpa` memaksa nominal 0 dan kategori `null`.

### Kategori

| Method | URL | Keterangan |
| --- | --- | --- |
| GET | `/kategori` | Kategori aktif, urut menurut `urutan` |

### Laporan

| Method | URL | Keterangan |
| --- | --- | --- |
| GET | `/laporan/harian?tanggal=` | Ringkasan + pengeluaran per kategori |
| GET | `/laporan/rentang?mulai=&sampai=` | Ringkasan per hari; maksimal 31 hari |
| GET | `/laporan/bulanan?tahun=&bulan=` | Total sebulan, per kategori, hari target tercapai |
| GET | `/laporan/ekspor.csv?mulai=&sampai=` | CSV; maksimal 366 hari |

Contoh `/laporan/harian`:

```json
{
  "tanggal": "2026-10-06",
  "jumlah_kegiatan": 4,
  "selesai": 2,
  "pemasukan": 50000,
  "pengeluaran": 25000,
  "tabungan": 25000,
  "per_kategori": [
    { "kategori": "Makan", "total": 15000 },
    { "kategori": "Transport", "total": 10000 }
  ]
}
```

`tabungan = pemasukan - pengeluaran`, sehingga bisa negatif.

### Pengumuman

| Method | URL | Keterangan |
| --- | --- | --- |
| GET | `/pengumuman` | Pengumuman aktif hari ini (rentang `mulai`–`selesai`) |

### Health

| Method | URL | Keterangan |
| --- | --- | --- |
| GET | `/health` | Status API + database; database mati → **503** |
| GET | `/info` | Nama, versi, zona waktu, waktu server |

## Migrasi Alembic

Revisi:

| Revisi | Isi |
| --- | --- |
| `0001` | Tabel `kegiatan` |
| `0002` | Tabel `users`, `kegiatan.user_id`, foreign key cascade |
| `0003` | Tabel `kategori`, lima kategori bawaan, `kegiatan.kategori_id` |
| `0004` | Kolom `kegiatan.bukti` |
| `0005` | Tabel `pengumuman` |

`start.sh` menjalankan `alembic upgrade head` sebelum API menyala. Perintah manual:

```bash
docker compose exec api alembic current
docker compose exec api alembic check
docker compose exec api alembic history
docker compose exec api alembic downgrade -1
docker compose exec api alembic upgrade head
```

> Migrasi `0003` memakai `UPDATE ... JOIN` yang khusus MySQL, sehingga tidak dapat dijalankan pada SQLite.

## Pengujian

### Backend

```bash
cd tabungku-cloud/backend
python -m pip install -r requirements-dev.txt
python -m pytest --cov=app --cov-report=term-missing
ruff check .
```

Hasil terverifikasi: **35 passed**, cakupan **97%**, `ruff` bersih. Test memakai SQLite sementara; `conftest.py` menimpa dependency database. Cakupan mencakup auth, isolasi data, CRUD, kategori, laporan, bukti, pengumuman, dan pengaturan produksi.

### Dashboard admin

```bash
cd tabungku-cloud/admin
composer install
cp .env.example .env
php artisan key:generate
php artisan test
```

Hasil terverifikasi: **16 passed, 89 assertions** (dashboard, kategori, pengguna, filter/pencarian kegiatan, ekspor CSV, widget, dan pengumuman).

### Flutter

```bash
flutter test
flutter analyze
```

Hasil terverifikasi: **56 passed**; analyzer tanpa error/warning (hanya info deprecation `package:flutter/material.dart` pada Flutter 3.50).

## Deployment Produksi

```bash
cd tabungku-cloud
cp .env.example .env
# Ganti minimal: JWT_SECRET (>=32 karakter), MYSQL_*, ADMIN_APP_KEY,
# ADMIN_EMAIL/ADMIN_PASSWORD, PUBLIC_URL.

docker compose -f docker-compose.prod.yml up -d --build
docker compose -f docker-compose.prod.yml ps
```

Perbedaan penting dari compose pengembangan:

| Aspek | Pengembangan | Produksi |
| --- | --- | --- |
| Port ke host | 8000, 3307, 8080, 8081 | hanya Nginx (80) |
| Dokumentasi API | terbuka | ditutup (`APP_ENV=production`) |
| Kode | bind mount + reload | disalin ke image |
| API user | root container | non-root `app` |
| Nginx | tidak dipakai | satu pintu masuk + limit login |
| MySQL | port terbuka untuk Adminer | hanya jaringan internal |

Validasi konfigurasi tanpa menjalankan container:

```bash
docker compose -f docker-compose.prod.yml config
```

Jika `JWT_SECRET` masih bawaan atau kurang dari 32 karakter, API menolak start pada mode produksi.

## Backup dan Restore

```bash
# Backup database + foto
sh scripts/backup.sh docker-compose.prod.yml

# Restore (ganti waktu sesuai nama berkas)
sh scripts/restore.sh 20261006-175155 docker-compose.prod.yml
```

Hasil backup berada di `backups/` dan tidak di-commit. Simpan salinan off-site; backup di server yang sama akan hilang bila server mati.

## CI

`.github/workflows/ci.yml` menjalankan empat job:

1. **backend** — `ruff` + `pytest` dengan ambang cakupan 85%.
2. **mobile** — `flutter analyze` + `flutter test`.
3. **admin** — `php artisan test`.
4. **docker** — build image API dan admin dengan mode produksi.

## Troubleshooting

| Masalah | Solusi |
| --- | --- |
| `/health` 503 | MySQL belum sehat; cek `docker compose logs mysql`. |
| API gagal start di produksi | `JWT_SECRET` belum diganti/kurang dari 32 karakter. |
| Dashboard tanpa CSS | Pastikan `Host $http_host` di Nginx dan `trustProxies` Laravel. |
| Foto tidak tampil di dashboard | `API_PUBLIC_URL` harus alamat yang dapat dibuka browser admin. |
| Login admin produksi ditolak | Admin dibuat saat pertama start; mengubah `.env` setelahnya tidak mengganti password. |
| `PermissionError` unggah | Volume lama dibuat root; gunakan volume baru atau perbaiki kepemilikan. |
| `restore.sh` Access denied | Variabel `MYSQL_*` harus sama dengan saat backup. |
| Container admin menunggu tabel | Migrasi Alembic gagal; periksa log API. |

## Catatan Lingkungan

Docker daemon dan MySQL tidak tersedia pada mesin verifikasi proyek ini. Seluruh berkas Compose, Nginx, backup/restore, dan CI sudah disusun, tetapi eksekusi runtime stack produksi harus dilakukan pada mesin dengan Docker aktif. Pengujian backend memakai SQLite sementara; migrasi `0003` yang khusus MySQL perlu diverifikasi pada MySQL sungguhan.
