import 'package:flutter/material.dart';

import '../config/app_config.dart';

/// Banner "Offline: menampilkan data tersimpan".
class BannerOffline extends StatelessWidget {
  const BannerOffline({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DateTime?>(
      valueListenable: statusOffline,
      builder: (context, waktu, _) {
        if (waktu == null) return const SizedBox.shrink();
        final jam =
            '${waktu.hour.toString().padLeft(2, '0')}:'
            '${waktu.minute.toString().padLeft(2, '0')}';
        return Material(
          color: Colors.amber.shade100,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline: menampilkan data tersimpan '
                      '(terakhir diperbarui pukul $jam)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
