import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/pengumuman.dart';
import 'api_client.dart';

/// Pengumuman aktif dari admin (fitur proyek akhir Pertemuan 14).
class PengumumanApi {
  final http.Client _client;
  final String _alamat;

  PengumumanApi({http.Client? client, String? alamat})
    : _client = client ?? ApiClient(),
      _alamat = (alamat ?? apiUrl.value).replaceAll(RegExp(r'/$'), '');

  Future<List<Pengumuman>> daftar() async {
    final res = await _client
        .get(Uri.parse('$_alamat/pengumuman'))
        .timeout(batasWaktu);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return [];
    }
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((e) => Pengumuman.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
