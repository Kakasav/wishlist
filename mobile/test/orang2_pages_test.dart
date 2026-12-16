import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabungan_wishlist/controllers/note_controller.dart';
import 'package:tabungan_wishlist/controllers/reminder_controller.dart';
import 'package:tabungan_wishlist/controllers/wishlist_controller.dart';
import 'package:tabungan_wishlist/databases/db_helper.dart';
import 'package:tabungan_wishlist/models/dashboard_model.dart';
import 'package:tabungan_wishlist/models/note_model.dart';
import 'package:tabungan_wishlist/models/reminder_model.dart';
import 'package:tabungan_wishlist/models/savings_model.dart';
import 'package:tabungan_wishlist/models/scan_args.dart';
import 'package:tabungan_wishlist/models/wishlist_model.dart';
import 'package:tabungan_wishlist/routes/app_routes.dart';
import 'package:tabungan_wishlist/services/api_client.dart';
import 'package:tabungan_wishlist/services/notification_service.dart';
import 'package:tabungan_wishlist/services/storage_service.dart';
import 'package:tabungan_wishlist/services/text_parser_service.dart';
import 'package:tabungan_wishlist/services/wishlist_service.dart';
import 'package:tabungan_wishlist/views/notes_page.dart';
import 'package:tabungan_wishlist/views/reminder_tools_page.dart';
import 'package:tabungan_wishlist/views/scan_confirm_page.dart';

/// REST API palsu: mencatat data yang dikirim halaman konfirmasi scan.
class FakeWishlistService extends WishlistService {
  FakeWishlistService() : super(client: ApiClient(StorageService()));

  WishlistInput? wishlistDibuat;
  Map<String, Object?>? setoran;

  final aktif = [
    WishlistModel.fromJson({
      'id': 7,
      'nama_barang': 'Kamera',
      'harga_target': 5000000,
      'dana_terkumpul': 4800000,
      'sisa_dana': 200000,
      'sisa_hari': 20,
      'status': 'berjalan',
      'tanggal_target': '2027-01-04',
    }),
  ];

  @override
  Future<ApiResult<List<WishlistModel>>> getWishlists({String status = 'semua', String? q}) async =>
      ApiResult('OK', aktif);

  @override
  Future<ApiResult<DashboardModel>> getDashboard() async => ApiResult('OK', DashboardModel.fromJson(const {}));

  @override
  Future<ApiResult<WishlistModel>> createWishlist(WishlistInput input) async {
    wishlistDibuat = input;
    return ApiResult(
      'Wishlist berhasil dibuat',
      WishlistModel.fromJson({'id': 99, 'nama_barang': input.namaBarang, 'sumber_input': input.sumberInput}),
    );
  }

  @override
  Future<ApiResult<SavingsResult>> addSaving(
    int wishlistId, {
    required String tipe,
    required int nominal,
    String? catatan,
    String sumberInput = 'manual',
    DateTime? tanggal,
  }) async {
    setoran = {'id': wishlistId, 'nominal': nominal, 'sumber': sumberInput, 'tanggal': tanggal};
    return ApiResult(
      'Setoran berhasil dicatat. Selamat, target wishlist tercapai!',
      SavingsResult(
        SavingsModel.fromJson({'id': 1, 'wishlist_id': wishlistId, 'nominal': nominal}),
        WishlistModel.fromJson({'id': wishlistId, 'nama_barang': 'Kamera', 'status': 'tercapai'}),
      ),
    );
  }
}

class FakeNotificationService extends NotificationService {
  final dikirim = <String>[];

  @override
  bool get didukung => false;

  @override
  Future<void> notifikasiSetoran({required WishlistModel wishlist, required int nominal, required bool baruTercapai}) async {
    dikirim.add(baruTercapai ? 'tercapai' : 'setoran');
  }
}

class FakeDb implements DBHelper {
  final _reminders = <ReminderModel>[];

  @override
  Future<List<ReminderModel>> getReminders() async => [..._reminders];

  @override
  Future<ReminderModel> insertReminder(ReminderModel r) async {
    final baru = r.copyWith(id: _reminders.length + 1);
    _reminders.add(baru);
    return baru;
  }

  @override
  Future<int> updateReminder(ReminderModel r) async {
    _reminders[_reminders.indexWhere((e) => e.id == r.id)] = r;
    return 1;
  }

  @override
  Future<int> deleteReminder(int id) async {
    _reminders.removeWhere((e) => e.id == id);
    return 1;
  }

  final _notes = <NoteModel>[];

  @override
  Future<List<NoteModel>> getAllNotes() async => [..._notes];

  @override
  Future<int> insertNote(NoteModel note) async {
    _notes.add(note.copyWith(id: _notes.length + 1));
    return _notes.length;
  }

