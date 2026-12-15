import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../config/env.dart';
import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';

/// Pengaturan: profil, tema Dark/Light, sembunyikan saldo, alamat server, fitur lain, logout.
/// Seluruh preferensi tersimpan permanen di SharedPreferences.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _konfirmasiLogout(BuildContext context, AuthController auth) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout),
        title: const Text('Keluar dari akun?'),
        content: const Text('Data sesi di perangkat ini akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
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
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Obx(
            () => ListTile(
              leading: CircleAvatar(
                child: Text(
                  (auth.user.value?.name.isNotEmpty ?? false)
                      ? auth.user.value!.name[0].toUpperCase()
                      : '?',
                ),
              ),
              title: Text(auth.user.value?.name ?? '-'),
              subtitle: Text(auth.user.value?.email ?? '-'),
            ),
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
              subtitle: const Text('Nominal tabungan ditampilkan sebagai Rp ••••••'),
              value: auth.hideBalance.value,
              onChanged: auth.setHideBalance,
            ),
          ),
          const Divider(),
          _SectionTitle('Fitur Lainnya', theme),
          ListTile(
            leading: const Icon(Icons.document_scanner_outlined),
            title: const Text('Scan ML Kit'),
            subtitle: const Text('Scan label harga / struk transfer'),
            onTap: () => Get.toNamed(AppRoutes.scan, arguments: ScanMode.labelHarga),
          ),
          ListTile(
            leading: const Icon(Icons.sticky_note_2_outlined),
            title: const Text('Catatan Lokal'),
            onTap: () => Get.toNamed(AppRoutes.notes),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Pengingat Menabung'),
            onTap: () => Get.toNamed(AppRoutes.reminders),
          ),
          const Divider(),
          _SectionTitle('Koneksi', theme),
          Obx(
            () => ListTile(
              leading: const Icon(Icons.dns_outlined),
              title: const Text('Alamat server REST API'),
              subtitle: Text(auth.baseUrl.value),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => showServerDialog(context),
            ),
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text('Keluar', style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => _konfirmasiLogout(context, auth),
          ),
          const SizedBox(height: 24),
          Center(child: Text('Tabungan Wishlist v1.0.0', style: theme.textTheme.bodySmall)),
          const SizedBox(height: 24),
        ],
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
      child:
          Text(text, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

/// Dialog untuk mengganti alamat REST API (mis. IP laptop saat demo di HP fisik).
Future<void> showServerDialog(BuildContext context) async {
  final auth = Get.find<AuthController>();
  final textC = TextEditingController(text: auth.baseUrl.value);
  final formKey = GlobalKey<FormState>();

  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Alamat Server'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: textC,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'Base URL', hintText: 'http://192.168.1.10:8080/api'),
              validator: (v) {
                final uri = Uri.tryParse(v?.trim() ?? '');
                if (uri == null ||
                    !(uri.isScheme('http') || uri.isScheme('https')) ||
                    uri.host.isEmpty) {
                  return 'Masukkan URL lengkap, mis. http://10.0.2.2:8080/api';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Emulator: http://10.0.2.2:8080/api\nHP fisik: http://<IP-laptop>:8080/api',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, ''), child: const Text('Default')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(context, textC.text);
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
  textC.dispose();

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
