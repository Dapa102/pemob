import 'package:flutter/material.dart';

import '../models/kegiatan.dart';
import '../utils/format.dart';

/// Kartu "Bulan ini" pada halaman Laporan (tugas Pertemuan 13).
class KartuBulanan extends StatelessWidget {
  final LaporanBulanan laporan;

  const KartuBulanan({super.key, required this.laporan});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final r = laporan.ringkasan;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month),
                const SizedBox(width: 8),
                Text(
                  'Bulan ${laporan.bulan}/${laporan.tahun}',
                  style: tema.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tabungan Rp ${formatRupiah(r.tabungan)}',
              style: tema.textTheme.headlineSmall?.copyWith(
                color: r.negatif ? tema.colorScheme.error : null,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pemasukan Rp ${formatRupiah(r.pemasukan)} • '
              'Pengeluaran Rp ${formatRupiah(r.pengeluaran)}',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text(
              'Target harian tercapai ${laporan.hariTargetTercapai} '
              'dari ${laporan.jumlahHari} hari',
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: laporan.jumlahHari == 0
                    ? 0
                    : laporan.hariTargetTercapai / laporan.jumlahHari,
                minHeight: 10,
              ),
            ),
            if (laporan.perKategori.isNotEmpty) ...[
              const Divider(height: 24),
              for (final k in laporan.perKategori)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(child: Text(k.kategori)),
                      Text('Rp ${formatRupiah(k.total)}'),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
