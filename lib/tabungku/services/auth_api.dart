import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/pengguna.dart';
import '../state/sesi.dart';
import 'api_exception.dart';

/// Layanan autentikasi: register, login, profil, target, ganti password.
class AuthApi {
  final http.Client _client;
  final String _alamat;

  AuthApi({http.Client? client, String? alamat})
    : _client = client ?? http.Client(),
      _alamat = (alamat ?? apiUrl.value).replaceAll(RegExp(r'/$'), '');

  Uri _uri(String path) => Uri.parse('$_alamat$path');

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<Pengguna> daftar(
    String nama,
    String email,
    String password,
  ) async {
    final res = _cek(
      await _client
          .post(
            _uri('/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nama': nama,
              'email': email,
              'password': password,
            }),
          )
          .timeout(batasWaktu),
    );
    return Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// Login mengirim form (application/x-www-form-urlencoded) mengikuti
  /// standar OAuth2 agar tombol Authorize Swagger juga berfungsi.
  Future<Pengguna> masuk(String email, String password) async {
    final res = _client
        .post(
          _uri('/auth/login'),
          body: {'username': email, 'password': password},
        )
        .timeout(batasWaktu);
    final respons = _cek(await res);
    final data = jsonDecode(respons.body) as Map<String, dynamic>;
    final token = data['access_token'] as String;
    final refresh = data['refresh_token'] as String?;
    final p = await profil(token);
    await simpanSesi(token, p, refresh: refresh);
    return p;
  }

  Future<Pengguna> profil(String token) async {
    final res = _cek(
      await _client
          .get(
            _uri('/users/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(batasWaktu),
    );
    return Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// PATCH /users/me untuk target harian di server (tugas Pertemuan 11).
  Future<Pengguna> ubahTarget(int target) async {
    final res = _cek(
      await _client
          .patch(
            _uri('/users/me'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'target_harian': target}),
          )
          .timeout(batasWaktu),
    );
    final p = Pengguna.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    await perbaruiProfil(p);
    return p;
  }

  /// Latihan Pertemuan 10: ganti password wajib login.
  Future<void> gantiPassword(String lama, String baru) async {
    _cek(
      await _client
          .post(
            _uri('/auth/ganti-password'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'password_lama': lama,
              'password_baru': baru,
            }),
          )
          .timeout(batasWaktu),
    );
  }

  void tutup() => _client.close();
}
