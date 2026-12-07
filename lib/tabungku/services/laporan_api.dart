import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/kegiatan.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Pembungkus endpoint laporan.
class LaporanApi {
  final http.Client _client;
  final String _alamat;

  LaporanApi({http.Client? client, String? alamat})
    : _client = client ?? ApiClient(),
      _alamat = (alamat ?? apiUrl.value).replaceAll(RegExp(r'/$'), '');

  Uri _uri(String path, Map<String, String> query) =>
      Uri.parse('$_alamat$path').replace(queryParameters: query);

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<LaporanHarian> harian(String tanggal) async {
    final res = _cek(
      await _client
          .get(_uri('/laporan/harian', {'tanggal': tanggal}))
          .timeout(batasWaktu),
    );
    return LaporanHarian.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// Satu request untuk seluruh rentang, bukan satu request per hari.
  Future<List<HariLaporan>> rentang(DateTime mulai, DateTime sampai) async {
    String iso(DateTime t) =>
        '${t.year.toString().padLeft(4, '0')}-'
        '${t.month.toString().padLeft(2, '0')}-'
        '${t.day.toString().padLeft(2, '0')}';
    final res = _cek(
      await _client
          .get(
            _uri('/laporan/rentang', {
              'mulai': iso(mulai),
              'sampai': iso(sampai),
            }),
          )
          .timeout(batasWaktu),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return [
      for (final e in (data['hari'] as List<dynamic>? ?? []))
        HariLaporan.fromJson(e as Map<String, dynamic>),
    ];
  }

  Future<LaporanBulanan> bulanan(int tahun, int bulan) async {
    final res = _cek(
      await _client
          .get(
            _uri('/laporan/bulanan', {
              'tahun': tahun.toString(),
              'bulan': bulan.toString(),
            }),
          )
          .timeout(batasWaktu),
    );
    return LaporanBulanan.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  /// CSV untuk fitur ekspor (tugas Pertemuan 13).
  Future<String> eksporCsv(DateTime mulai, DateTime sampai) async {
    String iso(DateTime t) =>
        '${t.year.toString().padLeft(4, '0')}-'
        '${t.month.toString().padLeft(2, '0')}-'
        '${t.day.toString().padLeft(2, '0')}';
    final res = _cek(
      await _client
          .get(
            _uri('/laporan/ekspor.csv', {
              'mulai': iso(mulai),
              'sampai': iso(sampai),
            }),
          )
          .timeout(batasWaktu),
    );
    return res.body;
  }

  void tutup() => _client.close();
}
