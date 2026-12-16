import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabungan_wishlist/controllers/auth_controller.dart';
import 'package:tabungan_wishlist/services/api_client.dart';
import 'package:tabungan_wishlist/services/storage_service.dart';
import 'package:tabungan_wishlist/views/settings_page.dart';

void main() {
  testWidgets('Simpan alamat server tanpa error dialog', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService().init();
    final client = ApiClient(storage).init();
    Get.put(storage);
    Get.put(client);
    Get.put(AuthController(storage: storage, client: client));

    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(onPressed: () => showServerDialog(c), child: const Text('buka')),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'http://localhost:8080/api');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(Get.find<AuthController>().baseUrl.value, 'http://localhost:8080/api');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    Get.reset();
  });
}
