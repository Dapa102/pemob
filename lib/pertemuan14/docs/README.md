# Dokumentasi Praktikum Flutter Lanjutan - Pertemuan 14
Hardening, Deploy dengan Nginx, dan Proyek Akhir

## Informasi Praktikum
- Topik Praktikum: konfigurasi FastAPI untuk produksi, Laravel di belakang proxy, Nginx sebagai satu pintu masuk, `docker-compose.prod.yml`, daftar periksa keamanan, backup/restore, CI GitHub Actions, rilis Flutter, dan proyek akhir "Pengumuman dari admin".
- Nama Mahasiswa: Dafa Rafi Nurwansyah
- NIM: 20240801157
- Program Studi: Teknik Informatika
- Prasyarat: Pertemuan 13 (bukti struk, laporan bulanan, ekspor CSV).

---

## 1. Tujuan Pembelajaran
1. Menutup dokumentasi API dan mewajibkan `JWT_SECRET` kuat di produksi.
2. Menjalankan Laravel di belakang proxy dengan konfigurasi `trustProxies` yang benar.
3. Menyusun Nginx: routing `/api`, dashboard, limit login, header keamanan, dan batas unggahan.
4. Menyusun `docker-compose.prod.yml` tanpa membuka MySQL ke host.
5. Melakukan backup dan restore database serta foto.
6. Menjalankan CI untuk backend, Flutter, admin, dan image Docker.
7. Menyelesaikan proyek akhir yang menyentuh database, API, dashboard, dan aplikasi.

---

## 2. Alat dan Bahan
- Hasil Pertemuan 13.
- Docker Engine/Desktop + Compose V2.
- Domain/IP server (opsional untuk uji lokal).
- Akun GitHub untuk Actions.
- Flutter SDK untuk `flutter build apk --release`.

---

## 3. Teori Singkat

### 3.1 Satu pintu masuk
Di produksi hanya Nginx yang membuka port ke host (biasanya 80/443). API, admin, dan MySQL berada di jaringan internal Docker. MySQL **tidak** memiliki `ports:` sehingga tidak dapat dihubungi langsung dari internet.

### 3.2 Reverse proxy
Nginx meneruskan:
- `/api/...` → `api:8000` (awalan `/api` dibuang);
- `/` → `admin:8080`.

Header `Host $http_host`, `X-Forwarded-For`, dan `X-Forwarded-Proto` diteruskan. Laravel harus mempercayai proxy agar URL aset dan redirect memakai alamat publik, bukan `http://admin:8080`.

### 3.3 Hardening
- `APP_ENV=production` menutup `/docs` dan `/openapi.json`.
- `JWT_SECRET` minimal 32 karakter; nilai bawaan ditolak.
- Container API berjalan sebagai pengguna non-root `app`.
- Tidak ada bind mount kode di produksi.
- `server_tokens off`, `X-Content-Type-Options`, `X-Frame-Options`, dan `Referrer-Policy`.
- `client_max_body_size 3m` sedikit di atas batas foto 2 MB agar pesan galat tetap berasal dari FastAPI.
- `limit_req` 5 percobaan login per menit per IP.

### 3.4 Backup 3-2-1
Backup harus disimpan di lokasi berbeda dari server. Backup yang hanya ada di server yang sama akan hilang bila server mati total.

---

## 4. Struktur Berkas

```text
tabungku-cloud/
├── .env.example
├── docker-compose.yml            # pengembangan (port terbuka untuk debugging)
├── docker-compose.prod.yml       # produksi (hanya Nginx terbuka)
├── nginx/default.conf
├── scripts/
│   ├── backup.sh
│   └── restore.sh
├── backend/
│   ├── Dockerfile                # multi-stage, INSTALL_DEV, user app
│   ├── start.sh                  # alembic upgrade + uvicorn/gunicorn
│   └── app/main.py               # docs ditutup saat produksi
├── admin/
│   ├── Dockerfile
│   └── docker/start.sh
└── ...

.github/workflows/ci.yml          # backend, Flutter, admin, Docker

lib/tabungku/
├── services/pengumuman_api.dart
├── models/pengumuman.dart
└── pages/shell_page.dart         # banner pengumuman

lib/pertemuan14/
├── pertemuan14.dart
├── latihan.dart
└── tugas.dart
```

