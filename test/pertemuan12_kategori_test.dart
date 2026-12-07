import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum/tabungku/config/app_config.dart';
import 'package:praktikum/tabungku/models/kategori.dart';
import 'package:praktikum/tabungku/models/kegiatan.dart';
import 'package:praktikum/tabungku/services/api_exception.dart';
import 'package:praktikum/tabungku/services/kategori_api.dart';

void main() {
  setUp(() => apiUrl.value = 'http://contoh.test:8000');

  group('Pertemuan 12 - KategoriApi', () {
    test('membaca daftar kategori aktif berurutan', () async {
      final client = MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/kategori');
        return http.Response(
          jsonEncode([
            {'id': 1, 'nama': 'Makan'},
            {'id': 2, 'nama': 'Transport'},
            {'id': 3, 'nama': 'Belajar'},
          ]),
          200,
        );
      });

      final daftar = await KategoriApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).daftar();

      expect(daftar.map((e) => e.nama), ['Makan', 'Transport', 'Belajar']);
      expect(daftar.first.id, 1);
    });

    test('galat server menjadi ApiException', () async {
      final client = MockClient(
        (_) async => http.Response('{"detail":"Token tidak valid"}', 401),
      );
      expect(
        () => KategoriApi(client: client).daftar(),
        throwsA(isA<ApiException>().having((e) => e.kode, 'kode', 401)),
      );
    });

    test('kategori bawaan memiliki id yang sama dengan migrasi 0003', () {
      expect(kategoriBawaan.map((e) => e.id), [1, 2, 3, 4, 5]);
      expect(kategoriBawaan.map((e) => e.nama), [
        'Makan',
        'Transport',
        'Belajar',
        'Hiburan',
        'Lainnya',
      ]);
      expect(kategoriDariNama('Transport')?.id, 2);
      expect(kategoriDariNama('-'), isNull);
      expect(kategoriDariNama('Tidak Ada'), isNull);
    });
  });

  group('Pertemuan 12 - model kegiatan berkategori', () {
    test('fromJson membaca kategori_id dan nama kategori', () {
      final k = Kegiatan.fromJson({
        'id': 5,
        'judul': 'Makan malam',
        'tanggal': '2026-10-06',
        'selesai': true,
        'tipe': 'pengeluaran',
        'nominal': 30000,
        'kategori_id': 4,
        'kategori': 'Hiburan',
        'bukti': 'uploads/a.jpg',
      });

      expect(k.kategoriId, 4);
      expect(k.kategori, 'Hiburan');
      expect(k.bukti, 'uploads/a.jpg');
      expect(k.buktiUrl, 'http://contoh.test:8000/uploads/a.jpg');
    });

    test('toJson mengirim kategori_id, bukan nama kategori', () {
      const k = Kegiatan(
        judul: 'Makan',
        tanggal: '2026-10-05',
        tipe: Tipe.pengeluaran,
        nominal: 15000,
        kategoriId: 1,
        kategori: 'Makan',
      );
      final json = k.toJson();

      expect(json['kategori_id'], 1);
      expect(json.containsKey('kategori'), isFalse);
      expect(json['tipe'], 'pengeluaran');
    });

    test('copyWith dapat menghapus bukti', () {
      const k = Kegiatan(
        id: 1,
        judul: 'Makan',
        tanggal: '2026-10-05',
        bukti: 'uploads/a.jpg',
      );

      expect(k.copyWith(hapusBukti: true).bukti, isNull);
      expect(k.copyWith(selesai: true).bukti, 'uploads/a.jpg');
    });
  });
}
