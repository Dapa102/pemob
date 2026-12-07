# Dokumentasi Praktikum Flutter Lanjutan - Pertemuan 11
Integrasi Flutter dengan API dan Repository Pattern

## Informasi Praktikum
- Topik Praktikum: kontrak repository, dua implementasi sumber data (SQLite dan API), penanganan galat yang dapat dipakai ulang, `Future.wait`, pull-to-refresh, form yang tetap terbuka saat gagal, widget test dengan repository palsu, target harian di server, dan cache offline network-first.
- Nama Mahasiswa: Dafa Rafi Nurwansyah
- NIM: 20240801157
- Program Studi: Teknik Informatika
- Prasyarat: Pertemuan 10 (autentikasi JWT dan isolasi data).

---

## 1. Tujuan Pembelajaran
1. Memisahkan UI dari sumber data melalui kontrak `KegiatanRepository`.
2. Menyediakan dua implementasi: SQLite (lokal) dan API (server).
3. Menangani galat jaringan secara konsisten dan menyediakan tombol coba lagi.
4. Memuat beberapa permintaan sekaligus dengan `Future.wait`.
5. Menguji widget dengan repository palsu tanpa server.
6. Menyimpan target harian di akun dan menyediakan mode offline sederhana.

---

## 2. Alat dan Bahan
- Hasil Pertemuan 10.
- Backend dan MySQL berjalan, atau mode `MODE_DATA=lokal` untuk demo tanpa server.
- Paket Flutter: `http`, `sqflite`, `path`.
- Flutter SDK stabil dan Dart 3.

---

## 3. Teori Singkat

### 3.1 Repository pattern
UI tidak boleh tahu apakah data berasal dari SQLite atau HTTP. UI hanya memanggil metode pada antarmuka:

```dart
abstract class KegiatanRepository {
  Future<List<Kegiatan>> pada(String tanggal);
  Future<Ringkasan> ringkasan(String tanggal);
  Future<Kegiatan> tambah(Kegiatan k);
  // ...
}
```

Dengan begitu sumber data dapat ditukar tanpa mengubah halaman. Ketika backend berganti (misalnya Firebase), hanya implementasi API yang berubah.

### 3.2 `versiData`
`versiData` adalah `ValueNotifier<int>` yang naik setiap kali data berhasil diubah. Halaman mendengarkan notifier ini lalu memuat ulang. Notifier dinaikkan **setelah** request berhasil agar UI tidak menampilkan perubahan yang sebenarnya gagal.

### 3.3 `Future.wait`
Tiga permintaan laporan (harian, rentang, bulanan) dijalankan bersamaan. Waktu muat menjadi waktu permintaan terlama, bukan jumlah ketiganya. Hasilnya harus di-cast satu per satu karena bertipe `List<Object>`.

### 3.4 Network first
Saat online, respons GET 200 disimpan ke cache. Saat jaringan gagal, isi cache dikembalikan sebagai respons 200 dan banner memberi tahu waktu pembaruan terakhir. Data bisa usang; pengguna mengetahuinya dari banner dan dapat menarik untuk menyegarkan.

---

## 4. Struktur Berkas

```text
lib/tabungku/
├── data/
│   ├── kegiatan_repository.dart   # kontrak + ApiKegiatanRepository + SqliteKegiatanRepository
│   ├── cache_client.dart          # CacheClient (network first)
│   ├── cache_store.dart           # SqliteCacheStore + MemoryCacheStore
│   └── db_helper.dart             # SQLite Pertemuan 7 yang disesuaikan
├── services/
│   ├── kegiatan_api.dart
│   ├── laporan_api.dart
│   └── api_exception.dart
├── pages/
│   ├── beranda_page.dart          # Future.wait, pencarian, progress tipis
│   ├── laporan_page.dart          # Future.wait, pull-to-refresh
│   └── form_kegiatan_page.dart    # tetap terbuka saat gagal
└── widgets/
    ├── galat_view.dart            # komponen galat + coba lagi
    └── banner_offline.dart

lib/pertemuan11/
├── pertemuan11.dart               # mode api
├── latihan.dart
└── tugas.dart

test/pertemuan11_repository_cache_test.dart
```

---

## 5. Penjelasan Implementasi

