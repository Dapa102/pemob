import 'package:flutter/foundation.dart';

// Konfigurasi bersama aplikasi TabungKu Pertemuan 10-14.
//
// Alamat API tetap satu sumber dengan Pertemuan 8 agar halaman Status Server
// dan pengaturan alamat API tidak diduplikasi.

export '../../pertemuan8/config/api_config.dart';

/// Sumber data kegiatan.
///
/// Nilai awal dapat ditentukan saat build:
///   flutter run --dart-define=MODE_DATA=lokal
///
/// Pertemuan 10 memakai mode lokal (SQLite) karena integrasi API baru
/// dilakukan pada Pertemuan 11.
const modeDataBawaan = String.fromEnvironment(
  'MODE_DATA',
  defaultValue: 'api',
);

/// Nilai yang dapat diubah saat aplikasi dijalankan (dipakai entry point
/// Pertemuan 10 yang memang masih memakai SQLite).
String modeDataAktif = modeDataBawaan;

/// Menentukan sumber data sebelum aplikasi dijalankan.
void aturModeData(String mode) {
  modeDataAktif = mode == 'lokal' ? 'lokal' : 'api';
}

/// Kunci penyimpanan token. Nilai tidak boleh berubah antarversi agar sesi
/// lama tetap terbaca.
const kunciToken = 'tabungku_access_token';
const kunciRefreshToken = 'tabungku_refresh_token';
const kunciProfil = 'tabungku_profil';

/// Status koneksi terakhir untuk banner offline.
final statusOffline = ValueNotifier<DateTime?>(null);
