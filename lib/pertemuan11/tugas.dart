import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Tugas Pertemuan 11:
// (a) target harian tersimpan di server lewat PATCH /users/me. Slider di
//     Pengaturan menyimpan ke server dan mengembalikan nilai bila gagal.
// (b) mode offline network-first: CacheClient + CacheStore, banner offline,
//     cache per pengguna, dan cache dihapus saat keluar.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Offline',
  warnaAwal: Colors.green,
  prefiks: 'tugas11_',
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
  ),
);
