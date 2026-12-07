import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Foto yang baru dipilih dari kamera/galeri, belum diunggah.
class FotoBaru {
  final Uint8List isi;
  final String nama;

  const FotoBaru(this.isi, this.nama);

  int get ukuranKb => (isi.lengthInBytes / 1024).ceil();
}

/// Bagian "Bukti struk" pada form: pratinjau, tombol kamera/galeri, dan hapus.
class BuktiStruk extends StatelessWidget {
  final String? urlLama;
  final FotoBaru? fotoBaru;
  final bool hapusLama;
  final ValueChanged<FotoBaru?> onPilih;
  final VoidCallback onHapus;

  const BuktiStruk({
    super.key,
    required this.urlLama,
    required this.fotoBaru,
    required this.hapusLama,
    required this.onPilih,
    required this.onHapus,
  });

  Future<void> _ambil(BuildContext context, ImageSource sumber) async {
    try {
      // Diperkecil di HP agar unggahan cepat dan di bawah batas 2 MB server.
      final f = await ImagePicker().pickImage(
        source: sumber,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (f == null) return; // pengguna membatalkan
      onPilih(FotoBaru(await f.readAsBytes(), f.name));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka kamera/galeri')),
      );
    }
  }

  void _lihat(BuildContext context, Widget gambar) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 5,
                child: Center(child: gambar),
              ),
            ),
            Positioned(
              top: 24,
              right: 16,
              child: IconButton.filledTonal(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final adaLama = urlLama != null && !hapusLama;
    final adaGambar = fotoBaru != null || adaLama;

    Widget? gambar;
    if (fotoBaru != null) {
      gambar = Image.memory(
        fotoBaru!.isi,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
      );
    } else if (adaLama) {
      gambar = Image.network(
        urlLama!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progres) => progres == null
            ? child
            : const Center(child: CircularProgressIndicator()),
        errorBuilder: (_, _, _) => const Icon(
          Icons.broken_image,
          size: 40,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bukti struk (opsional)', style: tema.textTheme.titleSmall),
        const SizedBox(height: 8),
        if (adaGambar)
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _lihat(context, gambar!),
              child: SizedBox(
                height: 180,
                width: double.infinity,
                child: gambar,
              ),
            ),
          ),
        if (fotoBaru != null)
          Text(
            '${fotoBaru!.nama} • ${fotoBaru!.ukuranKb} KB',
            style: tema.textTheme.bodySmall,
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              onPressed: () => _ambil(context, ImageSource.camera),
              icon: const Icon(Icons.photo_camera),
              label: const Text('Kamera'),
            ),
            OutlinedButton.icon(
              onPressed: () => _ambil(context, ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Galeri'),
            ),
            if (adaGambar)
              TextButton.icon(
                onPressed: onHapus,
                icon: Icon(Icons.delete_outline, color: tema.colorScheme.error),
                label: Text(
                  'Hapus foto',
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
          ],
        ),
        Text(
          'Foto diperkecil ke lebar maksimal 1280 px sebelum diunggah.',
          style: tema.textTheme.bodySmall,
        ),
      ],
    );
  }
}
