/// Kategori pengeluaran yang dikelola admin lewat dashboard Filament.
class Kategori {
  final int id;
  final String nama;

  const Kategori({required this.id, required this.nama});

  factory Kategori.fromJson(Map<String, dynamic> j) => Kategori(
    id: (j['id'] as num).toInt(),
    nama: j['nama'] as String,
  );

  Map<String, Object?> toJson() => {'id': id, 'nama': nama};

  @override
  bool operator ==(Object other) =>
      other is Kategori && other.id == id && other.nama == nama;

  @override
  int get hashCode => Object.hash(id, nama);
}

/// Kategori bawaan yang dipakai mode SQLite (Pertemuan 7/10).
///
/// Id-nya sengaja sama dengan data awal migrasi 0003 agar kegiatan mode lokal
/// tetap dapat dipetakan saat sumber data ditukar.
const kategoriBawaan = [
  Kategori(id: 1, nama: 'Makan'),
  Kategori(id: 2, nama: 'Transport'),
  Kategori(id: 3, nama: 'Belajar'),
  Kategori(id: 4, nama: 'Hiburan'),
  Kategori(id: 5, nama: 'Lainnya'),
];

/// Mencari kategori bawaan berdasarkan nama.
Kategori? kategoriDariNama(String? nama) {
  if (nama == null || nama == '-') return null;
  for (final k in kategoriBawaan) {
    if (k.nama == nama) return k;
  }
  return null;
}
