import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Tugas Pertemuan 10: refresh token.
//
// Backend:
// - access token 15 menit, refresh token 7 hari (ACCESS_TOKEN_MENIT,
//   REFRESH_TOKEN_MENIT di .env);
// - payload memuat "jenis": "access"/"refresh";
// - POST /auth/refresh menerbitkan pasangan token baru.
//
// Flutter:
// - ApiClient menyegarkan token sekali saat 401, lalu mengulang request;
// - tiga request bersamaan hanya memicu satu refresh (static Future);
// - refresh ditolak -> hapusSesi()/auto-logout;
// - server tidak dapat dihubungi -> tidak logout;
// - 401 dari /auth/login tidak memicu refresh.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Refresh Token',
  warnaAwal: Colors.green,
  prefiks: 'tugas10_',
  mode: 'lokal',
  fitur: const FiturAplikasi(),
);
