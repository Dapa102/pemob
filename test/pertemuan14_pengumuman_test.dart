import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum/tabungku/config/fitur.dart';
import 'package:praktikum/tabungku/models/pengumuman.dart';
import 'package:praktikum/tabungku/services/pengumuman_api.dart';

void main() {
  group('Pertemuan 14 - PengumumanApi', () {
    test('membaca banner pengumuman aktif', () async {
      final client = MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/pengumuman');
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'judul': 'Pemeliharaan',
              'isi': 'Server berhenti pukul 22.00.',
              'mulai': '2026-10-01',
              'selesai': '2026-10-31',
            },
            {
              'id': 2,
              'judul': 'Fitur Baru',
              'isi': 'Unggah struk sudah tersedia.',
              'mulai': '2026-10-05',
              'selesai': '2026-11-05',
            },
          ]),
          200,
        );
      });

      final daftar = await PengumumanApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).daftar();

      expect(daftar, hasLength(2));
      expect(daftar.first.judul, 'Pemeliharaan');
      expect(daftar.last.isi, contains('struk'));
    });

    test('galat server tidak memutus aplikasi, cukup daftar kosong', () async {
      final client = MockClient(
        (_) async => http.Response('{"detail":"galat"}', 500),
      );

      final daftar = await PengumumanApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).daftar();

      expect(daftar, isEmpty);
    });

    test('daftar kosong tetap menghasilkan list kosong', () async {
      final client = MockClient((_) async => http.Response('[]', 200));

      final daftar = await PengumumanApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).daftar();

      expect(daftar, isEmpty);
    });
  });

  group('Pertemuan 14 - model Pengumuman', () {
    test('fromJson membaca semua kolom', () {
      final p = Pengumuman.fromJson({
        'id': 9,
        'judul': 'Libur',
        'isi': 'Aplikasi tetap dapat dipakai offline.',
        'mulai': '2026-12-24',
        'selesai': '2026-12-26',
      });

      expect(p.id, 9);
      expect(p.judul, 'Libur');
      expect(p.mulai, '2026-12-24');
      expect(p.selesai, '2026-12-26');
    });
  });

  group('Pertemuan 14 - saklar fitur', () {
    test('fitur pertemuan 14 menyalakan semua fitur akhir', () {
      const fitur = FiturAplikasi(
        kategoriDinamis: true,
        buktiStruk: true,
        laporanBulanan: true,
        cacheOffline: true,
        pencarian: true,
        pengumuman: true,
      );

      expect(fitur.kategoriDinamis, isTrue);
      expect(fitur.buktiStruk, isTrue);
      expect(fitur.laporanBulanan, isTrue);
      expect(fitur.cacheOffline, isTrue);
      expect(fitur.pencarian, isTrue);
      expect(fitur.pengumuman, isTrue);
    });

    test('bawaan semua fitur mati agar aman dipakai ulang', () {
      const fitur = FiturAplikasi();
      expect(fitur.kategoriDinamis, isFalse);
      expect(fitur.pengumuman, isFalse);
    });
  });
}