  @override
  Future<int> deleteNote(int id) async {
    _notes.removeWhere((n) => n.id == id);
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

late FakeWishlistService api;
late FakeNotificationService notif;

Widget _app(Object arguments) => GetMaterialApp(
      initialRoute: '/start',
      getPages: [
        GetPage(
          name: '/start',
          page: () => Scaffold(
            body: Center(
              child: Builder(
                builder: (_) => ElevatedButton(
                  onPressed: () => Get.toNamed(AppRoutes.scanConfirm, arguments: arguments),
                  child: const Text('buka'),
                ),
              ),
            ),
          ),
        ),
        GetPage(name: AppRoutes.home, page: () => const Scaffold(body: Text('HOME'))),
        GetPage(name: AppRoutes.scanConfirm, page: () => const ScanConfirmPage()),
        GetPage(name: AppRoutes.wishlistDetail, page: () => Scaffold(body: Text('DETAIL ${Get.arguments}'))),
        GetPage(name: AppRoutes.reminders, page: () => const ReminderToolsPage()),
      ],
    );

Future<void> _buka(WidgetTester tester, Object arguments) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(arguments));
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

/// Gulir sampai widget terlihat lalu tekan.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    Intl.defaultLocale = 'id_ID';
  });

  setUp(() {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    api = FakeWishlistService();
    notif = FakeNotificationService();
    Get.put<NotificationService>(notif, permanent: true);
    Get.put(WishlistController(service: api, client: ApiClient(StorageService())), permanent: true);
  });

  tearDown(Get.reset);

  const parser = TextParserService();

  testWidgets('Konfirmasi label harga: data scan terisi lalu dikirim sebagai ml_scan', (tester) async {
    final label = parser.parseLabelHarga('SEPATU RUNNING ABC\nHarga Normal Rp 3.000.000\nPromo Rp 2.499.000');
    await _buka(tester, ScanConfirmArgs(mode: ScanMode.labelHarga, teks: label.teks, label: label));

    expect(find.text('SEPATU RUNNING ABC'), findsOneWidget);
    expect(find.text('2.499.000'), findsOneWidget);
    expect(find.textContaining('Estimasi nabung'), findsOneWidget);
    expect(find.text('Rp 3.000.000'), findsOneWidget); // kandidat lain sebagai pilihan koreksi

    await _tap(tester, find.text('Simpan ke Server'));

    expect(api.wishlistDibuat?.namaBarang, 'SEPATU RUNNING ABC');
    expect(api.wishlistDibuat?.hargaTarget, 2499000);
    expect(api.wishlistDibuat?.sumberInput, 'ml_scan');
    expect(find.text('DETAIL 99'), findsOneWidget);
    // Tunggu snackbar "Berhasil" dari controller selesai tampil.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('Konfirmasi label harga: validasi saat harga tidak terbaca', (tester) async {
    final label = parser.parseLabelHarga('Barang Bagus\nStok terbatas');
    await _buka(tester, ScanConfirmArgs(mode: ScanMode.labelHarga, teks: label.teks, label: label));

    expect(find.textContaining('tidak terbaca'), findsOneWidget);
    await _tap(tester, find.text('Simpan ke Server'));
    expect(find.text('Harga target wajib diisi'), findsOneWidget);
    expect(api.wishlistDibuat, isNull);
  });

  testWidgets('Konfirmasi setoran: menolak nominal melebihi sisa target', (tester) async {
    final struk = parser.parseStrukTransfer('Nominal\nRp 250.000,00\nTanggal 14/12/2026');
    await _buka(tester, ScanConfirmArgs(mode: ScanMode.strukTransfer, teks: struk.teks, struk: struk));

    expect(find.textContaining('Kamera'), findsWidgets); // satu-satunya wishlist otomatis terpilih
    await _tap(tester, find.text('Simpan ke Server'));
    expect(find.textContaining('melebihi sisa target'), findsOneWidget);
    expect(api.setoran, isNull);

    await tester.enterText(find.widgetWithText(TextFormField, '250.000'), '200000');
    await tester.pumpAndSettle();
    expect(find.textContaining('target tercapai 100%'), findsOneWidget);
    await _tap(tester, find.text('Simpan ke Server'));

    expect(api.setoran?['nominal'], 200000);
    expect(api.setoran?['sumber'], 'ml_scan');
    expect((api.setoran?['tanggal'] as DateTime).day, 14);
    expect(notif.dikirim, ['tercapai']); // notifikasi pencapaian target
    expect(find.text('DETAIL 7'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('Pengingat & Tools: tambah pengingat harian dan jalankan Timer', (tester) async {
    Get.put(ReminderController(db: FakeDb(), notif: notif), permanent: true);
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GetMaterialApp(home: ReminderToolsPage()));
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Tambah Pengingat'));
    await _tap(tester, find.text('Simpan Pengingat'));
    expect(find.textContaining('Setiap hari pukul 20.00'), findsOneWidget);

    await tester.tap(find.text('Timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 menit'));
    await tester.pump();
    await tester.tap(find.text('Mulai'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:57'), findsOneWidget);
    await tester.tap(find.text('Jeda'));
    await tester.pump();

    await tester.tap(find.text('Proyeksi'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Hitung Proyeksi'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('wishlist tepat waktu'), findsOneWidget);

    Get.find<ReminderController>().onClose();
  });

  testWidgets('Catatan harga: bandingkan dua toko dan tandai termurah', (tester) async {
    Get.put(NoteController(db: FakeDb()));
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GetMaterialApp(home: NotesPage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada catatan'), findsOneWidget);

    Future<void> tambah(String barang, String toko, String harga, {bool cekValidasi = false}) async {
      await _tap(tester, find.text('Tambah Catatan'));
      await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang'), barang);
      if (cekValidasi) {
        // Harga atau catatan wajib diisi.
        await _tap(tester, find.text('Simpan Catatan'));
        expect(find.text('Isi harga atau catatan'), findsOneWidget);
      }
      await tester.enterText(find.widgetWithText(TextFormField, 'Toko (opsional)'), toko);
      await tester.enterText(find.widgetWithText(TextFormField, 'Harga (opsional)'), harga);
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Simpan Catatan'));
      // Snackbar "Berhasil" tampil di bawah selama 3 detik.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }

    await tambah('Sepatu ABC', 'Toko A', '750000', cekValidasi: true);
    await tambah('sepatu abc', 'Toko B', '699000');

    expect(find.text('Sepatu ABC'), findsOneWidget); // satu kelompok
    expect(find.textContaining('Termurah di Toko B'), findsOneWidget);
    expect(find.textContaining('hemat Rp 51.000'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
