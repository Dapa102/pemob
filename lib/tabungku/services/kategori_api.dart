import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/kategori.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Daftar kategori yang aktif, urut sesuai pengaturan admin.
class KategoriApi {
  final http.Client _client;
  final String _alamat;

  KategoriApi({http.Client? client, String? alamat})
    : _client = client ?? ApiClient(),
      _alamat = (alamat ?? apiUrl.value).replaceAll(RegExp(r'/$'), '');

  Future<List<Kategori>> daftar() async {
    final res = await _client
        .get(Uri.parse('$_alamat/kategori'))
        .timeout(batasWaktu);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((e) => Kategori.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void tutup() => _client.close();
}
