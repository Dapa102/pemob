import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Tugas Pertemuan 13:
// - Backend GET /laporan/bulanan dan GET /laporan/ekspor.csv (lihat
//   backend/app/routers/laporan.py);
// - pytest untuk kedua endpoint dan cakupan pytest-cov;
// - Filament: tombol Ekspor CSV sesuai filter aktif;
// - Flutter: kartu Bulan ini dengan progress target harian.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Laporan',
  warnaAwal: Colors.green,
  prefiks: 'tugas13_',
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
    kategoriDinamis: true,
    buktiStruk: true,
    laporanBulanan: true,
  ),
);
