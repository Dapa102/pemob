import 'package:flutter/material.dart';

import '../config/fitur.dart';
import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../state/pengaturan.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import '../widgets/kegiatan_tile.dart';
import '../widgets/ringkasan_card.dart';
import 'form_kegiatan_page.dart';

class _TampilanHari {
  final Ringkasan ringkasan;
  final List<Kegiatan> kegiatan;
  final bool hasilCari;

  const _TampilanHari(this.ringkasan, this.kegiatan, this.hasilCari);
}

/// Tab pertama: ringkasan dan daftar kegiatan hari ini.
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  final _pencarian = TextEditingController();
  late String _tanggal;
  late Future<_TampilanHari> _future;
  Tipe? _filterTipe;
  bool _pernahMuat = false;

  /// Perubahan centang yang langsung ditampilkan sebelum server membalas.
  /// Bila PATCH gagal, nilai dihapus dan data dimuat ulang dari server.
  final Map<int, bool> _selesaiSementara = {};

  bool get _adaFilter =>
      _pencarian.text.trim().isNotEmpty || _filterTipe != null;

  @override
  void initState() {
    super.initState();
    _tanggal = tanggalIso(DateTime.now());
    _future = _ambil();
    versiData.addListener(_muat);
  }

  @override
  void dispose() {
    versiData.removeListener(_muat);
    _pencarian.dispose();
    super.dispose();
  }

  void _muat() {
    if (!mounted) return;
    setState(() {
      _pernahMuat = true;
      _future = _ambil();
    });
  }

  Future<_TampilanHari> _ambil() async {
    // Dua request dikirim bersamaan, bukan berurutan.
    final hasil = await Future.wait([
      _adaFilter
          ? repo.cari(
              tanggal: _tanggal,
              kata: _pencarian.text,
              tipe: _filterTipe,
            )
          : repo.pada(_tanggal),
      repo.ringkasan(_tanggal),
    ]);
    return _TampilanHari(
      hasil[1] as Ringkasan,
      hasil[0] as List<Kegiatan>,
      _adaFilter,
    );
  }

  Future<void> _tarikSegarkan() async {
    _muat();
    try {
      await _future;
    } catch (_) {
      // Galat sudah ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _ubahSelesai(Kegiatan k, bool nilai) async {
    final id = k.id;
    if (id == null) return;
    setState(() => _selesaiSementara[id] = nilai);
    try {
      await repo.setSelesai(k, nilai);
      if (mounted) setState(() => _selesaiSementara.remove(id));
    } catch (e) {
      if (!mounted) return;
      setState(() => _selesaiSementara.remove(id));
      tampilkanGalat(context, e);
      _muat();
    }
  }

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      await aksi();
    } catch (e) {
      if (mounted) tampilkanGalat(context, e);
    }
  }

  Future<void> _bukaForm([Kegiatan? kegiatan]) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormKegiatanPage(kegiatan: kegiatan)),
    );
  }

  Future<void> _konfirmasiHapus(Kegiatan k) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kegiatan?'),
        content: Text('"${k.judul}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin == true) {
      await _jalankan(() => repo.hapus(k.id!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FutureBuilder<_TampilanHari>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !_pernahMuat) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return GalatView(galat: snapshot.error!, onCobaLagi: _muat);
        }
        final data = snapshot.data ??
            const _TampilanHari(Ringkasan(), [], false);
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
              if (fiturAktif.pencarian) ...[
                _PencarianFilter(
                  controller: _pencarian,
                  tipe: _filterTipe,
                  onCari: (_) => _muat(),
                  onTipe: (t) {
                    setState(() => _filterTipe = t);
                    _muat();
                  },
                  onBersihkan: () {
                    _pencarian.clear();
                    setState(() => _filterTipe = null);
                    _muat();
                  },
                ),
                const SizedBox(height: 8),
              ],
              RingkasanCard(
                ringkasan: data.ringkasan,
                target: targetTabungan.value,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      data.hasilCari ? 'Hasil pencarian' : 'Kegiatan hari ini',
                      style: tema.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    '${data.kegiatan.length} kegiatan',
                    style: tema.textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${namaHari(_tanggal)}, ${formatTanggalPanjang(_tanggal)}',
                style: tema.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              if (data.kegiatan.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          data.hasilCari
                              ? Icons.search_off
                              : Icons.event_available,
                          size: 48,
                          color: tema.colorScheme.outline,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          data.hasilCari
                              ? 'Tidak ada kegiatan yang cocok.'
                              : 'Belum ada kegiatan hari ini.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tekan tombol + untuk menambah kegiatan.',
                          textAlign: TextAlign.center,
                          style: tema.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final k in data.kegiatan)
                  KegiatanTile(
                    kegiatan: _selesaiSementara.containsKey(k.id)
                        ? k.copyWith(selesai: _selesaiSementara[k.id])
                        : k,
                    onSelesai: (nilai) => _ubahSelesai(k, nilai),
                    onUbah: () => _bukaForm(k),
                    onHapus: () => _konfirmasiHapus(k),
                  ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}

class _PencarianFilter extends StatelessWidget {
  final TextEditingController controller;
  final Tipe? tipe;
  final ValueChanged<String> onCari;
  final ValueChanged<Tipe?> onTipe;
  final VoidCallback onBersihkan;

  const _PencarianFilter({
    required this.controller,
    required this.tipe,
    required this.onCari,
    required this.onTipe,
    required this.onBersihkan,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              onChanged: onCari,
              decoration: InputDecoration(
                hintText: 'Cari nama kegiatan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: onBersihkan,
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua jenis'),
                  selected: tipe == null,
                  onSelected: (_) => onTipe(null),
                ),
                for (final t in Tipe.values)
                  ChoiceChip(
                    label: Text(t.singkat),
                    selected: tipe == t,
                    onSelected: (_) => onTipe(t),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