---

## 5. Penjelasan Implementasi

### Bagian A - FastAPI untuk produksi
- `docs_url`, `redoc_url`, dan `openapi_url` bernilai `None` bila `APP_ENV=production`.
- `Settings.cek_produksi()` menolak `JWT_SECRET` bawaan atau kurang dari 32 karakter.
- `UPLOAD_DIR` diarahkan ke volume; folder dibuat saat start.
- `CORS_ORIGINS` hanya diisi bila Flutter Web memanggil API.
- `start.sh` menjalankan `alembic upgrade head` sebelum server; jumlah worker diatur `API_WORKERS`.

### Bagian B - Laravel di belakang proxy
`bootstrap/app.php` memanggil `trustProxies(at: '*')` (dapat dipersempit ke IP proxy). `APP_URL` memakai `PUBLIC_URL`, dan `API_PUBLIC_URL` dipakai untuk menampilkan foto. Session/cache memakai database agar tidak bergantung pada berkas lokal.

### Bagian C - Nginx
`nginx/default.conf`:
```nginx
limit_req_zone $binary_remote_addr zone=login:10m rate=5r/m;

location = /api/auth/login { limit_req zone=login burst=3 nodelay; proxy_pass http://api:8000/auth/login; }
location /api/ { proxy_pass http://api:8000/; }
location / { proxy_pass http://admin:8080; }
```

`$http_host` dipakai agar port tetap terbawa saat diuji di `localhost:8088`.

### Bagian D - `docker-compose.prod.yml`
| Layanan | Port ke host | Catatan |
| --- | --- | --- |
| nginx | `${HTTP_PORT:-80}:80` | satu-satunya pintu masuk |
| api | tidak ada | `user: app`, `APP_ENV=production`, healthcheck |
| admin | tidak ada | `APP_ENV=production`, `APP_DEBUG=false` |
| mysql | tidak ada | hanya jaringan internal, healthcheck TCP |

Semua layanan memakai `restart: always` dan `depends_on` dengan kondisi `service_healthy`. Volume `uploads` dipasang ke API (tulis) dan admin (read-only).

### Bagian E - Daftar periksa keamanan
- [x] `APP_ENV=production` dan debug mati.
- [x] `JWT_SECRET` kuat dan unik.
- [x] MySQL tidak membuka port.
- [x] Dokumentasi API ditutup.
- [x] API berjalan non-root.
- [x] Header keamanan dan `server_tokens off`.
- [x] Limit percobaan login.
- [x] Batas ukuran unggahan.
- [x] Tidak ada bind mount kode di produksi.
- [x] `.env`, `backups/`, dan berkas rahasia tidak di-commit.

### Bagian F - Backup dan restore
`scripts/backup.sh`:
```bash
sh scripts/backup.sh docker-compose.prod.yml
```
Menghasilkan `backups/db-<waktu>.sql.gz` (mysqldump `--single-transaction`) dan `backups/uploads-<waktu>.tar.gz`.

`scripts/restore.sh`:
```bash
sh scripts/restore.sh 20261006-175155 docker-compose.prod.yml
```
Memulihkan database lalu foto. Variabel `MYSQL_*` harus sama dengan saat backup dibuat.

### Bagian G - CI
`.github/workflows/ci.yml` memiliki empat job:
1. **backend** - `ruff check` dan `pytest --cov --cov-fail-under=85`.
2. **mobile** - `flutter pub get`, `flutter analyze`, `flutter test`.
3. **admin** - `composer install`, `php artisan key:generate`, `php artisan test`.
4. **docker** - build image API (`INSTALL_DEV=false`) dan admin (`COMPOSER_NO_DEV=1`) untuk memastikan Dockerfile produksi valid.

### Bagian H - Rilis Flutter
```bash
flutter build apk --release \
  --dart-define=API_URL=http://192.168.1.10/api
```
Alamat API tidak ditanam di kode; nilai `--dart-define` dibaca `app_config.dart`. Untuk HTTPS, tidak perlu cleartext exception. Untuk HTTP di Android, atur `usesCleartextTraffic` hanya selama pengujian.

