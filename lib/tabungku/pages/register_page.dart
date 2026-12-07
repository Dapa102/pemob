import 'package:flutter/material.dart';

import '../services/api_exception.dart';
import '../services/auth_api.dart';

/// Halaman daftar akun. Setelah berhasil, pengguna langsung login.
class RegisterPage extends StatefulWidget {
  final AuthApi? api;

  const RegisterPage({super.key, this.api});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _ulangi = TextEditingController();
  late final AuthApi _api = widget.api ?? AuthApi();
  bool _sembunyi = true;
  bool _memuat = false;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    _ulangi.dispose();
    if (widget.api == null) _api.tutup();
    super.dispose();
  }

  String? _validasiPassword(String? v) {
    final teks = v ?? '';
    if (teks.length < 8) return 'Password minimal 8 karakter';
    if (!RegExp(r'[A-Za-z]').hasMatch(teks)) {
      return 'Password harus memuat huruf';
    }
    if (!RegExp(r'[0-9]').hasMatch(teks)) {
      return 'Password harus memuat angka';
    }
    return null;
  }

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _memuat = true);
    try {
      await _api.daftar(
        _nama.text.trim(),
        _email.text.trim(),
        _password.text,
      );
      await _api.masuk(_email.text.trim(), _password.text);
      if (!mounted) return;
      // Kembali ke root; ValueListenableBuilder mengganti dengan ShellPage.
      Navigator.popUntil(context, (route) => route.isFirst);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.pesan)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat menghubungi server: $e')),
      );
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) {
                final teks = (v ?? '').trim();
                if (teks.isEmpty) return 'Email wajib diisi';
                if (!teks.contains('@') || !teks.contains('.')) {
                  return 'Format email tidak sah';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _sembunyi,
              decoration: InputDecoration(
                labelText: 'Password (minimal 8 karakter)',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _sembunyi ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _sembunyi = !_sembunyi),
                ),
              ),
              validator: _validasiPassword,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ulangi,
              obscureText: _sembunyi,
              decoration: const InputDecoration(
                labelText: 'Ulangi password',
                prefixIcon: Icon(Icons.lock_reset),
              ),
              validator: (v) {
                if (v != _password.text) return 'Password tidak sama';
                return _validasiPassword(v);
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Password wajib memuat huruf dan angka (latihan Pertemuan 10).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _memuat ? null : _daftar,
              icon: _memuat
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_add),
              label: Text(_memuat ? 'Mendaftar...' : 'Daftar dan Masuk'),
            ),
          ],
        ),
      ),
    );
  }
}
