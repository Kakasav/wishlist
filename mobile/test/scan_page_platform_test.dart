import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:tabungan_wishlist/routes/app_routes.dart';
import 'package:tabungan_wishlist/services/mlkit_service.dart';
import 'package:tabungan_wishlist/views/scan_page.dart';

Future<void> _buka(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const GetMaterialApp(home: ScanPage()));
  await tester.pump();
}

bool _aktif(WidgetTester tester, String label) {
  final btn = tester.widget<ButtonStyleButton>(
    find.ancestor(of: find.text(label), matching: find.bySubtype<ButtonStyleButton>()).first,
  );
  return btn.onPressed != null;
}

void main() {
  tearDown(() {
    MlKitService.paksaDidukung = null;
    Get.reset();
  });

  testWidgets('Di laptop/browser: Kamera & Galeri nonaktif, input manual tetap ada', (tester) async {
    MlKitService.paksaDidukung = false;
    await _buka(tester);
    expect(find.text('Scan hanya tersedia di aplikasi Android'), findsOneWidget);
    expect(_aktif(tester, 'Kamera'), isFalse);
    expect(_aktif(tester, 'Galeri'), isFalse);
    expect(_aktif(tester, 'Isi wishlist manual tanpa scan'), isTrue);
  });

  testWidgets('Di HP Android: Kamera & Galeri aktif', (tester) async {
    MlKitService.paksaDidukung = true;
    await _buka(tester);
    expect(find.text('Scan hanya tersedia di aplikasi Android'), findsNothing);
    expect(_aktif(tester, 'Kamera'), isTrue);
    expect(_aktif(tester, 'Galeri'), isTrue);
  });

  testWidgets('Dibuka dari Dashboard (mode tertentu): langsung ke mode itu, tanpa pilihan', (tester) async {
    MlKitService.paksaDidukung = true;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/a',
      getPages: [
        GetPage(name: '/a', page: () => const Scaffold()),
        GetPage(name: '/scan', page: () => const ScanPage()),
      ],
    ));
    Get.toNamed('/scan', arguments: ScanMode.strukTransfer);
    await tester.pumpAndSettle();
    expect(find.text('Scan Bukti Transfer Tabungan'), findsOneWidget);
    expect(find.byType(SegmentedButton<ScanMode>), findsNothing);
  });
}
