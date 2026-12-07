# Dokumentasi Praktikum Flutter Lanjutan - Pertemuan 13
Upload Foto Bukti Struk dan Pengujian Otomatis

## Informasi Praktikum
- Topik Praktikum: penyimpanan bukti struk, validasi tipe dan ukuran berkas, nama berkas acak, endpoint unggah/hapus, kamera dan galeri di Flutter, pratinjau gambar, foto di Filament, pengujian backend dengan pytest dan cakupan, laporan bulanan, serta ekspor CSV.
- Nama Mahasiswa: Dafa Rafi Nurwansyah
- NIM: 20240801157
- Program Studi: Teknik Informatika
- Prasyarat: Pertemuan 12 (kategori dinamis dan dashboard admin).

---

## 1. Tujuan Pembelajaran
1. Menyimpan path bukti di database dan berkas di volume terpisah.
2. Memvalidasi Content-Type, isi berkas (magic bytes), dan ukuran maksimal.
3. Menyimpan berkas dengan nama acak untuk mencegah tabrakan dan tebakan.
4. Mengambil foto dari kamera/galeri, memperkecil ukuran, lalu mengunggah multipart.
5. Menampilkan pratinjau dan foto di aplikasi maupun dashboard.
6. Menulis test pytest, mengukur cakupan, serta membuat laporan bulanan dan ekspor CSV.

---

## 2. Alat dan Bahan
- Hasil Pertemuan 12.
- Docker Compose berjalan (MySQL, API, admin).
- Paket Flutter: `image_picker`, `http_parser`.
- Paket Python uji: `pytest`, `pytest-cov`, `httpx2`.
- Berkas gambar contoh JPG/PNG/WEBP.

---

## 3. Teori Singkat

### 3.1 Path relatif vs URL lengkap
Database menyimpan path relatif seperti `uploads/abc123.jpg`. URL lengkap dibentuk aplikasi dari `apiUrl.value`. Dengan begitu alamat server dapat berganti (emulator, HP, produksi) tanpa mengubah data lama.

### 3.2 Validasi unggahan
- **Content-Type** dari klien dapat dipalsukan, jadi tidak cukup.
- **Magic bytes** di awal berkas diperiksa: JPEG `FF D8 FF`, PNG `89 50 4E 47`, WEBP `RIFF`.
- **Ukuran** dibatasi 2 MB. Server membaca maksimal satu byte melebihi batas untuk mengetahui berkas terlalu besar tanpa memuat semuanya.
- **Nama berkas** dibuat acak (UUID) dan ekstensi ditentukan server, bukan dari nama klien.

### 3.3 Multipart
`multipart/form-data` mengirim teks dan berkas dalam satu request. Flutter memakai `http.MultipartRequest`; field berkas bernama `berkas` dan `MediaType` diisi sesuai ekstensi.

### 3.4 pytest dan cakupan
`pytest` menjalankan test; `pytest-cov` mengukur baris kode yang dieksekusi. Target modul minimal 85%. `httpx2` dipakai agar tidak muncul peringatan deprecation dari `TestClient`.

### 3.5 CSV
CSV mudah dibuka di spreadsheet, tetapi harus mengikuti aturan kutip untuk judul yang memuat koma/baris baru. Respons memakai `Content-Disposition: attachment` agar browser mengunduh berkas.

---

## 4. Struktur Berkas

```text
lib/tabungku/
├── widgets/
│   ├── bukti_struk.dart          # pemilih foto, pratinjau, unggah, hapus
│   └── kartu_bulanan.dart        # kartu "Bulan ini"
├── pages/
│   ├── form_kegiatan_page.dart   # unggah setelah kegiatan tersimpan
│   ├── laporan_page.dart         # laporan bulanan + ekspor
│   └── beranda_page.dart         # ikon struk pada daftar
├── services/
│   ├── kegiatan_api.dart         # unggahBukti/hapusBukti (multipart)
│   └── laporan_api.dart          # bulanan + eksporCsv
└── models/kegiatan.dart          # bukti + buktiUrl

lib/pertemuan13/
├── pertemuan13.dart
├── latihan.dart
└── tugas.dart

tabungku-cloud/
├── backend/
│   ├── app/bukti.py              # simpan/hapus berkas + validasi
│   ├── app/routers/kegiatan.py   # POST/DELETE /kegiatan/{id}/bukti
│   ├── app/routers/laporan.py    # /laporan/bulanan, /laporan/ekspor.csv
│   └── tests/
│       ├── conftest.py
│       ├── test_bukti.py
│       └── test_laporan.py
└── admin/app/Filament/           # foto bukti + ekspor CSV
```

---

## 5. Penjelasan Implementasi

