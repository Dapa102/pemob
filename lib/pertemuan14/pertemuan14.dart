import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Pertemuan 14: Hardening, Deploy dengan Nginx, dan Proyek Akhir.
//
// Aplikasi rilis diarahkan ke server produksi tanpa mengubah kode:
//   flutter build apk --release \
//     --dart-define=API_URL=http://192.168.1.10/api
//
// Stack produksi:
//   cd tabungku-cloud
//   docker compose -f docker-compose.prod.yml up -d --build
//
// Fitur proyek akhir "Pengumuman dari admin" tampil sebagai banner yang dapat
// ditutup di atas ShellPage.

Future<void> jalankanPertemuan14({
  String judul = 'TabungKu',
  Color warnaAwal = Colors.teal,
}) => jalankanTabungKu(
  judul: judul,
  warnaAwal: warnaAwal,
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

Future<void> main() => jalankanPertemuan14();
