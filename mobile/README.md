# Aplikasi Android — Tabungan Wishlist (Flutter)

## Menjalankan

```bash
flutter pub get
cp config/env.example.json config/env.json   # API_BASE_URL, default emulator: http://10.0.2.2:8080/api
flutter run --dart-define-from-file=config/env.json
```

## Struktur Folder

```
lib/
├── main.dart                      # init format tanggal id_ID, SharedPreferences, dio, sesi otomatis
├── config/env.dart                # API_BASE_URL dari --dart-define
├── routes/                        # AppRoutes & AppPages (GetX)
├── models/                        # WishlistModel, SavingsModel, DashboardModel, UserModel,
│                                  # NoteModel, ReminderModel, ScanConfirmArgs
├── databases/db_helper.dart       # SQLite (sqflite): tabel notes & reminders, migrasi v1 -> v2
├── services/
│   ├── api_client.dart            # dio: BaseOptions, timeout, token interceptor, LogInterceptor
│   ├── api_exception.dart         # terjemahan DioException -> pesan yang jelas
│   ├── storage_service.dart       # SharedPreferences (sesi, tema, sembunyikan saldo, alamat server)
│   ├── auth_service.dart
│   ├── wishlist_service.dart      # endpoint wishlist, setoran, dashboard, unggah foto
│   ├── mlkit_service.dart         # kamera/galeri + Google ML Kit TextRecognizer, cek foto gelap/buram
│   ├── text_parser_service.dart   # Regex Rupiah, nama barang, tanggal transaksi, estimasi setoran
│   ├── notification_service.dart  # notifikasi lokal instan & terjadwal (harian)
│   └── background_service.dart    # IsolateService (proyeksi) & WorkManager (cek deadline)
├── controllers/
│   ├── auth_controller.dart       # login, register, logout, dark mode, sembunyikan saldo
│   ├── wishlist_controller.dart   # dashboard, CRUD, setoran + fungsi integrasi ML Kit
│   ├── scan_controller.dart       # alur scan: gambar -> OCR -> parser -> konfirmasi
│   ├── note_controller.dart       # CRUD catatan perbandingan harga + toko termurah
│   └── reminder_controller.dart   # pengingat, Timer.periodic, proyeksi Isolate, WorkManager
├── views/                         # login, register, home, dashboard, daftar, detail, form, pengaturan,
│                                  # scan_page, scan_confirm_page, notes_page, reminder_tools_page
├── widgets/                       # ErrorView/EmptyView, WishlistCard, MoneyText, modal setoran
└── utils/                         # format Rupiah/tanggal, validator, kalkulator rekomendasi, tema,
                                   # app_colors, date_formatter
```

## Konfigurasi Android (fitur Orang 2)

| File | Isi |
|---|---|
| `android/app/src/main/AndroidManifest.xml` | Izin `CAMERA`, `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `WAKE_LOCK` + receiver `ScheduledNotificationReceiver` / `ScheduledNotificationBootReceiver` (wajib agar notifikasi terjadwal tampil) |
| `android/app/build.gradle.kts` | Core library desugaring (wajib untuk `flutter_local_notifications`) + `proguard-rules.pro` untuk build release |
| `android/app/proguard-rules.pro` | `-dontwarn` pengenal aksara non-Latin ML Kit agar R8 tidak gagal saat `flutter build apk` |
| `android/app/src/main/res/raw/keep.xml` | Ikon notifikasi tidak dibuang R8 |

Fitur Google ML Kit, SQLite, notifikasi, dan WorkManager hanya berjalan di **Android** (HP/emulator), bukan di web/desktop.

## Pengujian

```bash
flutter analyze
flutter test
```

| File test | Cakupan |
|---|---|
| `test/widget_test.dart` | Kalkulator rekomendasi, validator, formatter, parsing model |
| `test/text_parser_service_test.dart` | Parser Regex hasil OCR: nominal (`Rp 50.000,00`, `1,250,000.00`, salah baca O/l), harga promo vs harga coret/hemat/cicilan, nominal struk vs biaya admin/saldo, tanggal transaksi |
| `test/orang2_features_test.dart` | Kelompok catatan & toko termurah, jadwal pengingat, simulasi proyeksi (Isolate), pemilihan deadline WorkManager, deteksi foto gelap/buram |
| `test/orang2_pages_test.dart` | Widget test: konfirmasi scan → `sumber_input: ml_scan`, validasi nominal > sisa target, notifikasi target tercapai, catatan harga, pengingat + Timer + proyeksi |

Kamera, OCR ML Kit, notifikasi sungguhan, dan WorkManager tetap perlu diuji langsung di perangkat Android.
