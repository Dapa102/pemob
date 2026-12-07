import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Pertemuan 13: Upload Foto Bukti Struk dan Pengujian Otomatis.
//
// Fitur Flutter:
// - image_picker (kamera/galeri), foto diperkecil maxWidth 1280 kualitas 80;
// - upload multipart ke POST /kegiatan/{id}/bukti lewat ApiClient ber-token;
// - pratinjau Image.memory / Image.network + InteractiveViewer layar penuh;
// - ikon struk di daftar dan kartu Bulan ini di Laporan.
//
// Pengujian backend:
//   cd tabungku-cloud && docker compose exec api pytest -q
//
// Flutter:
//   flutter run -t lib/pertemuan13/pertemuan13.dart

Future<void> jalankanPertemuan13({
  String judul = 'TabungKu Bukti Struk',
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
  ),
);

Future<void> main() => jalankanPertemuan13();
