import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Tugas Pertemuan 14 / Proyek Akhir:
// fitur "Pengumuman dari admin" menyentuh tiga lapisan:
// - database: tabel pengumuman + migrasi Alembic 0005;
// - API: GET /pengumuman sesuai rentang tayang (JWT);
// - dashboard: PengumumanResource dengan status Tayang/Terjadwal/Berakhir;
// - Flutter: banner pengumuman di atas ShellPage yang dapat ditutup.
//
// Stack produksi dijalankan dengan docker-compose.prod.yml dan Nginx.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Akhir',
  warnaAwal: Colors.green,
  prefiks: 'tugas14_',
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
    kategoriDinamis: true,
    buktiStruk: true,
    laporanBulanan: true,
    pengumuman: true,
  ),
);
