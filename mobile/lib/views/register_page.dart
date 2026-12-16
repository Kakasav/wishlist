import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../utils/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/premium.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  /// Setelah submit pertama, error diperbarui otomatis saat pengguna mengetik.
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;
  final _nameC = TextEditingController();
  final _emailC = TextEditingController();
  final _passC = TextEditingController();
  final _confirmC = TextEditingController();
  final _auth = Get.find<AuthController>();
  bool _sembunyikanPass = true;
  bool _sembunyikanUlang = true;

  @override
  void dispose() {
    _nameC.dispose();
    _emailC.dispose();
    _passC.dispose();
    _confirmC.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
    if (_formKey.currentState!.validate()) {
      _auth.register(_nameC.text, _emailC.text, _passC.text);
    }
  }

  Widget _ikonMata(bool sembunyi, VoidCallback onTap) => IconButton(
        tooltip: sembunyi ? 'Tampilkan password' : 'Sembunyikan password',
        icon: Icon(sembunyi
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined),
        onPressed: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            PremiumHeader(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 64),
              radiusBawah: 40,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Kembali',
                        color: Colors.white,
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Get.back(),
                      ),
                    ),
                    const LogoEmas(ukuran: 64),
                    const SizedBox(height: 12),
                    Text(
                      'Daftar Akun',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mulai menabung untuk barang impianmu.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -40),
              child: MaxWidth(
                maxWidth: 480,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FormCard(
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _autoValidate,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _nameC,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            keyboardType: TextInputType.name,
                            // Angka & simbol tidak bisa diketik/ditempel sama sekali.
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  Validators.namaDiizinkan),
                              LengthLimitingTextInputFormatter(100),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Nama lengkap',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: Validators.name,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _emailC,
                            keyboardType: TextInputType.emailAddress,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(150)
                            ],
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: Validators.email,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passC,
                            obscureText: _sembunyikanPass,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(72)
                            ],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Password (min. 6 karakter)',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: _ikonMata(
                                _sembunyikanPass,
                                () => setState(
                                    () => _sembunyikanPass = !_sembunyikanPass),
                              ),
                            ),
                            validator: Validators.password,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmC,
                            obscureText: _sembunyikanUlang,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(72)
                            ],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Ulangi password',
                              prefixIcon: const Icon(Icons.lock_reset),
                              suffixIcon: _ikonMata(
                                _sembunyikanUlang,
                                () => setState(() =>
                                    _sembunyikanUlang = !_sembunyikanUlang),
                              ),
                            ),
                            validator: (v) =>
                                v != _passC.text ? 'Password tidak sama' : null,
                          ),
                          const SizedBox(height: 22),
                          Obx(
                            () => FilledButton(
                              onPressed: _auth.isLoading.value ? null : _submit,
                              child: _auth.isLoading.value
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Text('Daftar'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => Get.back(),
                            child: const Text('Sudah punya akun? Masuk'),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.verified_user_outlined,
                                  size: 14, color: AppTheme.gold),
                              const SizedBox(width: 6),
                              Text('Data akunmu tersimpan aman',
                                  style: theme.textTheme.labelSmall),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
