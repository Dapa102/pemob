import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum/tabungku/config/app_config.dart';
import 'package:praktikum/tabungku/data/cache_client.dart';
import 'package:praktikum/tabungku/data/cache_store.dart';
import 'package:praktikum/tabungku/data/kegiatan_repository.dart';
import 'package:praktikum/tabungku/models/kegiatan.dart';
import 'package:praktikum/tabungku/models/pengguna.dart';
import 'package:praktikum/tabungku/services/api_exception.dart';
import 'package:praktikum/tabungku/services/kegiatan_api.dart';
import 'package:praktikum/tabungku/state/sesi.dart';

const _budi = Pengguna(
  id: 7,
  nama: 'Budi',
  email: 'budi@contoh.id',
  targetHarian: 20000,
);

const _kegiatanJson = [
  {
    'id': 1,
    'judul': 'Makan siang',
    'tanggal': '2026-10-05',
    'selesai': false,
    'tipe': 'pengeluaran',
    'nominal': 15000,
    'kategori_id': 1,
    'kategori': 'Makan',
    'bukti': null,
  },
  {
    'id': 2,
    'judul': 'Angkot',
    'tanggal': '2026-10-05',
    'selesai': true,
    'tipe': 'pengeluaran',
    'nominal': 10000,
    'kategori_id': 2,
    'kategori': 'Transport',
    'bukti': null,
  },
];

void main() {
  setUp(() {
    apiUrl.value = 'http://contoh.test:8000';
    pengguna.value = _budi;
    statusOffline.value = null;
  });

  tearDown(() {
    pengguna.value = null;
    statusOffline.value = null;
  });

  group('Pertemuan 11 - CacheClient network first', () {
    test('respons sukses disimpan lalu dipakai saat offline', () async {
      final store = MemoryCacheStore();
      var online = true;
      final inner = MockClient((req) async {
        if (!online) throw http.ClientException('offline');
        return http.Response(jsonEncode(_kegiatanJson), 200, headers: {
          'content-type': 'application/json',
        });
      });
      final client = CacheClient(inner, store: store);

      final pertama = await client.get(
        Uri.parse('http://contoh.test:8000/kegiatan?tanggal=2026-10-05'),
      );
      expect(pertama.statusCode, 200);
      expect(store.isi, hasLength(1));
      expect(statusOffline.value, isNull);

      online = false;
      final kedua = await client.get(
        Uri.parse('http://contoh.test:8000/kegiatan?tanggal=2026-10-05'),
      );

      expect(kedua.statusCode, 200);
      expect(kedua.body, pertama.body);
      expect(statusOffline.value, isNotNull);
      expect(kedua.headers['content-type'], contains('application/json'));
    });

    test('cache dipisah per pengguna', () async {
      final store = MemoryCacheStore();
      var online = true;
      final client = CacheClient(
        MockClient((req) async {
          if (!online) throw http.ClientException('offline');
          return http.Response('{"data":[]}', 200);
        }),
        store: store,
      );

      await client.get(Uri.parse('http://contoh.test:8000/kegiatan'));
      online = false;

      // Pengguna lain tidak boleh menerima cache milik Budi.
      pengguna.value = const Pengguna(
        id: 8,
        nama: 'Siti',
        email: 'siti@contoh.id',
        targetHarian: 20000,
      );

      expect(
        () => client.get(Uri.parse('http://contoh.test:8000/kegiatan')),
        throwsA(isA<http.ClientException>()),
      );
    });

    test('hanya GET 200 yang disimpan', () async {
      final store = MemoryCacheStore();
      final client = CacheClient(
        MockClient((_) async => http.Response('{"detail":"galat"}', 500)),
        store: store,
      );

      final res = await client.get(Uri.parse('http://contoh.test:8000/kegiatan'));

      expect(res.statusCode, 500);
      expect(store.isi, isEmpty);
    });
  });

  group('Pertemuan 11 - repository', () {
    test('tambah lewat ApiKegiatanRepository menaikkan versiData', () async {
      final client = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.path, '/kegiatan');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['kategori_id'], 1);
        return http.Response(
          jsonEncode({
            'id': 9,
            ...body,
            'kategori': 'Makan',
            'bukti': null,
          }),
          201,
        );
      });
      final api = KegiatanApi(client: client);
      final repo = ApiKegiatanRepository(kegiatan: api);
      final awal = versiData.value;

      final hasil = await repo.tambah(
        const Kegiatan(
          judul: 'Makan',
          tanggal: '2026-10-05',
          tipe: Tipe.pengeluaran,
          nominal: 15000,
          kategoriId: 1,
          kategori: 'Makan',
        ),
      );

      expect(hasil.id, 9);
      expect(versiData.value, awal + 1);
    });

    test('cari memfilter kategori di klien', () async {
      final client = MockClient((req) async {
        expect(req.url.queryParameters['kategori_id'], isNull);
        return http.Response(jsonEncode(_kegiatanJson), 200);
      });
      final repo = ApiKegiatanRepository(
        kegiatan: KegiatanApi(client: client),
      );

      final hasil = await repo.cari(kategoriId: 1);

      expect(hasil, hasLength(1));
      expect(hasil.first.kategori, 'Makan');
    });

    test('mode lokal menolak unggah bukti', () async {
      final repo = SqliteKegiatanRepository();
      expect(
        () => repo.unggahBukti(1, Uint8List.fromList([1]), 'a.jpg'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.pesan,
            'pesan',
            contains('hanya tersedia saat memakai server'),
          ),
        ),
      );
    });
  });
}