### Bagian A - Kolom dan penyimpanan bukti
Migrasi `0004_bukti_kegiatan.py` menambahkan kolom `bukti` (string, nullable) pada `kegiatan`. Berkas fisik disimpan di volume `uploads` yang dipasang ke `/data/uploads`. Path relatif dikembalikan ke klien.

### Bagian B - Validasi dan endpoint unggah
`app/bukti.py`:
- menolak format selain JPG/PNG/WEBP dengan **415**;
- menolak berkas > 2 MB dengan **413**;
- memeriksa magic bytes dan menolak isi palsu dengan **415**;
- menyimpan dengan nama UUID + ekstensi yang ditentukan server;
- menyediakan `hapus_bukti()` yang hanya menghapus di dalam folder upload.

Endpoint:
| Method + URL | Fungsi |
| --- | --- |
| `POST /kegiatan/{id}/bukti` | Unggah/ganti bukti milik pengguna |
| `DELETE /kegiatan/{id}/bukti` | Hapus bukti milik pengguna |
| `GET /uploads/<nama>` | Sajikan berkas (nama acak) |

Endpoint memeriksa kepemilikan kegiatan; kegiatan milik pengguna lain dibalas 404.

### Bagian C - Kamera dan galeri di Flutter
`ImagePicker` menawarkan kamera/galeri dengan `maxWidth: 1280` dan `imageQuality: 80` agar foto tidak membengkakkan unggahan. Alur:
1. pilih gambar → tampilkan pratinjau `Image.memory`;
2. tombol Simpan menyimpan kegiatan terlebih dahulu;
3. bila berhasil dan ada foto baru, unggah ke `/kegiatan/{id}/bukti`;
4. bila unggahan gagal, kegiatan tetap tersimpan dan pengguna dapat mencoba lagi;
5. foto lama dapat diganti atau dihapus; pratinjau memakai `Image.network` dengan `buktiUrl`.

`InteractiveViewer` pada layar penuh memungkinkan pengguna memperbesar struk. Ukuran berkas (KB) ditampilkan di bawah pratinjau (latihan 3).

### Bagian D - Foto di dashboard Filament
`KegiatanResource` menampilkan foto dari `API_PUBLIC_URL + '/uploads/...'`. Variabel ini harus berisi alamat yang dapat dibuka **browser admin**, bukan `http://api:8000` yang hanya berlaku di jaringan Docker. Volume `uploads` dipasang read-only ke container admin.

### Bagian E - Pengujian backend
`tests/conftest.py` menyiapkan database SQLite sementara, menimpa dependency database, dan membuat fixture pengguna/kegiatan. Test mencakup:
- unggah valid, format salah (415), isi palsu (415), ukuran terlalu besar (413);
- pengguna lain tidak dapat mengunggah/menghapus bukti (404);
- penggantian bukti menghapus berkas lama;
- laporan harian, rentang, bulanan, dan CSV;
- validasi rentang terbalik dan batas 366 hari;
- pengaturan produksi (docs ditutup, `JWT_SECRET` wajib kuat).

Hasil:

```bash
cd tabungku-cloud/backend
python -m pytest --cov=app --cov-report=term-missing -q
# 35 passed, coverage 97%
ruff check .
# All checks passed
```

---

## 6. Latihan Mandiri
1. **Test multipart Flutter** - `test/pertemuan13_bukti_laporan_test.dart` memverifikasi method, path, header `multipart/form-data`, field `berkas`, nama berkas, dan `Content-Type: image/png` di badan multipart.
2. **Fixture `kegiatan_contoh`** - tersedia di `tests/conftest.py`; dipakai untuk mempersingkat test bukti dan laporan.
3. **Ukuran berkas** - `BuktiStruk` menampilkan ukuran dalam KB sebelum unggah.
4. **Risiko folder `/uploads` publik** - nama acak membuat URL sulit ditebak, tetapi siapa pun yang memiliki URL dapat membuka foto. Untuk privasi penuh, sajikan lewat endpoint ber-JWT yang memeriksa pemilik, gunakan signed URL berumur pendek, atau simpan di object storage privat. Jangan mengandalkan "URL tidak diketahui" sebagai satu-satunya kontrol.

---

## 7. Tugas

### Laporan bulanan
`GET /laporan/bulanan?tahun=&bulan=` membalas:
- `jumlah_kegiatan`, `selesai`, `pemasukan`, `pengeluaran`, `tabungan`;
- `per_kategori` (pengeluaran per kategori, urut terbesar);
- `jumlah_hari` (28–31);
- `hari_target_tercapai` (hari yang sudah lewat dengan tabungan ≥ target pengguna).

Validasi `bulan` 1–12 dan `tahun` 2000–2100.

