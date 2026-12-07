import 'package:flutter/material.dart';

import '../../pertemuan8/pages/status_server_page.dart';
import '../services/api_exception.dart';
import '../services/auth_api.dart';
import 'register_page.dart';

/// Halaman login Pertemuan 10.
class LoginPage extends StatefulWidget {
  final AuthApi? api;

  const LoginPage({super.key, this.api});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AuthApi _api = widget.api ?? AuthApi();
  bool _sembunyi = true;
  bool _memuat = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    if (widget.api == null) _api.tutup();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _memuat = true);
    try {
      await _api.masuk(_email.text.trim(), _password.text);
      if (!mounted) return;
      // Root MaterialApp mendengarkan pengguna.value dan mengganti halaman.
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
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.savings,
                      size: 72,
                      color: tema.colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'TabungKu',
                      style: tema.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Masuk untuk melanjutkan',
                      style: tema.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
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
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _sembunyi
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          icon: Icon(
                            _sembunyi
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () =>
                              setState(() => _sembunyi = !_sembunyi),
                        ),
                      ),
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Password wajib diisi'
                          : null,
                      onFieldSubmitted: (_) => _masuk(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _memuat ? null : _masuk,
                        icon: _memuat
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(_memuat ? 'Memeriksa...' : 'Masuk'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _memuat
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RegisterPage(api: widget.api),
                              ),
                            ),
                      child: const Text('Belum punya akun? Daftar'),
                    ),
                    const Divider(),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StatusServerPage(),
                        ),
                      ),
                      icon: const Icon(Icons.cloud_outlined),
                      label: const Text('Status server'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
