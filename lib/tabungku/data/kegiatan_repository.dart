import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/kegiatan.dart';
import '../models/kategori.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/kategori_api.dart';
import '../services/kegiatan_api.dart';
import '../services/laporan_api.dart';
import 'cache_client.dart';
import 'db_helper.dart';

/// Naik setiap kali data berubah. Halaman yang menampilkan data mendengarkan
/// notifier ini lalu memuat ulang datanya.
final versiData = ValueNotifier<int>(0);

/// Kontrak sumber data kegiatan. Halaman hanya mengenal kelas abstrak ini,
/// sehingga sumber data (SQLite atau API) dapat ditukar tanpa mengubah UI.
abstract class KegiatanRepository {
  Future<List<Kegiatan>> pada(String tanggal);
  Future<Ringkasan> ringkasan(String tanggal);
  Future<LaporanHarian> laporanHarian(String tanggal);
  Future<List<HariLaporan>> rentang(DateTime mulai, DateTime sampai);
  Future<LaporanBulanan> laporanBulanan(int tahun, int bulan);
  Future<List<Kegiatan>> cari({
    String? kata,
    Tipe? tipe,
    int? kategoriId,
    String? tanggal,
  });
  Future<List<Kategori>> daftarKategori();

  Future<Kegiatan> tambah(Kegiatan k);
  Future<Kegiatan> ubah(Kegiatan k);
  Future<void> setSelesai(Kegiatan k, bool selesai);
  Future<void> hapus(int id);

  Future<Kegiatan> unggahBukti(int id, List<int> isi, String namaBerkas);
  Future<Kegiatan> hapusBukti(int id);
}

/// Implementasi API: membungkus KegiatanApi dan LaporanApi dari Pertemuan 9.
class ApiKegiatanRepository implements KegiatanRepository {
  final KegiatanApi _kegiatan;
  final LaporanApi _laporan;
  final KategoriApi _kategori;

  ApiKegiatanRepository({
    http.Client? client,
    KegiatanApi? kegiatan,
    LaporanApi? laporan,
    KategoriApi? kategori,
  }) : _kegiatan = kegiatan ?? KegiatanApi(client: client),
       _laporan = laporan ?? LaporanApi(client: client),
       _kategori = kategori ?? KategoriApi(client: client);

  @override
  Future<List<Kegiatan>> pada(String tanggal) =>
      _kegiatan.daftar(tanggal: tanggal);

  @override
  Future<Ringkasan> ringkasan(String tanggal) async =>
      (await _laporan.harian(tanggal)).ringkasan;

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) =>
      _laporan.harian(tanggal);

  @override
  Future<List<HariLaporan>> rentang(DateTime mulai, DateTime sampai) =>
      _laporan.rentang(mulai, sampai);

  @override
  Future<LaporanBulanan> laporanBulanan(int tahun, int bulan) =>
      _laporan.bulanan(tahun, bulan);

  @override
  Future<List<Kegiatan>> cari({
    String? kata,
    Tipe? tipe,
    int? kategoriId,
    String? tanggal,
  }) => _kegiatan.daftar(
    tanggal: tanggal,
    tipe: tipe,
    q: kata,
    kategoriId: kategoriId,
  );

  @override
  Future<List<Kategori>> daftarKategori() => _kategori.daftar();

  @override
  Future<Kegiatan> tambah(Kegiatan k) async {
    final hasil = await _kegiatan.tambah(k);
    versiData.value++;
    return hasil;
  }

  @override
  Future<Kegiatan> ubah(Kegiatan k) async {
    final hasil = await _kegiatan.ubah(k.id!, k);
    versiData.value++;
    return hasil;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await _kegiatan.setSelesai(k.id!, selesai);
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await _kegiatan.hapus(id);
    versiData.value++;
  }

  @override
  Future<Kegiatan> unggahBukti(
    int id,
    List<int> isi,
    String namaBerkas,
  ) async {
    final hasil = await _kegiatan.unggahBukti(id, isi, namaBerkas);
    versiData.value++;
    return hasil;
  }

  @override
  Future<Kegiatan> hapusBukti(int id) async {
    final hasil = await _kegiatan.hapusBukti(id);
    versiData.value++;
    return hasil;
  }
}

/// Implementasi SQLite: membungkus DbHelper Pertemuan 7.
class SqliteKegiatanRepository implements KegiatanRepository {
  @override
  Future<List<Kegiatan>> pada(String tanggal) => DbHelper.pada(tanggal);

  @override
  Future<Ringkasan> ringkasan(String tanggal) => DbHelper.ringkasan(tanggal);

  @override
  Future<LaporanHarian> laporanHarian(String tanggal) =>
      DbHelper.laporanHarian(tanggal);

  @override
  Future<List<HariLaporan>> rentang(DateTime mulai, DateTime sampai) =>
      DbHelper.rentang(mulai, sampai);

  @override
  Future<LaporanBulanan> laporanBulanan(int tahun, int bulan) =>
      DbHelper.laporanBulan(tahun, bulan);

  @override
  Future<List<Kegiatan>> cari({
    String? kata,
    Tipe? tipe,
    int? kategoriId,
    String? tanggal,
  }) => DbHelper.cari(
    kata: kata,
    tipe: tipe,
    kategoriId: kategoriId,
    tanggal: tanggal,
  );

  @override
  Future<List<Kategori>> daftarKategori() => DbHelper.daftarKategori();

  @override
  Future<Kegiatan> tambah(Kegiatan k) async {
    final hasil = await DbHelper.tambah(k);
    versiData.value++;
    return hasil;
  }

  @override
  Future<Kegiatan> ubah(Kegiatan k) async {
    final hasil = await DbHelper.ubah(k);
    versiData.value++;
    return hasil;
  }

  @override
  Future<void> setSelesai(Kegiatan k, bool selesai) async {
    await DbHelper.ubahSelesai(k, selesai);
    versiData.value++;
  }

  @override
  Future<void> hapus(int id) async {
    await DbHelper.hapus(id);
    versiData.value++;
  }

  @override
  Future<Kegiatan> unggahBukti(
    int id,
    List<int> isi,
    String namaBerkas,
  ) async {
    throw const ApiException(
      'Bukti struk hanya tersedia saat memakai server',
    );
  }

  @override
  Future<Kegiatan> hapusBukti(int id) async {
    throw const ApiException(
      'Bukti struk hanya tersedia saat memakai server',
    );
  }
}

KegiatanRepository? _repo;

/// Repository yang sedang dipakai aplikasi. Test dapat menggantinya dengan
/// repository palsu.
KegiatanRepository get repo =>
    _repo ??= (modeDataAktif == 'lokal'
        ? SqliteKegiatanRepository()
        : ApiKegiatanRepository(client: CacheClient(ApiClient())));

set repo(KegiatanRepository nilai) => _repo = nilai;

/// Mengosongkan repository saat mode data berubah (entry point).
void aturUlangRepo() => _repo = null;
