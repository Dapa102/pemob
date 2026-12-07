import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Penyimpanan respons GET untuk mode offline sederhana (tugas Pertemuan 11).
abstract class CacheStore {
  Future<({Uint8List isi, DateTime waktu})?> baca(String kunci);
  Future<void> tulis(String kunci, Uint8List isi, DateTime waktu);
  Future<void> hapusSemua();
}

/// Cache di SQLite; berkas terpisah dari database kegiatan.
class SqliteCacheStore implements CacheStore {
  static Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'tabungku_cache.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE cache(
            kunci TEXT PRIMARY KEY,
            isi BLOB NOT NULL,
            waktu TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  @override
  Future<({Uint8List isi, DateTime waktu})?> baca(String kunci) async {
    final db = await _database;
    final rows = await db.query(
      'cache',
      where: 'kunci = ?',
      whereArgs: [kunci],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final isi = rows.first['isi'];
    final waktu = rows.first['waktu'] as String;
    return (
      isi: isi is Uint8List ? isi : Uint8List.fromList(isi as List<int>),
      waktu: DateTime.parse(waktu),
    );
  }

  @override
  Future<void> tulis(String kunci, Uint8List isi, DateTime waktu) async {
    final db = await _database;
    await db.insert('cache', {
      'kunci': kunci,
      'isi': isi,
      'waktu': waktu.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> hapusSemua() async {
    final db = await _database;
    await db.delete('cache');
  }
}

/// Versi memori untuk unit test.
class MemoryCacheStore implements CacheStore {
  final Map<String, ({Uint8List isi, DateTime waktu})> isi = {};

  @override
  Future<({Uint8List isi, DateTime waktu})?> baca(String kunci) async =>
      isi[kunci];

  @override
  Future<void> tulis(String kunci, Uint8List data, DateTime waktu) async {
    isi[kunci] = (isi: data, waktu: waktu);
  }

  @override
  Future<void> hapusSemua() async => isi.clear();
}

/// Cache yang dipakai aplikasi; dapat diganti MemoryCacheStore pada test.
CacheStore penyimpanCache = SqliteCacheStore();
