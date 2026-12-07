/// Pengumuman dari admin yang tampil sebagai banner di aplikasi.
///
/// Fitur proyek akhir Pertemuan 14.
class Pengumuman {
  final int id;
  final String judul;
  final String isi;
  final String mulai;
  final String selesai;

  const Pengumuman({
    required this.id,
    required this.judul,
    required this.isi,
    required this.mulai,
    required this.selesai,
  });

  factory Pengumuman.fromJson(Map<String, dynamic> j) => Pengumuman(
    id: j['id'] as int,
    judul: j['judul'] as String,
    isi: j['isi'] as String,
    mulai: j['mulai'] as String,
    selesai: j['selesai'] as String,
  );
}
