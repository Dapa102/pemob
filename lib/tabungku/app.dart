import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'config/fitur.dart';
import 'data/cache_client.dart';
import 'data/kegiatan_repository.dart';
import 'pages/login_page.dart';
import 'pages/shell_page.dart';
import 'state/pengaturan.dart';
import 'state/sesi.dart';

/// Menjalankan aplikasi TabungKu versi Pertemuan 10-14.
///
/// [mode] menentukan sumber data: "lokal" (SQLite) atau "api" (FastAPI).
/// [fitur] menyalakan fitur yang diperkenalkan pada pertemuan tertentu.
Future<void> jalankanTabungKu({
  String judul = 'TabungKu',
  Color warnaAwal = Colors.indigo,
  String prefiks = '',
  String mode = 'api',
  FiturAplikasi fitur = const FiturAplikasi(),
  bool muatSesiAwal = true,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  aturModeData(mode);
  aturUlangRepo();
  fiturAktif = fitur;
  pasangPembersihCache();
  await muatApiUrl();
  await muatPengaturan(
    prefiks: prefiks,
    warnaAwal: warnaAwal,
    targetAwal: 20000,
  );
  if (muatSesiAwal) {
    await muatSesi();
  }
  runApp(TabungKuApp(judul: judul));
}

class TabungKuApp extends StatelessWidget {
  final String judul;

  const TabungKuApp({super.key, this.judul = 'TabungKu'});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([temaMode, warnaSeed, pengguna]),
      builder: (context, _) {
        return MaterialApp(
          title: judul,
          debugShowCheckedModeBanner: false,
          theme: buatTema(warnaSeed.value, Brightness.light),
          darkTheme: buatTema(warnaSeed.value, Brightness.dark),
          themeMode: temaMode.value,
          home: pengguna.value == null
              ? const LoginPage()
              : ShellPage(judul: judul),
        );
      },
    );
  }
}
