import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Pertemuan 11: Integrasi Flutter dengan API (Repository Pattern).
//
// UI hanya mengenal KegiatanRepository; sumber data dapat ditukar dengan
//   flutter run -t lib/pertemuan11/pertemuan11.dart \
//     --dart-define=MODE_DATA=lokal
//
// Fitur: GalatView, pull-to-refresh, Future.wait, form tidak tertutup saat
// gagal, dan cache offline network-first (tugas b).

Future<void> jalankanPertemuan11({
  String judul = 'TabungKu API',
  Color warnaAwal = Colors.indigo,
}) => jalankanTabungKu(
  judul: judul,
  warnaAwal: warnaAwal,
  mode: 'api',
  fitur: const FiturAplikasi(
    cacheOffline: true,
    pencarian: true,
  ),
);

Future<void> main() => jalankanPertemuan11();
