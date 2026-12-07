import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Latihan Mandiri Pertemuan 10:
// 1. Endpoint POST /auth/ganti-password dan dialog Ganti password di
//    Pengaturan (backend: app/routers/auth.py).
// 2. ACCESS_TOKEN_MENIT dapat diubah lewat .env; pesan 401 dicatat di docs.
// 3. Password wajib memuat huruf dan angka, divalidasi di Pydantic dan form.
// 4. Inisial nama pengguna tampil di AppBar.
//
// Aplikasi tetap memakai data SQLite seperti Pertemuan 10.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu JWT - Latihan',
  warnaAwal: Colors.teal,
  prefiks: 'latihan10_',
  mode: 'lokal',
  fitur: const FiturAplikasi(),
);