### Ekspor CSV
`GET /laporan/ekspor.csv?mulai=&sampai=` mengunduh:
```
tanggal,judul,tipe,kategori,nominal,selesai
2026-10-05,Makan,pengeluaran,Makan,15000,tidak
```
Rentang maksimal 366 hari dan dibalas 400 bila terbalik. Header `Content-Disposition: attachment`.

### Filament
Tombol **Ekspor CSV** pada halaman Kegiatan memakai query tabel yang sedang terfilter (`getFilteredSortedTableQuery()`), lalu `response()->streamDownload`. Feature test memakai `assertFileDownloaded()`.

### Flutter
`KartuBulanan` menampilkan total tabungan, pemasukan, pengeluaran, teks "Target harian tercapai X dari Y hari", progress bar, dan rincian per kategori. Bulan dapat diganti lewat pemilih bulan di halaman Laporan.

### Pengujian Flutter
`test/pertemuan13_bukti_laporan_test.dart` mencakup multipart unggah, pesan 415/413, hapus bukti, `jenisGambar`, pembacaan laporan bulanan, dan ekspor CSV.

---

## 8. Pengujian
```bash
flutter test test/pertemuan13_bukti_laporan_test.dart
flutter test                    # 56 passed
flutter analyze

cd tabungku-cloud/admin
php artisan test                # 16 passed, 89 assertions
```

---

## 9. Menjalankan
```bash
cd tabungku-cloud
docker compose up -d --build

# API untuk pytest di dalam container
docker compose exec api pytest -q

# Flutter
flutter run -t lib/pertemuan13/pertemuan13.dart
```

Uji manual:
1. Tambah pengeluaran, pilih foto struk, simpan.
2. Buka kembali kegiatan → foto tampil dan dapat diperbesar.
3. Hapus foto → ikon struk hilang.
4. Buka dashboard → foto terlihat di tabel kegiatan.
5. Jalankan ekspor CSV dari dashboard, dan dari API dengan `curl` memakai token pengguna.

---

## 10. Pertanyaan Refleksi
1. **Mengapa tidak memakai nama berkas klien?** Nama klien dapat mengandung path traversal, karakter berbahaya, atau bentrok. Nama acak dari server juga mencegah penebakan URL.
2. **Mengapa Content-Type saja tidak cukup?** Klien dapat mengirim header palsu. Magic bytes memastikan isi benar-benar gambar.
3. **Kelebihan path relatif?** Alamat server dapat berubah tanpa migrasi data; URL selalu mengikuti konfigurasi `apiUrl`/`API_PUBLIC_URL`.
4. **Mengapa foto diunggah setelah kegiatan tersimpan?** Bukti membutuhkan id kegiatan. Bila unggahan gagal, kegiatan tetap ada dan pengguna dapat mengunggah ulang tanpa kehilangan data.
5. **Bagian yang belum tercakup test?** `SqliteCacheStore` dan komponen UI yang membutuhkan plugin perangkat (kamera/galeri) belum diuji otomatis; keduanya memerlukan integration test pada perangkat/emulator. Cakupan backend 97% menunjukkan hampir seluruh logika server teruji.

---

## 11. Troubleshooting
| Masalah | Solusi |
| --- | --- |
| 413 padahal foto kecil | `image_picker` tanpa `maxWidth` mengirim resolusi penuh; atur `maxWidth`/`imageQuality`. |
| `PermissionError` menulis upload | Volume dibuat pemilik lain; hapus volume lalu buat ulang, atau perbaiki kepemilikan. |
| Gambar tidak tampil di HP | `buktiUrl` masih memakai `localhost`; gunakan `apiUrl.value`. |
| Gambar tidak tampil di Filament | `API_PUBLIC_URL` harus dapat dibuka browser admin. |
| iOS crash membuka kamera | Tambahkan `NSCameraUsageDescription` di `Info.plist`. |
| pytest `no such table` | Impor `app.main` di `conftest.py` agar semua model terdaftar sebelum `create_all`. |
| pytest memakai MySQL sungguhan | Set `DATABASE_URL` sebelum mengimpor aplikasi. |
| `StarletteDeprecationWarning` | Gunakan `httpx2` di `requirements-dev.txt`. |

---

## 12. Catatan Keterbatasan Lingkungan
Docker/MySQL tidak tersedia pada mesin ini, sehingga unggah berkas dan tampilan Filament tidak diuji runtime. Test backend memakai SQLite sementara dan tetap memvalidasi logika unggah (isi, tipe, ukuran) serta laporan. Pengujian kamera/galeri memerlukan emulator atau perangkat fisik.

---

## 13. Referensi
- FastAPI Request Files: <https://fastapi.tiangolo.com/tutorial/request-files/>
- FastAPI Testing: <https://fastapi.tiangolo.com/tutorial/testing/>
- OWASP File Upload Cheat Sheet
- `image_picker`: <https://pub.dev/packages/image_picker>
- pytest: <https://docs.pytest.org>
