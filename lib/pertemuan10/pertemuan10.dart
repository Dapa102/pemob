import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Pertemuan 10: Autentikasi JWT dan Data per Pengguna.
//
// Bagian H modul: aplikasi dibuka di halaman Login, register langsung masuk,
// sesi dipulihkan dari secure storage, dan Keluar kembali ke Login.
// Sesuai catatan modul, data kegiatan pada pertemuan ini MASIH dari SQLite.
//
// Jalankan backend untuk register/login:
//   cd tabungku-cloud && docker compose up -d --build
// Lalu Flutter:
//   flutter run -t lib/pertemuan10/pertemuan10.dart

Future<void> jalankanPertemuan10({String judul = 'TabungKu JWT'}) =>
    jalankanTabungKu(
      judul: judul,
      mode: 'lokal',
      fitur: const FiturAplikasi(),
    );

Future<void> main() => jalankanPertemuan10();

/// Variasi untuk widget test yang tidak memuat sesi dari secure storage.
Future<void> mainUji() => jalankanTabungKu(
  judul: 'TabungKu JWT (uji)',
  mode: 'lokal',
  muatSesiAwal: false,
);

const _warna = Colors.indigo;

/// Dipakai halaman login agar warna aplikasi tetap konsisten.
Color get warnaPertemuan10 => _warna;
