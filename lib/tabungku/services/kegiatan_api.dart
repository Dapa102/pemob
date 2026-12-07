import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/app_config.dart';
import '../models/kegiatan.dart';
import '../utils/format.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Lapisan layanan API kegiatan. UI tidak memanggil http secara langsung.
class KegiatanApi {
  final http.Client _client;
  final String _alamat;

  KegiatanApi({http.Client? client, String? alamat})
    : _client = client ?? ApiClient(),
      _alamat = (alamat ?? apiUrl.value).replaceAll(RegExp(r'/$'), '');

  static const _json = {'Content-Type': 'application/json'};

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_alamat$path');
    return query == null || query.isEmpty
        ? uri
        : uri.replace(queryParameters: query);
  }

  http.Response _cek(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.dariRespons(res);
    }
    return res;
  }

  Future<List<Kegiatan>> daftar({
    String? tanggal,
    Tipe? tipe,
    bool? selesai,
    String? q,
    int? kategoriId,
    String urut = 'terbaru',
    int? limit,
    int? offset,
  }) async {
    final query = <String, String>{
      'tanggal': ?tanggal,
      'tipe': ?tipe?.name,
      'selesai': ?selesai?.toString(),
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      'urut': urut,
      'limit': ?limit?.toString(),
      'offset': ?offset?.toString(),
    };
    final res = _cek(
      await _client.get(_uri('/kegiatan', query)).timeout(batasWaktu),
    );
    final data = jsonDecode(res.body) as List<dynamic>;
    final hasil = data
        .map((e) => Kegiatan.fromJson(e as Map<String, dynamic>))
        .toList();
    // Filter kategori dilakukan di klien agar API Pertemuan 9 tetap
    // kompatibel; parameter kategori_id dapat ditambahkan di server.
    if (kategoriId != null) {
      return hasil.where((k) => k.kategoriId == kategoriId).toList();
    }
    return hasil;
  }

  Future<Kegiatan> detail(int id) async {
    final res = _cek(
      await _client.get(_uri('/kegiatan/$id')).timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> tambah(Kegiatan k) async {
    final res = _cek(
      await _client
          .post(_uri('/kegiatan'), headers: _json, body: jsonEncode(k.toJson()))
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> ubah(int id, Kegiatan k) async {
    final res = _cek(
      await _client
          .put(
            _uri('/kegiatan/$id'),
            headers: _json,
            body: jsonEncode(k.toJson()),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// PATCH hanya mengirim field selesai (lebih hemat daripada PUT).
  Future<Kegiatan> setSelesai(int id, bool selesai) async {
    final res = _cek(
      await _client
          .patch(
            _uri('/kegiatan/$id'),
            headers: _json,
            body: jsonEncode({'selesai': selesai}),
          )
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> hapus(int id) async {
    _cek(await _client.delete(_uri('/kegiatan/$id')).timeout(batasWaktu));
  }

  /// Unggah foto bukti lewat multipart/form-data.
  Future<Kegiatan> unggahBukti(
    int id,
    List<int> isi,
    String namaBerkas,
  ) async {
    final req = http.MultipartRequest('POST', _uri('/kegiatan/$id/bukti'))
      ..files.add(
        http.MultipartFile.fromBytes(
          'berkas',
          isi,
          filename: namaBerkas,
          contentType: MediaType.parse(jenisGambar(namaBerkas)),
        ),
      );
    // Unggah butuh waktu lebih lama daripada request biasa.
    final res = _cek(
      await http.Response.fromStream(
        await _client.send(req).timeout(const Duration(seconds: 60)),
      ),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Kegiatan> hapusBukti(int id) async {
    final res = _cek(
      await _client
          .delete(_uri('/kegiatan/$id/bukti'))
          .timeout(batasWaktu),
    );
    return Kegiatan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  void tutup() => _client.close();
}
