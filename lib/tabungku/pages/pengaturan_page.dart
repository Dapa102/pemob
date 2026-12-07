import 'package:flutter/material.dart';

import '../../pertemuan8/pages/pengaturan_api_page.dart';
import '../../pertemuan8/pages/status_server_page.dart';
import '../config/app_config.dart';
import '../config/fitur.dart';
import '../data/db_helper.dart';
import '../data/kegiatan_repository.dart';
import '../services/api_exception.dart';
import '../services/auth_api.dart';
import '../state/pengaturan.dart';
import '../state/sesi.dart';
import '../utils/format.dart';

/// Tab ketiga: akun, target, tampilan, alamat API, dan keluar.
class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  bool _menghapus = false;

  @override
  void initState() {
    super.initState();
    if (modeDataAktif == 'api') {
      pengguna.addListener(_sesuaikanTarget);
      _sesuaikanTarget();
    }
  }

  @override
  void dispose() {
    pengguna.removeListener(_sesuaikanTarget);
    super.dispose();
  }

  void _sesuaikanTarget() {
    final p = pengguna.value;
    if (p != null) targetTabungan.value = p.targetHarian;
  }

  Future<void> _ubahTarget(int nilai, int lama) async {
    if (modeDataAktif == 'lokal') {
      await simpanTarget(nilai);
      return;
    }
    final api = AuthApi();
    try {
      final p = await api.ubahTarget(nilai);
      targetTabungan.value = p.targetHarian;
      await simpanTarget(p.targetHarian);
    } catch (e) {
      targetTabungan.value = lama;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException
                ? 'Gagal menyimpan target: ${e.pesan}'
                : 'Gagal menyimpan target ke server.',
          ),
        ),
      );
    } finally {
      api.tutup();
    }
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Sesi dan cache offline akan dihapus. Data di server tetap aman.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    await hapusSesi();
  }

  Future<void> _resetData() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua data lokal?'),
        content: const Text(
          'Seluruh kegiatan mode SQLite akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus semua'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    setState(() => _menghapus = true);
    await DbHelper.hapusSemua();
    versiData.value++;
    if (!mounted) return;
    setState(() => _menghapus = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Semua data lokal sudah dihapus.')),
    );
  }

  Future<void> _ubahAlamat(BuildContext context) async {
    final hasil = await showDialog<String>(
      context: context,
      builder: (_) => DialogAlamatApi(awal: apiUrl.value),
    );
    if (hasil == null || !context.mounted) return;
    await simpanApiUrl(hasil);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Alamat API disimpan: $hasil')));
  }

  Future<void> _gantiPassword() async {
    final lama = TextEditingController();
    final baru = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ganti Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: lama,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password lama'),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: baru,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password baru (minimal 8)',
                ),
                validator: (v) {
                  if (v == null || v.length < 8) return 'Minimal 8 karakter';
                  if (!RegExp(r'[A-Za-z]').hasMatch(v)) {
                    return 'Harus memuat huruf';
                  }
                  if (!RegExp(r'[0-9]').hasMatch(v)) {
                    return 'Harus memuat angka';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (berhasil != true) return;
    final api = AuthApi();
    try {
      await api.gantiPassword(lama.text, baru.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password berhasil diganti.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    } finally {
      api.tutup();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final p = pengguna.value;
    return ListenableBuilder(
      listenable: Listenable.merge([
        temaMode,
        warnaSeed,
        targetTabungan,
        pengguna,
      ]),
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (p != null)
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(p.inisial)),
                  title: Text(p.nama),
                  subtitle: Text(p.email),
                  trailing: TextButton.icon(
                    onPressed: _keluar,
                    icon: const Icon(Icons.logout),
                    label: const Text('Keluar'),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text('Target tabungan harian', style: tema.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Rp ${formatRupiah(targetTabungan.value)}',
              style: tema.textTheme.headlineSmall?.copyWith(
                color: tema.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            Slider(
              value: targetTabungan.value.clamp(0, 100000).toDouble(),
              min: 0,
              max: 100000,
              divisions: 20,
              label: 'Rp ${formatRupiah(targetTabungan.value)}',
              onChanged: (v) => targetTabungan.value = v.round(),
              onChangeEnd: (v) {
                final lama = p?.targetHarian ?? targetTabungan.value;
                _ubahTarget(v.round(), lama);
              },
            ),
            Text(
              modeDataAktif == 'api'
                  ? 'Target disimpan di akun server (tugas Pertemuan 11).'
                  : 'Target disimpan di perangkat (mode SQLite).',
              style: tema.textTheme.bodySmall,
            ),
            const Divider(height: 32),
            Text('Tampilan', style: tema.textTheme.titleMedium),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                temaMode.value == ThemeMode.dark
                    ? Icons.dark_mode
                    : Icons.light_mode,
              ),
              title: const Text('Mode gelap'),
              subtitle: const Text('Tersimpan setelah aplikasi ditutup'),
              value: temaMode.value == ThemeMode.dark,
              onChanged: simpanGelap,
            ),
            const SizedBox(height: 8),
            Text('Warna tema', style: tema.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final c in pilihanWarna)
                  GestureDetector(
                    onTap: () => simpanWarna(c),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: c,
                      child: warnaSeed.value == c
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const Divider(height: 32),
            Text('Server', style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Alamat API'),
                subtitle: Text(apiUrl.value),
                trailing: const Icon(Icons.edit),
                onTap: () => _ubahAlamat(context),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: const Text('Status server'),
                subtitle: const Text('Periksa API dan database'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StatusServerPage(),
                  ),
                ),
              ),
            ),
            if (modeDataAktif == 'api')
              Card(
                child: ListTile(
                  leading: const Icon(Icons.password),
                  title: const Text('Ganti password'),
                  subtitle: const Text('Latihan Pertemuan 10'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _gantiPassword,
                ),
              ),
            if (modeDataAktif == 'lokal')
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.delete_forever,
                    color: tema.colorScheme.error,
                  ),
                  title: const Text('Hapus semua kegiatan lokal'),
                  subtitle: const Text('Tidak dapat dibatalkan'),
                  trailing: _menghapus
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _menghapus ? null : _resetData,
                ),
              ),
            const SizedBox(height: 16),
            if (fiturAktif.cacheOffline)
              Card(
                color: tema.colorScheme.surfaceContainerHighest,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Mode offline: respons GET disimpan per akun. Saat server '
                    'tidak dapat dihubungi, data tersimpan ditampilkan dengan '
                    'banner peringatan.',
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              'TabungKu · Praktikum Flutter Lanjutan\n'
              'Dafa Rafi Nurwansyah - 20240801157',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}
