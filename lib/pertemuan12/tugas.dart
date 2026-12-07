import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Tugas Pertemuan 12:
// Dashboard Filament berisi widget statistik, grafik donat pengeluaran,
// grafik arus kas 14 hari, serta filter tabel Kegiatan (kategori, pengguna,
// rentang tanggal). Kartu ringkasan bulan di aplikasi disiapkan pada
// Pertemuan 13.
//
// Flutter tetap memakai kategori dinamis dari server.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Admin',
  warnaAwal: Colors.indigo,
  prefiks: 'tugas12_',
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
    kategoriDinamis: true,
  ),
);