### Bagian I - Uji end-to-end
1. `docker compose -f docker-compose.prod.yml up -d --build`.
2. Buka dashboard dari `PUBLIC_URL`, login admin.
3. Jalankan aplikasi rilis, login pengguna.
4. Admin membuat pengumuman → banner muncul di aplikasi.
5. Admin menonaktifkan kategori → kategori hilang dari form baru, tetapi kegiatan lama tetap menampilkan nama kategori.
6. Jalankan backup, hapus data uji, restore, lalu buktikan data kembali.
7. Jalankan pytest dan feature test admin.

---

## 6. Latihan Mandiri
1. **Bandingkan port** - compose pengembangan membuka 8000 (API), 3307 (MySQL), 8080 (admin), 8081 (Adminer). Compose produksi hanya membuka `HTTP_PORT` (80). Port internal tidak dapat diakses dari host.
2. **Uji rate limit** - kirim lebih dari 5 login per menit dari IP yang sama; Nginx membalas **429**. Kelemahan NAT kampus: banyak mahasiswa berbagi satu IP publik sehingga kuota 5/menit terpakai bersama dan pengguna sah dapat ikut terblokir. Solusi produksi: naikkan batas, gunakan kunci per akun/email, atau taruh di aplikasi (per akun) selain per IP.
3. **Backup/restore** - jalankan `backup.sh`, catat waktu, ubah/hapus satu data, lalu `restore.sh`. Data dan foto harus kembali. Pada mesin ini langkah runtime tidak dapat dijalankan karena Docker tidak tersedia; prosedur dan skrip sudah disediakan.
4. **Tiga keputusan desain yang memudahkan deploy:**
   - alamat API dari `--dart-define`/halaman Pengaturan, bukan hardcode;
   - path relatif untuk foto, sehingga URL mengikuti alamat server;
   - satu sumber skema (Alembic) dan satu pintu masuk Nginx, sehingga konfigurasi tidak terduplikasi.
5. **Hambatan saat pengguna naik 100x** - koneksi database dan query laporan agregasi menjadi hambatan pertama, disusul penyimpanan foto dan bandwidth. Solusi: indeks yang tepat, caching, read replica, object storage + CDN, pembatasan request, dan pemantauan.

---

## 7. Proyek Akhir - Pengumuman dari Admin
Fitur ini menyentuh empat lapisan.

### Database
Migrasi `0005_pengumuman.py` membuat tabel `pengumuman` (`judul`, `isi`, `mulai`, `selesai`, timestamps) beserta indeks rentang tanggal.

### API
`GET /pengumuman` dilindungi JWT dan hanya mengembalikan pengumuman yang aktif hari ini (`mulai <= hari ini <= selesai`), diurutkan dari yang terbaru.

### Dashboard
`PengumumanResource` menyediakan CRUD, validasi `selesai >= mulai`, badge status:
- **Tayang** - rentang mencakup hari ini;
- **Terjadwal** - `mulai` di masa depan;
- **Berakhir** - `selesai` sudah lewat.

Filter status memakai `whereDate` agar konsisten dengan zona waktu aplikasi.

### Flutter
`PengumumanApi.daftar()` membaca pengumuman. `ShellPage` menampilkan banner di atas konten dengan judul, isi, dan tombol tutup. Galat server tidak memutus aplikasi; banner hanya tidak ditampilkan.

### Pengujian
- Backend: `tests/test_pengumuman.py` menguji hanya pengumuman aktif yang dikembalikan dan endpoint wajib token (401 tanpa token).
- Flutter: `test/pertemuan14_pengumuman_test.dart` menguji parsing, daftar kosong, galat server, dan saklar fitur.
- Admin: `tests/Feature/PengumumanTest.php` menguji pembuatan, validasi tanggal, status, filter, ubah, dan hapus.

---

## 8. Pengujian dan Hasil
```bash
# Backend
cd tabungku-cloud/backend
python -m pytest --cov=app --cov-report=term-missing -q
# 35 passed, coverage 97%
ruff check .
# All checks passed

# Admin
cd ../admin
php artisan test
# 16 passed, 89 assertions

# Flutter
cd ../..
flutter test
# 56 passed
flutter analyze
# tidak ada error/warning; hanya info deprecation material.dart
```

Pemeriksaan compose tanpa daemon:
```bash
cd tabungku-cloud
docker compose -f docker-compose.prod.yml config
```
Perintah ini memvalidasi sintaks dan interpolasi variabel tanpa menjalankan container.

