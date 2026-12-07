// Utilitas format bersama Pertemuan 10-14.

/// 15000 -> "15.000"; -25000 -> "-25.000".
String formatRupiah(int angka) {
  final negatif = angka < 0;
  final teks = angka.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return negatif ? '-$teks' : teks;
}

/// DateTime -> "yyyy-MM-dd".
String tanggalIso(DateTime t) {
  final y = t.year.toString().padLeft(4, '0');
  final m = t.month.toString().padLeft(2, '0');
  final d = t.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime parseTanggalIso(String t) => DateTime.parse(t);

/// "2026-10-06" -> "06 Oktober 2026".
String formatTanggalPanjang(String tanggal) {
  const bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final t = parseTanggalIso(tanggal);
  return '${t.day.toString().padLeft(2, '0')} '
      '${bulan[t.month - 1]} ${t.year}';
}

/// "2026-10-06" -> "Selasa".
String namaHari(String tanggal) {
  const hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  return hari[parseTanggalIso(tanggal).weekday - 1];
}

/// Label pendek untuk grafik: "06/10".
String labelPendek(String tanggal) {
  final t = parseTanggalIso(tanggal);
  return '${t.day.toString().padLeft(2, '0')}/'
      '${t.month.toString().padLeft(2, '0')}';
}

/// Jenis MIME berdasarkan ekstensi berkas.
String jenisGambar(String namaBerkas) {
  final nama = namaBerkas.toLowerCase();
  if (nama.endsWith('.png')) return 'image/png';
  if (nama.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
