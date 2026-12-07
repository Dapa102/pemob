import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Latihan Mandiri Pertemuan 13:
// 1. Widget test multipart unggahBukti
//    (lihat test/pertemuan13_bukti_laporan_test.dart).
// 2. Fixture kegiatan_contoh pada pytest (backend/tests/conftest.py).
// 3. Ukuran berkas (KB) tampil di bawah pratinjau sebelum diunggah.
// 4. Diskusi keamanan folder /uploads ada di docs.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Struk - Latihan',
  warnaAwal: Colors.deepOrange,
  prefiks: 'latihan13_',
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
    kategoriDinamis: true,
    buktiStruk: true,
    laporanBulanan: true,
  ),
);
