import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Pertemuan 12: Dashboard Admin dengan Laravel dan Filament.
//
// Perubahan di Flutter:
// - kategori tidak lagi daftar tetap; chip dimuat dari GET /kategori;
// - kategori nonaktif milik kegiatan lama tetap tampil saat mengubah;
// - pengeluaran wajib memilih kategori (divalidasi di form dan server).
//
// Jalankan stack lengkap:
//   cd tabungku-cloud && docker compose up -d --build
// Dashboard: http://localhost:8080/admin
//
// Flutter:
//   flutter run -t lib/pertemuan12/pertemuan12.dart

Future<void> jalankanPertemuan12({
  String judul = 'TabungKu Kategori',
  Color warnaAwal = Colors.teal,
}) => jalankanTabungKu(
  judul: judul,
  warnaAwal: warnaAwal,
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
    kategoriDinamis: true,
  ),
);

Future<void> main() => jalankanPertemuan12();
