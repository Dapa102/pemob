# Dokumentasi Praktikum Flutter Lanjutan

Kumpulan dokumentasi praktikum per pertemuan. Setiap dokumentasi memuat tujuan pembelajaran, teori singkat, struktur berkas, penjelasan kode, penyelesaian latihan dan tugas, tabel pengujian, jawaban refleksi, panduan menjalankan, serta troubleshooting.

| Pertemuan | Topik | Dokumentasi |
| :---: | --- | --- |
| 1 | Pengenalan Flutter, Instalasi, dan Pembuatan Aplikasi Pertama | [`lib/pertemuan1/docs/README.md`](../lib/pertemuan1/docs/README.md) |
| 2 | Tata Letak, ListView, dan Navigasi Antar Halaman | [`lib/pertemuan2/docs/README.md`](../lib/pertemuan2/docs/README.md) |
| 3 | Formulir, Validasi Masukan, dan Manajemen State dengan Provider | [`lib/pertemuan3/docs/README.md`](../lib/pertemuan3/docs/README.md) |
| 4 | Mengambil Data dari REST API (HTTP, Async, FutureBuilder) | [`lib/pertemuan4/docs/README.md`](../lib/pertemuan4/docs/README.md) |
| 5 | Penyimpanan Lokal (SharedPreferences dan SQLite) | [`lib/pertemuan5/docs/README.md`](../lib/pertemuan5/docs/README.md) |
| 6 | Tema, Routing dan Navigasi, serta Animasi | [`lib/pertemuan6/docs/README.md`](../lib/pertemuan6/docs/README.md) |
| 7 | Mini Proyek Terpadu — TabungKu (To-Do List + Manajemen Keuangan) | [`lib/pertemuan7/docs/README.md`](../lib/pertemuan7/docs/README.md) |
| 8 | Docker Compose dan Kerangka Backend TabungKu Cloud | [`lib/pertemuan8/docs/README.md`](../lib/pertemuan8/docs/README.md) |
| 9 | REST API CRUD dengan FastAPI, SQLAlchemy, dan Alembic | [`lib/pertemuan9/docs/README.md`](../lib/pertemuan9/docs/README.md) |
| 10 | Autentikasi JWT dan Data per Pengguna | [`lib/pertemuan10/docs/README.md`](../lib/pertemuan10/docs/README.md) |
| 11 | Integrasi Flutter dengan API dan Repository Pattern | [`lib/pertemuan11/docs/README.md`](../lib/pertemuan11/docs/README.md) |
| 12 | Dashboard Admin dengan Laravel dan Filament | [`lib/pertemuan12/docs/README.md`](../lib/pertemuan12/docs/README.md) |
| 13 | Upload Foto Bukti Struk dan Pengujian Otomatis | [`lib/pertemuan13/docs/README.md`](../lib/pertemuan13/docs/README.md) |
| 14 | Hardening, Deploy dengan Nginx, dan Proyek Akhir | [`lib/pertemuan14/docs/README.md`](../lib/pertemuan14/docs/README.md) |

## Dokumentasi Backend

Backend TabungKu Cloud untuk Pertemuan 8–14 berada di folder [`tabungku-cloud/`](../tabungku-cloud/). Penjelasan arsitektur, perintah Docker Compose, endpoint, migrasi Alembic, akun demo, hasil pengujian, dan instruksi produksi tersedia di [`tabungku-cloud/README.md`](../tabungku-cloud/README.md).

Sejak Pertemuan 10, seluruh pertemuan memakai satu basis kode aplikasi di `lib/tabungku/`. Setiap entry point memilih mode data dan fitur yang sesuai:

| Pertemuan | Entry point | Mode | Fitur utama |
| :---: | --- | --- | --- |
| 10 | `lib/pertemuan10/pertemuan10.dart` | SQLite | JWT, login/register, sesi aman |
| 11 | `lib/pertemuan11/pertemuan11.dart` | API | Repository, cache offline, target di server |
| 12 | `lib/pertemuan12/pertemuan12.dart` | API | Kategori dinamis, dashboard Filament |
| 13 | `lib/pertemuan13/pertemuan13.dart` | API | Bukti struk, laporan bulanan, CSV |
| 14 | `lib/pertemuan14/pertemuan14.dart` | API | Pengumuman admin, hardening, produksi |

Setiap pertemuan juga menyediakan `latihan.dart` dan `tugas.dart`.

## Menjalankan Aplikasi per Pertemuan

Dari root proyek Flutter:

```bash
flutter pub get

# Pertemuan 7 — aplikasi TabungKu (SQLite)
flutter run -t lib/pertemuan7/pertemuan7.dart

# Pertemuan 8 — status dan info server
flutter run -t lib/pertemuan8/pertemuan8.dart

# Pertemuan 9 — demo CRUD dan laporan API
flutter run -t lib/pertemuan9/pertemuan9.dart

# Pertemuan 10 — JWT dan data per pengguna (data SQLite)
flutter run -t lib/pertemuan10/pertemuan10.dart

# Pertemuan 11 — repository pattern dan cache offline
flutter run -t lib/pertemuan11/pertemuan11.dart

# Pertemuan 12 — kategori dinamis dan dashboard admin
flutter run -t lib/pertemuan12/pertemuan12.dart

# Pertemuan 13 — bukti struk dan laporan bulanan
flutter run -t lib/pertemuan13/pertemuan13.dart

# Pertemuan 14 — pengumuman admin dan aplikasi akhir
flutter run -t lib/pertemuan14/pertemuan14.dart
```

Pemeriksaan umum:

```bash
flutter analyze
flutter test
```

Backend dan dashboard dijalankan dari `tabungku-cloud/`:

```bash
cd tabungku-cloud
cp .env.example .env
docker compose up -d --build

# API        : http://localhost:8000
# Dashboard  : http://localhost:8080/admin
# Adminer    : http://localhost:8081
# Produksi   : docker compose -f docker-compose.prod.yml up -d --build
```

Data demo: `cd tabungku-cloud/backend && python scripts/seed_demo.py` (3 akun, 31 hari kegiatan).
