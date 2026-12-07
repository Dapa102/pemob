import 'package:flutter/material.dart';

import '../models/pengumuman.dart';
import '../services/pengumuman_api.dart';
import '../state/sesi.dart';
import '../widgets/banner_offline.dart';
import 'beranda_page.dart';
import 'form_kegiatan_page.dart';
import 'laporan_page.dart';
import 'pengaturan_page.dart';

/// Kerangka utama setelah login: tiga tab + banner offline/pengumuman.
class ShellPage extends StatefulWidget {
  final String judul;

  const ShellPage({super.key, this.judul = 'TabungKu'});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0;
  bool _pengumumanDitutup = false;
  late Future<List<Pengumuman>> _pengumuman;

  static const _judulTab = ['Hari Ini', 'Laporan', 'Pengaturan'];

  @override
  void initState() {
    super.initState();
    _pengumuman = PengumumanApi().daftar();
  }

  void _bukaForm() {
    Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const FormKegiatanPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = pengguna.value;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.judul} · ${_judulTab[_index]}'),
        actions: [
          if (p != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: CircleAvatar(
                radius: 17,
                child: Text(
                  p.inisial,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          const BannerOffline(),
          if (!_pengumumanDitutup)
            FutureBuilder<List<Pengumuman>>(
              future: _pengumuman,
              builder: (context, snapshot) {
                final daftar = snapshot.data;
                if (daftar == null || daftar.isEmpty) {
                  return const SizedBox.shrink();
                }
                final item = daftar.first;
                return Material(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    child: Row(
                      children: [
                        const Icon(Icons.campaign_outlined),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.judul,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                item.isi,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup pengumuman',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () =>
                              setState(() => _pengumumanDitutup = true),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: const [
                BerandaPage(),
                LaporanPage(),
                PengaturanPage(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: _bukaForm,
              icon: const Icon(Icons.add),
              label: const Text('Kegiatan'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Hari Ini',
          ),
          NavigationDestination(
            icon: Icon(Icons.insert_chart_outlined),
            selectedIcon: Icon(Icons.insert_chart),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
