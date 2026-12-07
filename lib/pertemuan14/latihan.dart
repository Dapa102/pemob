import 'package:flutter/material.dart';

import '../tabungku/app.dart';
import '../tabungku/config/fitur.dart';

// Latihan Mandiri Pertemuan 14:
// 1. Bandingkan port yang terbuka di compose pengembangan dan produksi.
// 2. Uji rate limit 5/menit per IP (kelemahan NAT kampus dijelaskan di docs).
// 3. Jalankan backup/restore dan buktikan data kembali.
// 4. Tiga keputusan desain yang memudahkan deploy ada di docs.
// 5. Diskusi hambatan saat pengguna naik 100x.

Future<void> main() => jalankanTabungKu(
  judul: 'TabungKu Produksi - Latihan',
  warnaAwal: Colors.blueGrey,
  prefiks: 'latihan14_',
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
