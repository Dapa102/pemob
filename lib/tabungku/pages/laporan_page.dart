import 'package:flutter/material.dart';

import '../config/fitur.dart';
import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../state/pengaturan.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import '../widgets/kartu_bulanan.dart';
import '../widgets/ringkasan_card.dart';

class _DataLaporan {
  final LaporanHarian harian;
  final List<HariLaporan> rentang;
  final LaporanBulanan? bulanan;

  const _DataLaporan(this.harian, this.rentang, this.bulanan);
}

/// Tab kedua: laporan harian, kategori, grafik 7 hari, dan kartu bulanan.
class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  late String _tanggal;
  late DateTime _bulan;
  late Future<_DataLaporan> _future;
  bool _pernahMuat = false;

  @override
  void initState() {
    super.initState();
    final sekarang = DateTime.now();
    _tanggal = tanggalIso(sekarang);
    _bulan = DateTime(sekarang.year, sekarang.month);
    _future = _ambil();
    versiData.addListener(_muat);
  }

  @override
  void dispose() {
    versiData.removeListener(_muat);
    super.dispose();
  }

  Future<_DataLaporan> _ambil() async {
    final basis = parseTanggalIso(_tanggal);
    final awal = DateTime(basis.year, basis.month, basis.day - 6);
    final permintaan = <Future<Object>>[
      repo.laporanHarian(_tanggal),
      repo.rentang(awal, basis),
      if (fiturAktif.laporanBulanan) repo.laporanBulanan(_bulan.year, _bulan.month),
    ];
    final hasil = await Future.wait(permintaan);
    return _DataLaporan(
      hasil[0] as LaporanHarian,
      hasil[1] as List<HariLaporan>,
      fiturAktif.laporanBulanan ? hasil[2] as LaporanBulanan : null,
    );
  }

  void _muat() {
    if (!mounted) return;
    setState(() {
      _pernahMuat = true;
      _future = _ambil();
    });
  }

  Future<void> _tarikSegarkan() async {
    _muat();
    try {
      await _future;
    } catch (_) {
      // Galat ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: parseTanggalIso(_tanggal),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal laporan',
    );
    if (hasil == null) return;
    setState(() {
      _tanggal = tanggalIso(hasil);
      _bulan = DateTime(hasil.year, hasil.month);
    });
    _muat();
  }

  Future<void> _pilihBulan() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _bulan,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih bulan laporan (tanggal diabaikan)',
    );
    if (hasil == null) return;
    setState(() => _bulan = DateTime(hasil.year, hasil.month));
    _muat();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FutureBuilder<_DataLaporan>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !_pernahMuat) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return GalatView(galat: snapshot.error!, onCobaLagi: _muat);
        }
        final data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final laporan = data.harian;
        return RefreshIndicator(
          onRefresh: _tarikSegarkan,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event),
                  title: Text(formatTanggalPanjang(_tanggal)),
                  subtitle: Text(namaHari(_tanggal)),
                  trailing: TextButton(
                    onPressed: _pilihTanggal,
                    child: const Text('Tanggal'),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              RingkasanCard(
                ringkasan: laporan.ringkasan,
                target: targetTabungan.value,
              ),
              if (data.bulanan != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ringkasan bulan',
                        style: tema.textTheme.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: _pilihBulan,
                      child: const Text('Ganti bulan'),
                    ),
                  ],
                ),
                KartuBulanan(laporan: data.bulanan!),
              ],
              const SizedBox(height: 16),
              Text(
                'Pengeluaran per kategori',
                style: tema.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (laporan.perKategori.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada pengeluaran pada tanggal ini.'),
                  ),
                )
              else
                _DaftarKategori(data: laporan.perKategori),
              const SizedBox(height: 20),
              Text('Tujuh hari terakhir', style: tema.textTheme.titleMedium),
              const SizedBox(height: 8),
              _GrafikHari(data: data.rentang),
              const SizedBox(height: 24),
              Text(
                'Angka berasal dari query agregasi SQL di server. Mode lokal '
                'memakai query SQLite yang setara.',
                style: tema.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DaftarKategori extends StatelessWidget {
  final List<KategoriTotal> data;

  const _DaftarKategori({required this.data});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final maks = data.first.total == 0 ? 1 : data.first.total;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final e in data) ...[
              Row(
                children: [
                  Expanded(child: Text(e.kategori)),
                  Text(
                    'Rp ${formatRupiah(e.total)}',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: e.total / maks,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _GrafikHari extends StatelessWidget {
  final List<HariLaporan> data;

  const _GrafikHari({required this.data});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    if (data.every((h) => h.ringkasan.jumlahKegiatan == 0)) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Belum ada kegiatan pada tujuh hari ini.'),
        ),
      );
    }
    final nilaiMaks = data
        .map((h) => h.ringkasan.tabungan.abs())
        .fold<int>(1, (a, b) => a > b ? a : b);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final h in data)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 46,
                      child: Text(
                        labelPendek(h.tanggal),
                        style: tema.textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: h.ringkasan.tabungan.abs() / nilaiMaks,
                          minHeight: 10,
                          color: h.ringkasan.negatif
                              ? tema.colorScheme.error
                              : tema.colorScheme.primary,
                          backgroundColor:
                              tema.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 82,
                      child: Text(
                        'Rp ${formatRupiah(h.ringkasan.tabungan)}',
                        textAlign: TextAlign.right,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: h.ringkasan.negatif
                              ? tema.colorScheme.error
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total tabungan',
                    style: tema.textTheme.bodyMedium,
                  ),
                ),
                Text(
                  'Rp ${formatRupiah(data.fold<int>(0, (a, h) => a + h.ringkasan.tabungan))}',
                  style: tema.textTheme.titleSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
