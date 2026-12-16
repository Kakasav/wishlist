import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabungan_wishlist/controllers/auth_controller.dart';
import 'package:tabungan_wishlist/services/api_client.dart';
import 'package:tabungan_wishlist/services/storage_service.dart';
import 'package:tabungan_wishlist/utils/validators.dart';
import 'package:tabungan_wishlist/views/register_page.dart';

void main() {
  test('Validator nama menolak angka & simbol', () {
    expect(Validators.name('Budi123'), 'Nama hanya boleh berisi huruf');
    expect(Validators.name('Budi@'), 'Nama hanya boleh berisi huruf');
    expect(Validators.name("Siti Nur'aini"), isNull);
    expect(Validators.name('José Ramos-Horta'), isNull);
  });

  testWidgets('Nama tidak bisa diketik angka & ikon mata password', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService().init();
    final client = ApiClient(storage).init();
    Get.put(storage);
    Get.put(client);
    Get.put(AuthController(storage: storage, client: client));

    await tester.pumpWidget(const GetMaterialApp(home: RegisterPage()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Budi 123 Santoso!');
    expect(find.text('Budi  Santoso'), findsOneWidget);

    EditableText teks(int i) =>
        tester.widget<EditableText>(find.descendant(of: fields.at(i), matching: find.byType(EditableText)));
    expect(teks(2).obscureText, isTrue);
    expect(teks(3).obscureText, isTrue);
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pump();
    expect(teks(2).obscureText, isFalse);
    expect(teks(3).obscureText, isTrue);
    Get.reset();
  });
}
