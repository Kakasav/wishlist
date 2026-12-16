import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../config/env.dart';
import '../controllers/auth_controller.dart';
import '../utils/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/premium.dart';
import '../widgets/user_avatar.dart';
import '../services/api_exception.dart';

/// Pengaturan: profil, tema Dark/Light, sembunyikan saldo, alamat server, fitur lain, logout.
/// Seluruh preferensi tersimpan permanen di SharedPreferences.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _konfirmasiLogout(
      BuildContext context, AuthController auth) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout),
        title: const Text('Keluar dari akun?'),
        content: const Text('Data sesi di perangkat ini akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (yakin == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: MaxWidth(
        maxWidth: 720,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _ProfilCard(auth: auth),
            ),
            _SectionTitle('Akun', theme),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Ganti Password'),
              subtitle: const Text('Wajib memasukkan password lama'),
              onTap: () => showGantiPassword(context),
            ),
            const Divider(),
            _SectionTitle('Tampilan & Privasi', theme),
            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Mode Gelap'),
                subtitle: const Text('Dark / Light mode'),
                value: auth.isDarkMode.value,
                onChanged: auth.setDarkMode,
              ),
            ),
            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.visibility_off_outlined),
                title: const Text('Sembunyikan Saldo'),
                subtitle: const Text(
                    'Nominal tabungan ditampilkan sebagai Rp ••••••'),
                value: auth.hideBalance.value,
                onChanged: auth.setHideBalance,
              ),
            ),
            const Divider(),
            _SectionTitle('Lanjutan (untuk pengembang)', theme),
            Obx(
              () => ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('Alamat server'),
                subtitle: Text(auth.baseUrl.value),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => showServerDialog(context),
              ),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: theme.colorScheme.error),
              title: Text('Keluar',
                  style: TextStyle(color: theme.colorScheme.error)),
              onTap: () => _konfirmasiLogout(context, auth),
            ),
            const SizedBox(height: 24),
            Center(
                child: Text('Tabungan Wishlist v1.0.0',
                    style: theme.textTheme.bodySmall)),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Kartu profil premium: foto (bisa diganti), nama, dan email.