### Bagian A - Kontrak repository
`KegiatanRepository` mendefinisikan operasi baca/tulis, laporan harian/rentang/bulanan, pencarian, kategori, serta unggah/hapus bukti. Halaman hanya bergantung pada antarmuka ini.

### Bagian B - Dua implementasi
- `ApiKegiatanRepository` memakai `KegiatanApi` dan `LaporanApi`, lalu menaikkan `versiData` setelah operasi tulis berhasil.
- `SqliteKegiatanRepository` membungkus `DbHelper` Pertemuan 7 dengan model baru (`kategori_id`, `bukti`). Operasi yang tidak didukung mode lokal (unggah bukti) melempar `ApiException` dengan pesan yang jelas.

Mode dipilih oleh entry point melalui `aturModeData('lokal'|'api')`; `aturUlangRepo()` memastikan repository dibuat ulang saat mode berubah.

### Bagian C - Komponen galat
`GalatView` menampilkan ikon, pesan, dan tombol "Coba lagi". `ApiException` membawa kode HTTP dan pesan dari server sehingga UI dapat menampilkan sebab yang sebenarnya (misalnya 422 validasi atau 401 sesi berakhir).

### Bagian D - Pull-to-refresh dan progress
`RefreshIndicator` dipasang pada daftar dengan `AlwaysScrollableScrollPhysics`. `LinearProgressIndicator(minHeight: 2)` hanya tampil saat memuat ulang, bukan saat pemuatan pertama.

### Bagian E - Halaman laporan dan form
- `LaporanPage` menjalankan laporan harian, rentang 7 hari, dan (bila aktif) laporan bulanan dengan `Future.wait`.
- `FormKegiatanPage` menangkap galat, menampilkan `SnackBar`, dan **tidak** menutup halaman saat penyimpanan gagal. Tombol simpan dinonaktifkan selama proses agar tidak terkirim dua kali.
- Centang kegiatan memakai optimistic update: UI berubah lebih dulu, lalu PATCH; bila gagal data dimuat ulang dari server.

### Bagian F - Widget test dengan repository palsu
Repository dapat diganti melalui setter `repo`. Test memakai implementasi palsu untuk memverifikasi jumlah pemanggilan dan kenaikan `versiData` tanpa server. `test/pertemuan11_repository_cache_test.dart` juga menguji `ApiKegiatanRepository` dengan `MockClient`.

---

## 6. Latihan Mandiri
1. **LinearProgressIndicator tipis** - sudah ada di `BerandaPage` dan `LaporanPage`, hanya muncul saat data dimuat ulang.
2. **Optimistic update centang** - `KegiatanTile` mengubah tampilan lebih dulu, mengirim PATCH, dan memuat ulang bila gagal.
3. **Perbandingan `Future.wait`** - tiga request laporan dijalankan bersamaan. Dengan latensi masing-masing 200–400 ms, waktu total mendekati request terlama (sekitar 0,4 detik) alih-alih jumlah ketiganya (sekitar 1 detik). Angka pasti bergantung jaringan.
4. **Pencarian judul** - panel pencarian di "Hari Ini" mengirim parameter `q` ke `GET /kegiatan`, bukan memfilter seluruh data di HP.

---

## 7. Tugas

### (a) Target harian di server
- Backend: `PATCH /users/me` menerima `nama` dan `target_harian` opsional; target dibatasi 0–10.000.000.
- Flutter: `AuthApi.ubahTarget()` memanggil endpoint, memperbarui `pengguna.value`, dan menyimpan profil terbaru. Slider di Pengaturan menyimpan ke server; bila gagal, nilai dikembalikan dan SnackBar ditampilkan.
- `targetHarian` selalu mengikuti `pengguna.value.targetHarian`, sehingga konsisten di semua perangkat.

### (b) Cache offline network-first
- `CacheStore` menyimpan `kunci`, `isi`, dan `waktu`; implementasi SQLite memakai berkas `tabungku_cache.db`, implementasi memori dipakai untuk test.
- `CacheClient` membungkus `ApiClient`:
  - GET 200 → simpan respons, kosongkan `statusOffline`;
  - jaringan gagal/timeout + ada cache → kembalikan cache sebagai 200 dan isi `statusOffline`;
  - jaringan gagal + tidak ada cache → lempar galat;
  - selain GET tidak di-cache.
