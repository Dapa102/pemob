import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../state/sesi.dart';

/// Pembungkus http.Client yang menambahkan header Authorization dan
/// melakukan auto-refresh sekali saat menerima 401.
///
/// Pola decorator: kelas lain tetap memakai antarmuka http.Client biasa.
class ApiClient extends http.BaseClient {
  final http.Client _inner;
  final Future<bool?> Function() _refresh;
  final Future<void> Function() _gagal;

  /// Satu Future refresh dipakai bersama agar tiga request yang gagal
  /// bersamaan hanya memicu satu permintaan /auth/refresh.
  static Future<bool?>? _refreshBerjalan;

  ApiClient({
    http.Client? inner,
    Future<bool?> Function()? onRefresh,
    Future<void> Function()? onGagal,
  }) : _inner = inner ?? http.Client(),
       _refresh = onRefresh ?? segarkanToken,
       _gagal = onGagal ?? hapusSesi;

  bool _bolehRefresh(Uri url) {
    final path = url.path;
    return !path.endsWith('/auth/login') &&
        !path.endsWith('/auth/register') &&
        !path.endsWith('/auth/refresh');
  }

  Future<bool?> _cobaRefresh() {
    final berjalan = _refreshBerjalan;
    if (berjalan != null) return berjalan;
    final baru = _refresh();
    _refreshBerjalan = baru;
    return baru.whenComplete(() {
      _refreshBerjalan = null;
    });
  }

  http.Request _salin(http.BaseRequest request, List<int> isi) {
    final salinan = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection;
    salinan.bodyBytes = Uint8List.fromList(isi);
    return salinan;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final token = accessToken;
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final isi = await request.finalize().toBytes();
    var respons = await _inner.send(_salin(request, isi));

    if (respons.statusCode != 401 || !_bolehRefresh(request.url)) {
      return respons;
    }

    // Badan respons pertama harus dibuang agar koneksi dapat dipakai lagi.
    await respons.stream.drain<void>();

    final hasil = await _cobaRefresh();
    if (hasil == false) {
      // Refresh ditolak: kembali ke Login (auto-logout).
      await _gagal();
      return http.StreamedResponse(
        Stream.value(
          Uint8List.fromList(
            '{"detail":"Sesi berakhir, silakan login kembali"}'
                .codeUnits,
          ),
        ),
        401,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    }
    if (hasil == null) {
      // Server tidak dapat dihubungi saat refresh: jangan logout.
      return http.StreamedResponse(
        Stream.value(
          Uint8List.fromList(
            '{"detail":"Tidak dapat menyegarkan sesi"}'.codeUnits,
          ),
        ),
        401,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    }

    final tokenBaru = accessToken;
    if (tokenBaru != null) {
      request.headers['Authorization'] = 'Bearer $tokenBaru';
      final salinan = _salin(request, isi);
      salinan.headers['Authorization'] = 'Bearer $tokenBaru';
      respons = await _inner.send(salinan);
    }
    return respons;
  }

  @override
  void close() => _inner.close();
}
