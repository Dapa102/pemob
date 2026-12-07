import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraksi penyimpanan token agar pengujian tidak membutuhkan plugin native.
abstract class TokenStorage {
  Future<String?> baca(String kunci);
  Future<void> tulis(String kunci, String nilai);
  Future<void> hapus(String kunci);
  Future<void> hapusSemua();
}

/// Disimpan terenkripsi: Keystore (Android) dan Keychain (iOS).
class SecureTokenStorage implements TokenStorage {
  final FlutterSecureStorage _storage;

  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> baca(String kunci) => _storage.read(key: kunci);

  @override
  Future<void> tulis(String kunci, String nilai) =>
      _storage.write(key: kunci, value: nilai);

  @override
  Future<void> hapus(String kunci) => _storage.delete(key: kunci);

  @override
  Future<void> hapusSemua() => _storage.deleteAll();
}

/// Versi memori untuk unit test dan pratinjau widget.
class MemoryTokenStorage implements TokenStorage {
  final Map<String, String> isi = {};

  @override
  Future<String?> baca(String kunci) async => isi[kunci];

  @override
  Future<void> tulis(String kunci, String nilai) async => isi[kunci] = nilai;

  @override
  Future<void> hapus(String kunci) async => isi.remove(kunci);

  @override
  Future<void> hapusSemua() async => isi.clear();
}
