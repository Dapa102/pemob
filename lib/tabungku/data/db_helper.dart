import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/kegiatan.dart';
import '../models/kategori.dart';
import '../utils/format.dart';

/// Lapisan akses data SQLite untuk mode lokal.
///
/// Salinan Pertemuan 7 yang disesuaikan dengan model Pertemuan 10-14:
/// kategori_id dan bukti ikut disimpan. Notifier `versiData` dipindah ke
/// repository (Pertemuan 11).
class DbHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'tabungku_lokal.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE kegiatan(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            judul TEXT NOT NULL,
            tanggal TEXT NOT NULL,
            selesai INTEGER NOT NULL DEFAULT 0,
            tipe TEXT NOT NULL DEFAULT 'tanpa',
            nominal INTEGER NOT NULL DEFAULT 0,
            kategori_id INTEGER,
            kategori TEXT NOT NULL DEFAULT '-',
            bukti TEXT
          )
        ''');
        await db.execute(
          'CREATE INDEX ix_kegiatan_tanggal ON kegiatan(tanggal)',
        );
      },
    );
    return _db!;
  }

  static Future<Kegiatan> tambah(Kegiatan k) async {
    final db = await database;
    final id = await db.insert('kegiatan', k.toMap()..remove('id'));
    return k.copyWith(id: id);
  }

  static Future<Kegiatan> ubah(Kegiatan k) async {
    final db = await database;
    await db.update(
      'kegiatan',
      k.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [k.id],
    );
    return k;
  }

  static Future<void> hapus(int id) async {
    final db = await database;
    await db.delete('kegiatan', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> ubahSelesai(Kegiatan k, bool selesai) async {
    final db = await database;
    await db.update(
      'kegiatan',
      {'selesai': selesai ? 1 : 0},
      where: 'id = ?',
      whereArgs: [k.id],
    );
  }

  static Future<List<Kegiatan>> pada(String tanggal) async {
    final db = await database;
    final rows = await db.query(
      'kegiatan',
      where: 'tanggal = ?',
      whereArgs: [tanggal],
      orderBy: 'selesai ASC, id DESC',
    );
    return rows.map(Kegiatan.fromMap).toList();
  }

  static Future<Ringkasan> ringkasan(String tanggal) async {
    final db = await database;
    final hasil = await db.rawQuery(
      '''
      SELECT COUNT(*) AS jumlah,
             COALESCE(SUM(selesai), 0) AS selesai,
             COALESCE(SUM(CASE WHEN tipe = 'pemasukan' THEN nominal END), 0) AS masuk,
             COALESCE(SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal END), 0) AS keluar
      FROM kegiatan
      WHERE tanggal = ?
      ''',
      [tanggal],
    );
    return _ringkasan(hasil.first);
  }

  static Ringkasan _ringkasan(Map<String, Object?> baris) {
    final masuk = (baris['masuk'] as num?)?.toInt() ?? 0;
    final keluar = (baris['keluar'] as num?)?.toInt() ?? 0;
    return Ringkasan(
      jumlahKegiatan: (baris['jumlah'] as num?)?.toInt() ?? 0,
      selesai: (baris['selesai'] as num?)?.toInt() ?? 0,
      pemasukan: masuk,
      pengeluaran: keluar,
      tabungan: masuk - keluar,
    );
  }

  static Future<List<KategoriTotal>> pengeluaranPerKategori(
    String tanggal,
  ) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT kategori, SUM(nominal) AS total
      FROM kegiatan
      WHERE tanggal = ? AND tipe = 'pengeluaran'
      GROUP BY kategori
      ORDER BY total DESC
      ''',
      [tanggal],
    );
    return [
      for (final r in rows)
        KategoriTotal(
          (r['kategori'] as String?) ?? '-',
          (r['total'] as num).toInt(),
        ),
    ];
  }

  static Future<LaporanHarian> laporanHarian(String tanggal) async {
    final hasil = await Future.wait([
      ringkasan(tanggal),
      pengeluaranPerKategori(tanggal),
    ]);
    return LaporanHarian(
      tanggal: tanggal,
      ringkasan: hasil[0] as Ringkasan,
      perKategori: hasil[1] as List<KategoriTotal>,
    );
  }

  /// Satu query agregasi untuk seluruh rentang, hari kosong diisi 0.
  static Future<List<HariLaporan>> rentang(
    DateTime mulaiDate,
    DateTime sampaiDate,
  ) async {
    final db = await database;
    final mulai = tanggalIso(mulaiDate);
    final akhir = tanggalIso(sampaiDate);
    final rows = await db.rawQuery(
      '''
      SELECT tanggal,
             COUNT(*) AS jumlah,
             COALESCE(SUM(selesai), 0) AS selesai,
             COALESCE(SUM(CASE WHEN tipe = 'pemasukan' THEN nominal END), 0) AS masuk,
             COALESCE(SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal END), 0) AS keluar
      FROM kegiatan
      WHERE tanggal BETWEEN ? AND ?
      GROUP BY tanggal
      ''',
      [mulai, akhir],
    );
    final perTanggal = <String, Ringkasan>{
      for (final r in rows) r['tanggal'] as String: _ringkasan(r),
    };
    final jumlahHari = sampaiDate.difference(mulaiDate).inDays + 1;
    return [
      for (var i = 0; i < jumlahHari; i++)
        () {
          final t = tanggalIso(mulaiDate.add(Duration(days: i)));
          return HariLaporan(t, perTanggal[t] ?? const Ringkasan());
        }(),
    ];
  }

  static Future<LaporanBulanan> laporanBulan(int tahun, int bulan) async {
    final awal = DateTime(tahun, bulan, 1);
    final akhir = DateTime(tahun, bulan + 1, 0);
    final hari = await rentang(awal, akhir);
    var total = const Ringkasan();
    for (final h in hari) {
      total = total.tambah(h.ringkasan);
    }
    final perKategori = <String, int>{};
    for (final h in hari) {
      for (final k in await pengeluaranPerKategori(h.tanggal)) {
        perKategori.update(
          k.kategori,
          (v) => v + k.total,
          ifAbsent: () => k.total,
        );
      }
    }
    final daftar = perKategori.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return LaporanBulanan(
      tahun: tahun,
      bulan: bulan,
      ringkasan: total,
      perKategori: [for (final e in daftar) KategoriTotal(e.key, e.value)],
      jumlahHari: hari.length,
      hariTargetTercapai: 0,
    );
  }

  /// Pencarian judul + filter jenis untuk halaman Hari Ini.
  static Future<List<Kegiatan>> cari({
    String? kata,
    Tipe? tipe,
    int? kategoriId,
    String? tanggal,
  }) async {
    final db = await database;
    final syarat = <String>[];
    final args = <Object?>[];
    if (tanggal != null) {
      syarat.add('tanggal = ?');
      args.add(tanggal);
    }
    if (kata != null && kata.trim().isNotEmpty) {
      syarat.add('judul LIKE ?');
      args.add('%${kata.trim()}%');
    }
    if (tipe != null) {
      syarat.add('tipe = ?');
      args.add(tipe.name);
    }
    if (kategoriId != null) {
      syarat.add('kategori_id = ?');
      args.add(kategoriId);
    }
    final rows = await db.query(
      'kegiatan',
      where: syarat.isEmpty ? null : syarat.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'tanggal DESC, selesai ASC, id DESC',
    );
    return rows.map(Kegiatan.fromMap).toList();
  }

  static Future<void> hapusSemua() async {
    final db = await database;
    await db.delete('kegiatan');
  }

  /// Kategori mode lokal: daftar tetap dari Pertemuan 7.
  static Future<List<Kategori>> daftarKategori() async => kategoriBawaan;
}
