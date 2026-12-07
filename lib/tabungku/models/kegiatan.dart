import '../config/app_config.dart';

/// Jenis kegiatan. Disimpan sebagai teks di JSON dan SQLite.
enum Tipe { tanpa, pemasukan, pengeluaran }

extension TipeLabel on Tipe {
  String get label => switch (this) {
    Tipe.tanpa => 'Tidak melibatkan uang',
    Tipe.pemasukan => 'Pemasukan',
    Tipe.pengeluaran => 'Pengeluaran',
  };

  String get singkat => switch (this) {
    Tipe.tanpa => 'Tanpa uang',
    Tipe.pemasukan => 'Masuk',
    Tipe.pengeluaran => 'Keluar',
  };
}

/// Satu kegiatan pada tanggal tertentu.
///
/// Versi Pertemuan 10-14 menambahkan [kategoriId] dan [bukti]. Nama kategori
/// tetap disimpan agar daftar dapat ditampilkan tanpa request tambahan.
class Kegiatan {
  final int? id;
  final String judul;

  /// Format yyyy-MM-dd agar mudah dibandingkan dan dikirim ke API.
  final String tanggal;
  final bool selesai;
  final Tipe tipe;
  final int nominal;

  /// Hanya diisi untuk pengeluaran.
  final int? kategoriId;

  /// Nama kategori dari server (atau teks di SQLite).
  final String kategori;

  /// Path relatif foto bukti, misalnya "uploads/abc.jpg".
  final String? bukti;

  const Kegiatan({
    this.id,
    required this.judul,
    required this.tanggal,
    this.selesai = false,
    this.tipe = Tipe.tanpa,
    this.nominal = 0,
    this.kategoriId,
    this.kategori = '-',
    this.bukti,
  });

  Kegiatan copyWith({
    int? id,
    String? judul,
    String? tanggal,
    bool? selesai,
    Tipe? tipe,
    int? nominal,
    int? kategoriId,
    String? kategori,
    String? bukti,
    bool hapusBukti = false,
  }) {
    return Kegiatan(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      tanggal: tanggal ?? this.tanggal,
      selesai: selesai ?? this.selesai,
      tipe: tipe ?? this.tipe,
      nominal: nominal ?? this.nominal,
      kategoriId: kategoriId ?? this.kategoriId,
      kategori: kategori ?? this.kategori,
      bukti: hapusBukti ? null : (bukti ?? this.bukti),
    );
  }

  /// JSON untuk POST/PUT. Nama kategori tidak dikirim; server hanya
  /// membutuhkan kategori_id.
  Map<String, Object?> toJson() => {
    'judul': judul,
    'tanggal': tanggal,
    'selesai': selesai,
    'tipe': tipe.name,
    'nominal': nominal,
    'kategori_id': kategoriId,
  };

  factory Kegiatan.fromJson(Map<String, dynamic> j) => Kegiatan(
    id: j['id'] as int,
    judul: j['judul'] as String,
    tanggal: j['tanggal'] as String,
    selesai: j['selesai'] as bool? ?? false,
    tipe: Tipe.values.byName(j['tipe'] as String? ?? 'tanpa'),
    nominal: (j['nominal'] as num?)?.toInt() ?? 0,
    kategoriId: (j['kategori_id'] as num?)?.toInt(),
    kategori: j['kategori'] as String? ?? '-',
    bukti: j['bukti'] as String?,
  );

  /// Konversi ke Map SQLite. Boolean disimpan sebagai 0/1.
  Map<String, Object?> toMap() => {
    'id': id,
    'judul': judul,
    'tanggal': tanggal,
    'selesai': selesai ? 1 : 0,
    'tipe': tipe.name,
    'nominal': nominal,
    'kategori_id': kategoriId,
    'kategori': kategori,
    'bukti': bukti,
  };

  factory Kegiatan.fromMap(Map<String, Object?> m) => Kegiatan(
    id: m['id'] as int,
    judul: m['judul'] as String,
    tanggal: m['tanggal'] as String,
    selesai: (m['selesai'] as num).toInt() == 1,
    tipe: Tipe.values.byName(m['tipe'] as String),
    nominal: (m['nominal'] as num).toInt(),
    kategoriId: (m['kategori_id'] as num?)?.toInt(),
    kategori: (m['kategori'] as String?) ?? '-',
    bukti: m['bukti'] as String?,
  );

  /// URL lengkap foto. Disusun di klien karena alamat API berbeda di setiap
  /// perangkat (10.0.2.2, IP laptop, atau domain produksi).
  String? get buktiUrl =>
      bukti == null ? null : '${apiUrl.value.replaceAll(RegExp(r'/$'), '')}/$bukti';
}

