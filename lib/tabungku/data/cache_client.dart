import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../state/sesi.dart';
import 'cache_store.dart';

/// Strategi network first: GET yang berhasil disimpan, dan bila jaringan
/// gagal isi cache dikembalikan sebagai respons 200.
class CacheClient extends http.BaseClient {
  final http.Client _inner;
  final CacheStore _store;

  CacheClient(this._inner, {CacheStore? store})
    : _store = store ?? penyimpanCache;

  String? get _idPengguna => pengguna.value?.id.toString();

  String _kunci(http.BaseRequest request) =>
      '${_idPengguna ?? 'anon'}|${request.url}';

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
    final isi = await request.finalize().toBytes();
    final salinan = _salin(request, isi);

    try {
      final res = await _inner.send(salinan);
      if (request.method == 'GET' && res.statusCode == 200) {
        final data = await res.stream.toBytes();
        final waktu = DateTime.now();
        await _store.tulis(_kunci(request), data, waktu);
        statusOffline.value = null;
        return http.StreamedResponse(
          Stream.value(data),
          200,
          headers: res.headers,
          request: request,
          reasonPhrase: res.reasonPhrase,
        );
      }
      return res;
    } catch (e) {
      if (request.method == 'GET') {
        final cache = await _store.baca(_kunci(request));
        if (cache != null) {
          statusOffline.value = cache.waktu;
          return http.StreamedResponse(
            Stream.value(cache.isi),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
      }
      rethrow;
    }
  }

  @override
  void close() => _inner.close();
}

/// Menyiapkan pembersihan cache saat pengguna keluar.
void pasangPembersihCache() {
  bersihkanCache = () => penyimpanCache.hapusSemua();
}
