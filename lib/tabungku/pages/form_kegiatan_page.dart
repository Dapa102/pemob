import 'package:flutter/material.dart';

import '../config/fitur.dart';
import '../data/kegiatan_repository.dart';
import '../models/kategori.dart';
import '../models/kegiatan.dart';
import '../utils/format.dart';
import '../widgets/bukti_struk.dart';
import '../widgets/galat_view.dart';

/// Form tambah/ubah kegiatan Pertemuan 10-14.
class FormKegiatanPage extends StatefulWidget {
  final Kegiatan? kegiatan;

  const FormKegiatanPage({super.key, this.kegiatan});

  @override
  State<FormKegiatanPage> createState() => _FormKegiatanPageState();
}

class _FormKegiatanPageState extends State<FormKegiatanPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judul;
  late final TextEditingController _nominal;
  late Tipe _tipe;
  Kategori? _kategori;
  late DateTime _tanggal;
  late Future<List<Kategori>> _daftarKategori;
  bool _menyimpan = false;
  String? _galatKategori;
  FotoBaru? _fotoBaru;
  bool _hapusFotoLama = false;

  bool get _ubah => widget.kegiatan != null;
  bool get _adaUang => _tipe != Tipe.tanpa;

  @override
  void initState() {
    super.initState();
    final k = widget.kegiatan;
    _judul = TextEditingController(text: k?.judul ?? '');
    _nominal = TextEditingController(
      text: (k == null || k.nominal == 0) ? '' : k.nominal.toString(),
    );
    _tipe = k?.tipe ?? Tipe.tanpa;
    _kategori = k == null
        ? (fiturAktif.kategoriDinamis ? null : kategoriBawaan.first)
        : (k.kategoriId == null
              ? kategoriDariNama(k.kategori)
              : kategoriBawaan
                    .where((e) => e.id == k.kategoriId)
                    .firstOrNull ??
                    (k.kategori != '-' ? Kategori(id: k.kategoriId!, nama: k.kategori) : null));
    _tanggal = k == null ? DateTime.now() : parseTanggalIso(k.tanggal);
    _daftarKategori = _muatKategori();
  }

  Future<List<Kategori>> _muatKategori() async {
    if (!fiturAktif.kategoriDinamis) return kategoriBawaan;
    final daftar = await repo.daftarKategori();
    // Kategori lama yang sudah dinonaktifkan tetap ditampilkan.
    final dipilih = _kategori;
    if (dipilih != null && !daftar.any((c) => c.id == dipilih.id)) {
      return [...daftar, dipilih];
    }
    return daftar;
  }

  void _muatUlangKategori() {
    setState(() => _daftarKategori = _muatKategori());
  }

  @override
  void dispose() {
    _judul.dispose();
    _nominal.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal kegiatan',
    );
    if (hasil == null) return;
    setState(() => _tanggal = hasil);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_tipe == Tipe.pengeluaran && _kategori == null) {
      setState(() => _galatKategori = 'Pilih kategori pengeluaran');
      return;
    }
    setState(() {
      _menyimpan = true;
      _galatKategori = null;
    });

    final data = Kegiatan(
      id: widget.kegiatan?.id,
      judul: _judul.text.trim(),
      tanggal: tanggalIso(_tanggal),
      selesai: widget.kegiatan?.selesai ?? false,
      tipe: _tipe,
      nominal: _adaUang ? int.parse(_nominal.text.trim()) : 0,
      kategoriId: _tipe == Tipe.pengeluaran ? _kategori?.id : null,
      kategori: _tipe == Tipe.pengeluaran ? (_kategori?.nama ?? '-') : '-',
      bukti: widget.kegiatan?.bukti,
    );

    final Kegiatan tersimpan;
    try {
      tersimpan = _ubah ? await repo.ubah(data) : await repo.tambah(data);
    } catch (e) {
      // Form tetap terbuka agar isian tidak hilang.
      if (mounted) {
        tampilkanGalat(context, e);
        setState(() => _menyimpan = false);
      }
      return;
    }

    // Foto diunggah SETELAH kegiatan tersimpan karena butuh id kegiatan.
    if (fiturAktif.buktiStruk) {
      try {
        final foto = _fotoBaru;
        if (_adaUang && foto != null) {
          await repo.unggahBukti(tersimpan.id!, foto.isi, foto.nama);
        } else if ((_hapusFotoLama || !_adaUang) &&
            widget.kegiatan?.bukti != null) {
          await repo.hapusBukti(tersimpan.id!);
        }
      } catch (e) {
        if (mounted) {
          tampilkanGalat(context, e);
        }
      }
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah Kegiatan' : 'Tambah Kegiatan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _judul,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nama kegiatan',
                hintText: 'Contoh: Makan siang',
                prefixIcon: Icon(Icons.edit_note),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: tema.colorScheme.outline),
                borderRadius: BorderRadius.circular(4),
              ),
              leading: const Icon(Icons.calendar_today),
              title: const Text('Tanggal'),
              subtitle: Text(
                '${namaHari(tanggalIso(_tanggal))}, '
                '${formatTanggalPanjang(tanggalIso(_tanggal))}',
              ),
              trailing: TextButton(
                onPressed: _pilihTanggal,
                child: const Text('Pilih'),
              ),
            ),
            const SizedBox(height: 16),
            Text('Jenis keuangan', style: tema.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<Tipe>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: Tipe.tanpa,
                  label: Text('Tanpa uang'),
                  icon: Icon(Icons.money_off),
                ),
                ButtonSegment(
                  value: Tipe.pemasukan,
                  label: Text('Masuk'),
                  icon: Icon(Icons.south_west),
                ),
                ButtonSegment(
                  value: Tipe.pengeluaran,
                  label: Text('Keluar'),
                  icon: Icon(Icons.north_east),
                ),
              ],
              selected: {_tipe},
              onSelectionChanged: (pilihan) {
                setState(() {
                  _tipe = pilihan.first;
                  if (_tipe == Tipe.tanpa) _nominal.clear();
                });
              },
            ),
            if (_adaUang) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _nominal,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  hintText: '15000',
                  prefixText: 'Rp ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (v) {
                  if (!_adaUang) return null;
                  if (v == null || v.trim().isEmpty) {
                    return 'Nominal wajib diisi';
                  }
                  final angka = int.tryParse(v.trim());
                  if (angka == null) return 'Nominal harus berupa angka';
                  if (angka <= 0) return 'Nominal harus lebih dari 0';
                  return null;
                },
              ),
            ],
            if (_tipe == Tipe.pengeluaran) ...[
              const SizedBox(height: 16),
              Text('Kategori pengeluaran', style: tema.textTheme.titleSmall),
              const SizedBox(height: 8),
              FutureBuilder<List<Kategori>>(
                future: _daftarKategori,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return TextButton.icon(
                      onPressed: _muatUlangKategori,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Gagal memuat kategori. Coba lagi'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }
                  final daftar = [...snapshot.data!];
                  final dipilih = _kategori;
                  if (dipilih != null &&
                      !daftar.any((c) => c.id == dipilih.id)) {
                    daftar.add(dipilih);
                  }
                  return Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final c in daftar)
                        ChoiceChip(
                          label: Text(c.nama),
                          selected: _kategori?.id == c.id,
                          onSelected: (_) {
                            setState(() {
                              _kategori = c;
                              _galatKategori = null;
                            });
                          },
                        ),
                    ],
                  );
                },
              ),
              if (_galatKategori != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _galatKategori!,
                    style: TextStyle(color: tema.colorScheme.error),
                  ),
                ),
            ],
            if (_adaUang && fiturAktif.buktiStruk) ...[
              const SizedBox(height: 16),
              BuktiStruk(
                urlLama: widget.kegiatan?.buktiUrl,
                fotoBaru: _fotoBaru,
                hapusLama: _hapusFotoLama,
                onPilih: (foto) => setState(() => _fotoBaru = foto),
                onHapus: () => setState(() {
                  _fotoBaru = null;
                  _hapusFotoLama = true;
                }),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              color: tema.colorScheme.surfaceContainerHighest,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Validasi ganda: form mencegah input salah dan backend '
                  'Pydantic juga memvalidasi aturan bisnis.',
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
