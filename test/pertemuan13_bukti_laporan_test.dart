import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum/tabungku/config/app_config.dart';
import 'package:praktikum/tabungku/services/api_exception.dart';
import 'package:praktikum/tabungku/services/kegiatan_api.dart';
import 'package:praktikum/tabungku/services/laporan_api.dart';
import 'package:praktikum/tabungku/utils/format.dart';

const _kegiatan = {
  'id': 5,
  'judul': 'Makan siang',
  'tanggal': '2026-10-05',
  'selesai': false,
  'tipe': 'pengeluaran',
  'nominal': 15000,
  'kategori_id': 1,
  'kategori': 'Makan',
  'bukti': 'uploads/abc.jpg',
};

void main() {
  setUp(() => apiUrl.value = 'http://contoh.test:8000');

  group('Pertemuan 13 - unggah bukti', () {
    test('multipart memakai field berkas dan tipe gambar yang benar', () async {
      final client = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.path, '/kegiatan/5/bukti');
        expect(req.headers['content-type'], contains('multipart/form-data'));

        final isi = latin1.decode(req.bodyBytes);
        expect(isi, contains('name="berkas"'));
        expect(isi, contains('filename="struk.png"'));
        expect(isi.toLowerCase(), contains('content-type: image/png'));
        return http.Response(jsonEncode(_kegiatan), 200);
      });

      final hasil = await KegiatanApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).unggahBukti(5, [0x89, 0x50, 0x4E, 0x47], 'struk.png');

      expect(hasil.bukti, 'uploads/abc.jpg');
      expect(hasil.buktiUrl, 'http://contoh.test:8000/uploads/abc.jpg');
    });

    test('415 dan 413 menjadi ApiException dengan pesan server', () async {
      const pesan = {
        415: 'Format harus JPG, PNG, atau WEBP',
        413: 'Ukuran foto maksimal 2 MB',
      };
      for (final kode in [415, 413]) {
        final client = MockClient(
          (_) async => http.Response(jsonEncode({'detail': pesan[kode]}), kode),
        );
        expect(
          () => KegiatanApi(client: client).unggahBukti(5, [1], 'a.jpg'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kode, 'kode', kode)
                .having((e) => e.pesan, 'pesan', pesan[kode]),
          ),
        );
      }
    });

    test('hapus bukti memakai DELETE dan mengembalikan kegiatan', () async {
      final client = MockClient((req) async {
        expect(req.method, 'DELETE');
        expect(req.url.path, '/kegiatan/5/bukti');
        return http.Response(
          jsonEncode({..._kegiatan, 'bukti': null}),
          200,
        );
      });
      final hasil = await KegiatanApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).hapusBukti(5);
      expect(hasil.bukti, isNull);
    });

    test('jenisGambar membaca ekstensi', () {
      expect(jenisGambar('a.JPG'), 'image/jpeg');
      expect(jenisGambar('a.png'), 'image/png');
      expect(jenisGambar('a.webp'), 'image/webp');
    });
  });

  group('Pertemuan 13 - laporan bulanan dan CSV', () {
    test('bulanan membaca total, kategori, dan target tercapai', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/laporan/bulanan');
        expect(req.url.queryParameters['tahun'], '2026');
        expect(req.url.queryParameters['bulan'], '10');
        return http.Response(
          jsonEncode({
            'tahun': 2026,
            'bulan': 10,
            'jumlah_kegiatan': 12,
            'selesai': 8,
            'pemasukan': 600000,
            'pengeluaran': 250000,
            'tabungan': 350000,
            'per_kategori': [
              {'kategori': 'Makan', 'total': 150000},
              {'kategori': 'Transport', 'total': 100000},
            ],
            'jumlah_hari': 31,
            'hari_target_tercapai': 9,
          }),
          200,
        );
      });

      final laporan = await LaporanApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).bulanan(2026, 10);

      expect(laporan.ringkasan.tabungan, 350000);
      expect(laporan.perKategori.first.kategori, 'Makan');
      expect(laporan.jumlahHari, 31);
      expect(laporan.hariTargetTercapai, 9);
    });

    test('ekspor CSV mengirim rentang dan mengembalikan teks', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/laporan/ekspor.csv');
        expect(req.url.queryParameters['mulai'], '2026-10-01');
        expect(req.url.queryParameters['sampai'], '2026-10-31');
        return http.Response(
          'tanggal,judul,tipe,kategori,nominal,selesai\n'
          '2026-10-05,Makan,pengeluaran,Makan,15000,ya\n',
          200,
          headers: {'content-type': 'text/csv'},
        );
      });

      final csv = await LaporanApi(
        client: client,
        alamat: 'http://contoh.test:8000',
      ).eksporCsv(DateTime(2026, 10, 1), DateTime(2026, 10, 31));

      expect(csv, startsWith('tanggal,judul'));
      expect(csv, contains('2026-10-05'));
    });
  });
}
