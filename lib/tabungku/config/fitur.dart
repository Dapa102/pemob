/// Saklar fitur per pertemuan.
///
/// Satu basis kode dipakai Pertemuan 10-14 agar tidak ada duplikasi besar.
/// Entry point setiap pertemuan menyalakan fitur yang sesuai modul.
class FiturAplikasi {
  final bool kategoriDinamis;
  final bool buktiStruk;
  final bool laporanBulanan;
  final bool cacheOffline;
  final bool pencarian;
  final bool pengumuman;

  const FiturAplikasi({
    this.kategoriDinamis = false,
    this.buktiStruk = false,
    this.laporanBulanan = false,
    this.cacheOffline = false,
    this.pencarian = false,
    this.pengumuman = false,
  });
}

/// Fitur yang aktif pada aplikasi yang sedang berjalan.
FiturAplikasi fiturAktif = const FiturAplikasi();