---

## 9. Menjalankan Produksi
```bash
cd tabungku-cloud
cp .env.example .env
# Ganti JWT_SECRET (>= 32 karakter), ADMIN_APP_KEY, password MySQL,
# PUBLIC_URL, dan kredensial admin.

docker compose -f docker-compose.prod.yml up -d --build
docker compose -f docker-compose.prod.yml ps
```

Akses:
- Dashboard: `${PUBLIC_URL}` (Nginx → admin).
- API: `${PUBLIC_URL}/api/...`.
- Swagger tidak tersedia di produksi (sesuai hardening).

---

## 10. Pertanyaan Refleksi
1. **Mengapa MySQL tidak boleh membuka port ke internet?** Database tidak memiliki perlindungan yang memadai untuk paparan publik dan menjadi target utama. Cukup API/admin yang mengaksesnya lewat jaringan internal Docker.
2. **Kelemahan rate limit per IP di jaringan kampus?** Banyak pengguna berbagi satu IP publik (NAT), sehingga satu penyerang dapat menghabiskan kuota dan memblokir pengguna sah. Perlu limit per akun/email atau batas lebih tinggi.
3. **Bila server mati dan backup hanya di server itu?** Backup ikut hilang. Harus ada salinan off-site dan uji restore berkala.
4. **Tiga keputusan desain yang memudahkan deploy?** Lihat Latihan 4: konfigurasi alamat API, path relatif foto, dan satu sumber migrasi/satu pintu masuk.
5. **Hambatan pertama saat pengguna naik 100x?** Database (koneksi + query laporan) dan penyimpanan/bandwidth foto. Mitigasi: indeks, caching, replica, object storage, CDN, dan observabilitas.

---

## 11. Troubleshooting
| Masalah | Solusi |
| --- | --- |
| Dashboard tanpa CSS / tombol tidak bereaksi | Pastikan `Host $http_host` dan `trustProxies` benar. |
| `/api/docs` masih terbuka | `APP_ENV=production` belum sampai ke container API. |
| `dependency failed to start ... unhealthy` | MySQL belum siap; healthcheck harus memakai TCP `-h 127.0.0.1`. |
| 502 sesaat setelah `up` | Tunggu healthcheck API/admin selesai. |
| `PermissionError` unggah di produksi | Volume lama dibuat root; gunakan volume baru atau perbaiki kepemilikan. |
| Login admin produksi ditolak | Admin dibuat saat pertama kali dari `ADMIN_EMAIL`/`ADMIN_PASSWORD`; mengubah `.env` setelahnya tidak mengganti password. |
| Aplikasi rilis tidak tersambung | Periksa `--dart-define=API_URL=.../api` dan izin cleartext/HTTPS. |
| `restore.sh` gagal `Access denied` | Variabel `MYSQL_*` harus sama dengan saat backup. |

---

## 12. Catatan Keterbatasan Lingkungan
Docker daemon dan MySQL tidak tersedia pada mesin verifikasi ini. Akibatnya:
- stack produksi, Nginx, backup/restore, dan dashboard belum diuji runtime;
- migrasi `0003` yang memakai `UPDATE ... JOIN` khusus MySQL belum diuji runtime;
- feature test admin memakai skema SQLite sementara.

Yang sudah diverifikasi: 35 test backend (97% coverage), `ruff` bersih, 16 feature test admin, 56 test Flutter, dan `flutter analyze` tanpa error/warning. Berkas Compose/Nginx/CI disusun agar dapat dijalankan pada mesin dengan Docker aktif.

---

## 13. Referensi
- Docker Compose di produksi: <https://docs.docker.com/compose/how-tos/production>
- Nginx `limit_req` dan `proxy_pass`: <https://nginx.org/en/docs>
- FastAPI Behind a Proxy: <https://fastapi.tiangolo.com/advanced/behind-a-proxy/>
- Laravel Trusting Proxies: <https://laravel.com/docs/requests#configuring-trusted-proxies>
- OWASP Top 10: <https://owasp.org/Top10>
- GitHub Actions: <https://docs.github.com/actions>
- Flutter integration test: <https://docs.flutter.dev/testing/integration-tests>