- Kunci cache memuat **id pengguna + URL** sehingga data dua akun di satu HP tidak tertukar.
- `BannerOffline` menampilkan "Offline: menampilkan data tersimpan (terakhir diperbarui pukul HH:mm)".
- `hapusSesi()` memanggil `bersihkanCache` sehingga cache dihapus saat keluar.

### Pengujian yang disediakan
`test/pertemuan11_repository_cache_test.dart` mencakup:
- respons online disimpan lalu dipakai saat offline;
- cache dipisah per pengguna;
- hanya GET 200 yang disimpan;
- `tambah` menaikkan `versiData`;
- pencarian kategori difilter di klien;
- mode lokal menolak unggah bukti.

---

## 8. Pengujian
```bash
flutter test test/pertemuan11_repository_cache_test.dart
flutter test
flutter analyze
```

Hasil: seluruh test Flutter **56 passed**; analyzer tidak melaporkan error/warning (hanya info deprecation `package:flutter/material.dart` dari Flutter 3.50).

---

## 9. Menjalankan
```bash
# Mode API (default)
flutter run -t lib/pertemuan11/pertemuan11.dart

# Mode lokal tanpa server
flutter run -t lib/pertemuan11/pertemuan11.dart --dart-define=MODE_DATA=lokal
```

Variasi: `lib/pertemuan11/latihan.dart` dan `lib/pertemuan11/tugas.dart`.

Untuk mencoba mode offline: jalankan aplikasi, buka data, lalu `docker compose stop api`; banner offline akan muncul saat data dimuat ulang.

---

## 10. Pertanyaan Refleksi
1. **Bagian kode yang berubah bila backend diganti?** Hanya implementasi repository/layanan API (`ApiKegiatanRepository`, `KegiatanApi`, `AuthApi`). UI, model, dan state tidak berubah.
2. **Mengapa `versiData` dinaikkan setelah berhasil?** Agar UI tidak memuat ulang berdasarkan perubahan yang sebenarnya ditolak server; mencegah tampilan "berhasil" palsu.
3. **Risiko tombol Simpan ditekan dua kali?** Terjadi dua request tulis, berpotensi data ganda atau saldo dobel. Solusinya menonaktifkan tombol selama proses dan mencegah form tertutup sebelum respons.
4. **Kapan data network-first bisa usang?** Saat perangkat offline dan cache masih dipakai. Pengguna diberi tahu lewat banner berisi waktu pembaruan terakhir.
5. **Mengapa cache dihapus saat keluar?** Agar akun berikutnya di perangkat yang sama tidak melihat data akun sebelumnya (kebocoran privasi).

---

## 11. Troubleshooting
| Masalah | Solusi |
| --- | --- |
| Data tidak muncul setelah login | Periksa header Authorization dan filter tanggal hari ini sesuai zona waktu HP. |
| `type 'List<Object>' is not a subtype` | Cast setiap elemen hasil `Future.wait`, misalnya `hasil[0] as List<Kegiatan>`. |
| `RefreshIndicator` tidak bisa ditarik | Tambahkan `AlwaysScrollableScrollPhysics`. |
| Halaman tidak memuat ulang | Pastikan repository menaikkan `versiData` dan halaman `addListener` di `initState`. |
| Test menemukan 2 widget dengan teks sama | Batasi pencarian dengan `find.descendant`. |
| `setState() called after dispose()` | Periksa `mounted` setelah setiap `await`. |
| Cache akun tertukar | Pastikan kunci cache memuat id pengguna. |

---

## 12. Catatan Keterbatasan Lingkungan
Pengujian cache memakai `MemoryCacheStore`; `SqliteCacheStore` membutuhkan plugin perangkat dan tidak dijalankan di unit test. Docker/MySQL juga tidak tersedia pada mesin ini, sehingga verifikasi end-to-end dengan server tidak dilakukan di sini.

---

## 13. Referensi
- Arsitektur aplikasi Flutter: <https://docs.flutter.dev/app-architecture>
- Pengujian widget: <https://docs.flutter.dev/cookbook/testing/widget/introduction>
- Offline-first: <https://docs.flutter.dev/app-architecture/design-patterns/offline-first>
- Modul Pertemuan 4 (`FutureBuilder`) dan Pertemuan 7 (`versiData`).
