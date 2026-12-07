import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Latihan Mandiri Pertemuan 12:
// 1. Pencarian email dan total pengeluaran pengguna di dashboard
//    (lihat KegiatanResource/PenggunaResource di tabungku-cloud/admin).
// 2. BulkAction menonaktifkan banyak kategori sekaligus.
// 3. Pesan validasi Bahasa Indonesia (lang:publish).
// 4. Alasan ToggleColumn lebih tepat daripada hapus pengguna ada di docs.
//
// Di Flutter, latihan ini memakai kategori dinamis yang sama.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Kategori - Latihan',
  warnaAwal: Colors.deepOrange,
  prefiks: 'latihan12_',
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
    kategoriDinamis: true,
  ),
);
