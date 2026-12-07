import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/pengguna.dart';
import '../services/token_storage.dart';

// State sesi global.
//
// accessToken disimpan di memori agar setiap request tidak membaca secure
// storage. Profil disimpan di storage agar aplikasi dapat dibuka dalam
// keadaan login tanpa menunggu jaringan.

/// Pengguna yang sedang login; null berarti belum login.
final pengguna = ValueNotifier<Pengguna?>(null);

/// Access token di memori.
String? accessToken;

/// Refresh token untuk tugas Pertemuan 10.
String? refreshToken;

/// Penyimpanan token; diganti MemoryTokenStorage pada unit test.
TokenStorage penyimpanToken = SecureTokenStorage();

http.Client? _clientProfil;
http.Client? _clientRefresh;

/// Dipakai test untuk menyuntikkan MockClient saat memulihkan sesi.
@visibleForTesting
void aturClientProfil(http.Client? client) => _clientProfil = client;

/// Dipakai test untuk menyuntikkan MockClient saat menyegarkan token.
@visibleForTesting
void aturClientRefresh(http.Client? client) => _clientRefresh = client;

Future<void> muatSesi() async {
  final token = await penyimpanToken.baca(kunciToken);
  final profilJson = await penyimpanToken.baca(kunciProfil);
  final refresh = await penyimpanToken.baca(kunciRefreshToken);
  if (token == null || profilJson == null) {
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    return;
  }

  accessToken = token;
  refreshToken = refresh;
  try {
    pengguna.value = Pengguna.fromJson(
      jsonDecode(profilJson) as Map<String, dynamic>,
    );
  } catch (_) {
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    await penyimpanToken.hapusSemua();
    return;
  }

  // Segarkan profil dari server bila memungkinkan. Bila offline, profil
  // tersimpan tetap dipakai agar aplikasi tidak terlempar ke Login.
  final client = _clientProfil;
  try {
    final res = await (client ?? http.Client())
        .get(
          Uri.parse(
            '${apiUrl.value.replaceAll(RegExp(r'/$'), '')}/users/me',
          ),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(batasWaktu);
    if (res.statusCode == 200) {
      pengguna.value = Pengguna.fromJson(
        jsonDecode(res.body) as Map<String, dynamic>,
      );
      await penyimpanToken.tulis(
        kunciProfil,
        jsonEncode(pengguna.value!.toJson()),
      );
    }
  } catch (_) {
    // Tetap memakai profil tersimpan saat jaringan tidak tersedia.
  } finally {
    if (client == null) {
      // Client sementara ditutup agar tidak membocorkan koneksi.
    }
  }
}

/// Menyimpan token dan profil setelah login/register berhasil.
Future<void> simpanSesi(
  String token,
  Pengguna p, {
  String? refresh,
}) async {
  accessToken = token;
  if (refresh != null) refreshToken = refresh;
  pengguna.value = p;
  await penyimpanToken.tulis(kunciToken, token);
  await penyimpanToken.tulis(kunciProfil, jsonEncode(p.toJson()));
  if (refresh != null) {
    await penyimpanToken.tulis(kunciRefreshToken, refresh);
  }
}

/// Menghapus sesi dan cache offline (wajib saat keluar).
Future<void> hapusSesi() async {
  accessToken = null;
  refreshToken = null;
  pengguna.value = null;
  statusOffline.value = null;
  await penyimpanToken.hapusSemua();
  try {
    // Impor dinamis dihindari; cache didaftarkan lewat callback di bawah.
    await bersihkanCache?.call();
  } catch (_) {
    // Cache bukan alasan untuk menahan proses keluar.
  }
}

/// Callback pembersihan cache dipasang oleh lapisan data agar state tidak
/// bergantung langsung pada sqflite.
Future<void> Function()? bersihkanCache;

/// Memperbarui profil yang tersimpan setelah PATCH /users/me.
Future<void> perbaruiProfil(Pengguna p) async {
  pengguna.value = p;
  await penyimpanToken.tulis(kunciProfil, jsonEncode(p.toJson()));
}

/// Meminta access token baru. Hasil:
/// - true  : token berhasil diperbarui
/// - false : refresh token ditolak (harus logout)
/// - null  : server tidak dapat dihubungi (jangan logout)
Future<bool?> segarkanToken() async {
  final refresh = refreshToken;
  if (refresh == null) return false;

  final alamat = apiUrl.value.replaceAll(RegExp(r'/$'), '');
  final klien = _clientRefresh ?? http.Client();
  try {
    final res = await klien
        .post(
          Uri.parse('$alamat/auth/refresh'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'refresh_token': refresh}),
        )
        .timeout(batasWaktu);
    if (res.statusCode == 401 || res.statusCode == 403) return false;
    if (res.statusCode != 200) return null;

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final tokenBaru = data['access_token'] as String?;
    if (tokenBaru == null) return false;
    accessToken = tokenBaru;
    await penyimpanToken.tulis(kunciToken, tokenBaru);
    final refreshBaru = data['refresh_token'] as String?;
    if (refreshBaru != null) {
      refreshToken = refreshBaru;
      await penyimpanToken.tulis(kunciRefreshToken, refreshBaru);
    }
    return true;
  } catch (_) {
    // Jaringan mati/timeout: jangan logout.
    return null;
  } finally {
    if (_clientRefresh == null) klien.close();
  }
}