/// Total satu kategori pengeluaran.
class KategoriTotal {
  final String kategori;
  final int total;

  const KategoriTotal(this.kategori, this.total);

  factory KategoriTotal.fromJson(Map<String, dynamic> j) => KategoriTotal(
    j['kategori'] as String,
    (j['total'] as num).toInt(),
  );
}

/// Angka ringkasan satu hari.
class Ringkasan {
  final int jumlahKegiatan;
  final int selesai;
  final int pemasukan;
  final int pengeluaran;
  final int tabungan;

  const Ringkasan({
    this.jumlahKegiatan = 0,
    this.selesai = 0,
    this.pemasukan = 0,
    this.pengeluaran = 0,
    int? tabungan,
  }) : tabungan = tabungan ?? (pemasukan - pengeluaran);

  bool get negatif => tabungan < 0;

  factory Ringkasan.fromJson(Map<String, dynamic> j) => Ringkasan(
    jumlahKegiatan: (j['jumlah_kegiatan'] as num?)?.toInt() ?? 0,
    selesai: (j['selesai'] as num?)?.toInt() ?? 0,
    pemasukan: (j['pemasukan'] as num?)?.toInt() ?? 0,
    pengeluaran: (j['pengeluaran'] as num?)?.toInt() ?? 0,
    tabungan: (j['tabungan'] as num?)?.toInt(),
  );

  Ringkasan tambah(Ringkasan lain) => Ringkasan(
    jumlahKegiatan: jumlahKegiatan + lain.jumlahKegiatan,
    selesai: selesai + lain.selesai,
    pemasukan: pemasukan + lain.pemasukan,
    pengeluaran: pengeluaran + lain.pengeluaran,
  );
}

/// Data lengkap satu hari: ringkasan + daftar kegiatan.
class DataHari {
  final Ringkasan ringkasan;
  final List<Kegiatan> kegiatan;

  const DataHari({required this.ringkasan, required this.kegiatan});
}

/// Laporan satu hari beserta rincian pengeluaran per kategori.
class LaporanHarian {
  final String tanggal;
  final Ringkasan ringkasan;
  final List<KategoriTotal> perKategori;

  const LaporanHarian({
    required this.tanggal,
    required this.ringkasan,
    this.perKategori = const [],
  });

  factory LaporanHarian.fromJson(Map<String, dynamic> j) => LaporanHarian(
    tanggal: j['tanggal'] as String,
    ringkasan: Ringkasan.fromJson(j),
    perKategori: [
      for (final e in (j['per_kategori'] as List<dynamic>? ?? []))
        KategoriTotal.fromJson(e as Map<String, dynamic>),
    ],
  );
}

/// Ringkasan satu hari di dalam rentang.
class HariLaporan {
  final String tanggal;
  final Ringkasan ringkasan;

  const HariLaporan(this.tanggal, this.ringkasan);

  factory HariLaporan.fromJson(Map<String, dynamic> j) => HariLaporan(
    j['tanggal'] as String,
    Ringkasan.fromJson(j),
  );
}

/// Laporan satu bulan (tugas Pertemuan 13).
class LaporanBulanan {
  final int tahun;
  final int bulan;
  final Ringkasan ringkasan;
  final List<KategoriTotal> perKategori;
  final int jumlahHari;
  final int hariTargetTercapai;

  const LaporanBulanan({
    required this.tahun,
    required this.bulan,
    required this.ringkasan,
    this.perKategori = const [],
    this.jumlahHari = 0,
    this.hariTargetTercapai = 0,
  });

  factory LaporanBulanan.fromJson(Map<String, dynamic> j) => LaporanBulanan(
    tahun: j['tahun'] as int,
    bulan: j['bulan'] as int,
    ringkasan: Ringkasan(
      jumlahKegiatan: (j['jumlah_kegiatan'] as num?)?.toInt() ?? 0,
      selesai: (j['selesai'] as num?)?.toInt() ?? 0,
      pemasukan: (j['pemasukan'] as num?)?.toInt() ?? 0,
      pengeluaran: (j['pengeluaran'] as num?)?.toInt() ?? 0,
      tabungan: (j['tabungan'] as num?)?.toInt(),
    ),
    perKategori: [
      for (final e in (j['per_kategori'] as List<dynamic>? ?? []))
        KategoriTotal.fromJson(e as Map<String, dynamic>),
    ],
    jumlahHari: (j['jumlah_hari'] as num?)?.toInt() ?? 0,
    hariTargetTercapai: (j['hari_target_tercapai'] as num?)?.toInt() ?? 0,
  );
}
