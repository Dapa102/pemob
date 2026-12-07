import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Latihan Mandiri Pertemuan 11:
// 1. LinearProgressIndicator tipis saat data dimuat ulang (Beranda/Laporan).
// 2. Optimistic update centang: UI berubah lebih dulu lalu PATCH; bila gagal
//    halaman memuat ulang data server.
// 3. Perbandingan waktu muat Future.wait dijelaskan di docs.
// 4. Pencarian judul memakai parameter q (panel cari di Hari Ini).

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Repository - Latihan',
  warnaAwal: Colors.teal,
  prefiks: 'latihan11_',
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
  ),
);