class _ProfilCard extends StatelessWidget {
  const _ProfilCard({required this.auth});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.gradienHeader,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
        boxShadow: AppTheme.bayangan(context),
      ),
      padding: const EdgeInsets.all(18),
      child: Obx(() {
        final u = auth.user.value;
        return Row(
          children: [
            Tooltip(
              message: 'Ganti foto profil',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: auth.isProfilLoading.value
                    ? null
                    : () => showPilihFotoProfil(context),
                child: Stack(
                  children: [
                    UserAvatar(user: u),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.goldSoft,
                          border:
                              Border.all(color: AppTheme.emeraldDeep, width: 2),
                        ),
                        child: auth.isProfilLoading.value
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.emeraldDeep),
                              )
                            : const Icon(Icons.photo_camera,
                                size: 14, color: AppTheme.emeraldDeep),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    u?.name ?? '-',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    u?.email ?? '-',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  const GoldBadge('Penabung', icon: Icons.savings_rounded),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// Bottom sheet pilihan sumber foto profil (kamera hanya di HP).
Future<void> showPilihFotoProfil(BuildContext context) async {
  final auth = Get.find<AuthController>();
  final sumber = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ListTile(
            title: Text('Ganti Foto Profil'),
            subtitle: Text('Format JPG, PNG, atau WEBP. Ukuran maksimal 3 MB.'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari Galeri'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          if (!kIsWeb)
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (sumber == null) return;

  final XFile? file;
  try {
    file = await ImagePicker()
        .pickImage(source: sumber, maxWidth: 1080, imageQuality: 90);
  } catch (e) {
    Get.snackbar(
      'Gagal membuka foto',
      ApiException.ramah(e,
          cadangan:
              'Foto belum bisa dibuka. Pastikan izin kamera/galeri sudah diberikan lalu coba lagi.'),
      snackPosition: SnackPosition.BOTTOM,
    );
    return;
  }
  if (file != null) await auth.gantiFoto(file);
}

/// Bottom sheet form ganti password.
Future<void> showGantiPassword(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const GantiPasswordForm(),
  );
}

class GantiPasswordForm extends StatefulWidget {
  const GantiPasswordForm({super.key});

  @override
  State<GantiPasswordForm> createState() => _GantiPasswordFormState();
}

class _GantiPasswordFormState extends State<GantiPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _lamaC = TextEditingController();
  final _baruC = TextEditingController();
  final _ulangC = TextEditingController();
  final _auth = Get.find<AuthController>();
  final _sembunyi = [true, true, true];
  String? _errorServer;

  @override
  void dispose() {
    _lamaC.dispose();
    _baruC.dispose();
    _ulangC.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorServer = null);
    if (!_formKey.currentState!.validate()) return;
    final error =
        await _auth.gantiPassword(_lamaC.text, _baruC.text, _ulangC.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => _errorServer = error);
    }
  }

  Widget _field(int i, TextEditingController c, String label,
      String? Function(String?) validator,
      {TextInputAction aksi = TextInputAction.next}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        obscureText: _sembunyi[i],
        textInputAction: aksi,
        onFieldSubmitted:
            aksi == TextInputAction.done ? (_) => _simpan() : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(i == 0 ? Icons.lock_outline : Icons.lock_reset),
          suffixIcon: IconButton(
            tooltip:
                _sembunyi[i] ? 'Tampilkan password' : 'Sembunyikan password',
            icon: Icon(_sembunyi[i]
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _sembunyi[i] = !_sembunyi[i]),
          ),
        ),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ganti Password', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Gunakan minimal 6 karakter dan berbeda dari password lama.',
                style: theme.textTheme.bodySmall),
            const SizedBox(height: 18),
            _field(0, _lamaC, 'Password lama',
                (v) => Validators.required(v, 'Password lama')),
            _field(1, _baruC, 'Password baru', (v) {
              final dasar = Validators.password(v);
              if (dasar != null) return dasar;
              if (v == _lamaC.text) {
                return 'Password baru harus berbeda dari password lama';
              }
              return null;
            }),
            _field(2, _ulangC, 'Ulangi password baru',
                (v) => v != _baruC.text ? 'Password tidak sama' : null,
                aksi: TextInputAction.done),
            if (_errorServer != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_errorServer!,
                    style: TextStyle(color: theme.colorScheme.error)),
              ),
            Obx(
              () => FilledButton(
                onPressed: _auth.isProfilLoading.value ? null : _simpan,
                child: _auth.isProfilLoading.value
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Simpan Password'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.theme);

  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(text,
          style: theme.textTheme.labelLarge
              ?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

/// Dialog untuk mengganti alamat REST API (mis. IP laptop saat demo di HP fisik).
Future<void> showServerDialog(BuildContext context) async {
  final auth = Get.find<AuthController>();

  final result = await showDialog<String>(
    context: context,
    builder: (context) => _ServerDialog(awal: auth.baseUrl.value),
  );

  if (result == null) return;
  await auth.setBaseUrl(result);
  Get.snackbar(
    'Alamat server',
    result.isEmpty
        ? 'Dikembalikan ke default (${Env.apiBaseUrl})'
        : 'Disimpan: ${auth.baseUrl.value}',
    snackPosition: SnackPosition.BOTTOM,
  );
}

/// Dialog memegang TextEditingController-nya sendiri dan baru membuangnya di dispose(),
/// setelah animasi tutup dialog selesai. Membuang controller tepat setelah
/// showDialog() kembali membuat error "_dependents.isEmpty" / "used after being disposed".
class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.awal});

  final String awal;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final TextEditingController _textC =
      TextEditingController(text: widget.awal);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _textC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alamat Server'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _textC,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'Base URL', hintText: 'http://localhost:8080/api'),
              validator: (v) {
                final uri = Uri.tryParse(v?.trim() ?? '');
                if (uri == null ||
                    !(uri.isScheme('http') || uri.isScheme('https')) ||
                    uri.host.isEmpty) {
                  return 'Masukkan URL lengkap, mis. http://localhost:8080/api';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Chrome/Web: http://localhost:8080/api\n'
              'Emulator: http://10.0.2.2:8080/api\n'
              'HP fisik: http://<IP-laptop>:8080/api',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: const Text('Default')),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _textC.text);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
