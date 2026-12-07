import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum/tabungku/config/app_config.dart';
import 'package:praktikum/tabungku/models/pengguna.dart';
import 'package:praktikum/tabungku/services/api_client.dart';
import 'package:praktikum/tabungku/services/api_exception.dart';
import 'package:praktikum/tabungku/services/auth_api.dart';
import 'package:praktikum/tabungku/services/token_storage.dart';
import 'package:praktikum/tabungku/state/sesi.dart';

const _profil = {
  'id': 1,
  'nama': 'Budi',
  'email': 'budi@contoh.id',
  'target_harian': 20000,
};

void main() {
  setUp(() {
    apiUrl.value = 'http://contoh.test:8000';
    penyimpanToken = MemoryTokenStorage();
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    aturClientProfil(null);
    aturClientRefresh(null);
    statusOffline.value = null;
  });

  tearDown(() {
    aturClientProfil(null);
    aturClientRefresh(null);
  });

  group('Pertemuan 10 - AuthApi', () {
    test('register mengirim JSON dan membaca profil', () async {
      final client = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.path, '/auth/register');
        expect(req.headers['content-type'], contains('application/json'));
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['nama'], 'Budi');
        expect(body['email'], 'budi@contoh.id');
        expect(body['password'], 'rahasia123');
        return http.Response(jsonEncode(_profil), 201);
      });
      final api = AuthApi(client: client);
      final hasil = await api.daftar(
        'Budi',
        'budi@contoh.id',
        'rahasia123',
      );
      expect(hasil.id, 1);
      expect(hasil.nama, 'Budi');
      expect(hasil.targetHarian, 20000);
    });

    test('register gagal 409 menjadi ApiException', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'Email sudah terdaftar'}),
          409,
        ),
      );
      final api = AuthApi(client: client);
      expect(
        () => api.daftar('Budi', 'budi@contoh.id', 'rahasia123'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kode, 'kode', 409)
              .having((e) => e.pesan, 'pesan', contains('sudah terdaftar')),
        ),
      );
    });

    test('login menyimpan access + refresh token dan profil', () async {
      final client = MockClient((req) async {
        if (req.url.path == '/auth/login') {
          expect(req.method, 'POST');
          expect(req.body, contains('username=budi%40contoh.id'));
          return http.Response(
            jsonEncode({
              'access_token': 'akses-1',
              'refresh_token': 'refresh-1',
              'token_type': 'bearer',
              'expires_in': 3600,
            }),
            200,
          );
        }
        if (req.url.path == '/users/me') {
          expect(req.headers['authorization'], 'Bearer akses-1');
          return http.Response(jsonEncode(_profil), 200);
        }
        return http.Response('not found', 404);
      });

      final api = AuthApi(client: client);
      final hasil = await api.masuk('budi@contoh.id', 'rahasia123');

      expect(hasil.nama, 'Budi');
      expect(accessToken, 'akses-1');
      expect(refreshToken, 'refresh-1');
      expect(pengguna.value?.id, 1);
      expect(await penyimpanToken.baca(kunciToken), 'akses-1');
      expect(await penyimpanToken.baca(kunciRefreshToken), 'refresh-1');
      expect(
        await penyimpanToken.baca(kunciProfil),
        contains('budi@contoh.id'),
      );
    });

    test('ganti password mengirim password lama dan baru', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/auth/ganti-password');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['password_lama'], 'rahasia123');
        expect(body['password_baru'], 'baru12345');
        return http.Response('', 204);
      });
      await AuthApi(client: client).gantiPassword('rahasia123', 'baru12345');
    });

    test('ubah target menyimpan profil baru', () async {
      final client = MockClient((req) async {
        expect(req.method, 'PATCH');
        expect(req.url.path, '/users/me');
        expect(jsonDecode(req.body), {'target_harian': 35000});
        return http.Response(
          jsonEncode({..._profil, 'target_harian': 35000}),
          200,
        );
      });
      final hasil = await AuthApi(client: client).ubahTarget(35000);
      expect(hasil.targetHarian, 35000);
      expect(pengguna.value?.targetHarian, 35000);
    });
  });

  group('Pertemuan 10 - sesi', () {
    test('muatSesi memakai profil tersimpan saat server tidak dapat dihubungi',
        () async {
      penyimpanToken = MemoryTokenStorage();
      await penyimpanToken.tulis(kunciToken, 'akses-lama');
      await penyimpanToken.tulis(kunciRefreshToken, 'refresh-lama');
      await penyimpanToken.tulis(kunciProfil, jsonEncode(_profil));
      aturClientProfil(
        MockClient((_) async => throw http.ClientException('offline')),
      );

      await muatSesi();

      expect(accessToken, 'akses-lama');
      expect(refreshToken, 'refresh-lama');
      expect(pengguna.value?.nama, 'Budi');
    });

    test('muatSesi membersihkan data yang rusak', () async {
      await penyimpanToken.tulis(kunciToken, 'akses');
      await penyimpanToken.tulis(kunciProfil, 'bukan json');

      await muatSesi();

      expect(accessToken, isNull);
      expect(pengguna.value, isNull);
      expect(await penyimpanToken.baca(kunciToken), isNull);
    });

    test('segarkanToken menyimpan pasangan token baru', () async {
      refreshToken = 'refresh-lama';
      await penyimpanToken.tulis(kunciRefreshToken, 'refresh-lama');
      aturClientRefresh(
        MockClient((req) async {
          expect(req.url.path, '/auth/refresh');
          expect(
            jsonDecode(req.body),
            {'refresh_token': 'refresh-lama'},
          );
          return http.Response(
            jsonEncode({
              'access_token': 'akses-baru',
              'refresh_token': 'refresh-baru',
            }),
            200,
          );
        }),
      );

      expect(await segarkanToken(), isTrue);
      expect(accessToken, 'akses-baru');
      expect(refreshToken, 'refresh-baru');
      expect(await penyimpanToken.baca(kunciToken), 'akses-baru');
      expect(await penyimpanToken.baca(kunciRefreshToken), 'refresh-baru');
    });

    test('segarkanToken: 401 berarti logout, galat jaringan berarti null',
        () async {
      refreshToken = 'refresh';
      aturClientRefresh(
        MockClient((_) async => http.Response('{"detail":"ditolak"}', 401)),
      );
      expect(await segarkanToken(), isFalse);

      aturClientRefresh(
        MockClient((_) async => throw http.ClientException('offline')),
      );
      expect(await segarkanToken(), isNull);
    });

    test('hapusSesi membersihkan token, profil, dan cache', () async {
      var cacheDibersihkan = false;
      bersihkanCache = () async => cacheDibersihkan = true;

      accessToken = 'akses';
      refreshToken = 'refresh';
      pengguna.value = const Pengguna(
        id: 1,
        nama: 'Budi',
        email: 'budi@contoh.id',
        targetHarian: 20000,
      );
      await penyimpanToken.tulis(kunciToken, 'akses');

      await hapusSesi();

      expect(accessToken, isNull);
      expect(refreshToken, isNull);
      expect(pengguna.value, isNull);
      expect(cacheDibersihkan, isTrue);
      expect(await penyimpanToken.baca(kunciToken), isNull);
    });
  });

  group('Pertemuan 10 - ApiClient auto-refresh', () {
    test('401 memicu refresh lalu mengulang dengan token baru', () async {
      accessToken = 'lama';
      final header = <String?>[];
      var jumlah = 0;
      final inner = MockClient((req) async {
        header.add(req.headers['authorization']);
        jumlah++;
        if (jumlah == 1) return http.Response('', 401);
        return http.Response('{"ok":true}', 200);
      });
      var refreshDipanggil = 0;
      final client = ApiClient(
        inner: inner,
        onRefresh: () async {
          refreshDipanggil++;
          accessToken = 'baru';
          return true;
        },
        onGagal: () async {},
      );

      final res = await client.get(Uri.parse('http://contoh.test:8000/kegiatan'));

      expect(res.statusCode, 200);
      expect(refreshDipanggil, 1);
      expect(header, ['Bearer lama', 'Bearer baru']);
    });

    test('beberapa request 401 hanya memicu satu refresh', () async {
      accessToken = 'lama';
      var masuk = 0;
      final gerbang = Completer<void>();
      final inner = MockClient((req) async {
        masuk++;
        if (masuk == 2) gerbang.complete();
        await gerbang.future;
        if (req.headers['authorization'] == 'Bearer lama') {
          return http.Response('', 401);
        }
        return http.Response('{"ok":true}', 200);
      });
      var refreshDipanggil = 0;
      final client = ApiClient(
        inner: inner,
        onRefresh: () async {
          refreshDipanggil++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          accessToken = 'baru';
          return true;
        },
        onGagal: () async {},
      );

      final hasil = await Future.wait([
        client.get(Uri.parse('http://contoh.test:8000/kegiatan')),
        client.get(Uri.parse('http://contoh.test:8000/laporan/harian')),
      ]);

      expect(hasil.map((r) => r.statusCode), everyElement(200));
      expect(refreshDipanggil, 1);
    });

    test('refresh ditolak memanggil onGagal dan membalas 401', () async {
      accessToken = 'lama';
      var logout = false;
      final client = ApiClient(
        inner: MockClient((_) async => http.Response('', 401)),
        onRefresh: () async => false,
        onGagal: () async => logout = true,
      );

      final res = await client.get(Uri.parse('http://contoh.test:8000/kegiatan'));

      expect(res.statusCode, 401);
      expect(logout, isTrue);
      expect(res.body, contains('Sesi berakhir'));
    });
  });
}
