/// Pengguna aplikasi mobile yang sedang login.
///
/// Profil disimpan di secure storage bersama token agar aplikasi dapat dibuka
/// dalam keadaan login tanpa menunggu jaringan.
class Pengguna {
  final int id;
  final String nama;
  final String email;
  final int targetHarian;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    required this.targetHarian,
  });

  String get inisial {
    final bagian = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (bagian.isEmpty) return '?';
    if (bagian.length == 1) return bagian.first.substring(0, 1).toUpperCase();
    return (bagian.first.substring(0, 1) + bagian.last.substring(0, 1))
        .toUpperCase();
  }

  Pengguna copyWith({String? nama, String? email, int? targetHarian}) =>
      Pengguna(
        id: id,
        nama: nama ?? this.nama,
        email: email ?? this.email,
        targetHarian: targetHarian ?? this.targetHarian,
      );

  factory Pengguna.fromJson(Map<String, dynamic> j) => Pengguna(
    id: j['id'] as int,
    nama: j['nama'] as String,
    email: j['email'] as String,
    targetHarian: (j['target_harian'] as num?)?.toInt() ?? 20000,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'nama': nama,
    'email': email,
    'target_harian': targetHarian,
  };
}
