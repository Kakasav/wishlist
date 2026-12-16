import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabungan_wishlist/controllers/auth_controller.dart';
import 'package:tabungan_wishlist/services/api_client.dart';
import 'package:tabungan_wishlist/services/storage_service.dart';
import 'package:tabungan_wishlist/views/settings_page.dart';

void main() {
  testWidgets('Form ganti password memvalidasi isian sebelum dikirim', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService().init();
    final client = ApiClient(storage).init();
    Get.put(storage);
    Get.put(client);
    Get.put(AuthController(storage: storage, client: client));

    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(onPressed: () => showGantiPassword(c), child: const Text('buka')),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(find.text('Ganti Password'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));

    // Kosong semua.
    await tester.tap(find.text('Simpan Password'));
    await tester.pumpAndSettle();
    expect(find.text('Password lama wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    // Password baru sama dengan lama & konfirmasi berbeda.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'rahasia1');
    await tester.enterText(fields.at(1), 'rahasia1');
    await tester.enterText(fields.at(2), 'rahasia9');
    await tester.tap(find.text('Simpan Password'));
    await tester.pumpAndSettle();
    expect(find.text('Password baru harus berbeda dari password lama'), findsOneWidget);
    expect(find.text('Password tidak sama'), findsOneWidget);

    // Ikon mata membuka password.
    expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(3));
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    Get.reset();
  });
}
