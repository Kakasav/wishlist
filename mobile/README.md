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
├── models/                        # WishlistModel, SavingsModel, DashboardModel, UserModel
├── services/
│   ├── api_client.dart            # dio: BaseOptions, timeout, token interceptor, LogInterceptor
│   ├── api_exception.dart         # terjemahan DioException -> pesan yang jelas
│   ├── storage_service.dart       # SharedPreferences (sesi, tema, sembunyikan saldo, alamat server)
│   ├── auth_service.dart
│   └── wishlist_service.dart      # endpoint wishlist, setoran, dashboard, unggah foto
├── controllers/
│   ├── auth_controller.dart       # login, register, logout, dark mode, sembunyikan saldo
│   └── wishlist_controller.dart   # dashboard, CRUD, setoran + fungsi integrasi ML Kit
├── views/                         # login, register, home, dashboard, daftar, detail, form, pengaturan
├── widgets/                       # ErrorView/EmptyView, WishlistCard, MoneyText, modal setoran
└── utils/                         # format Rupiah/tanggal, validator, kalkulator rekomendasi, tema
```

## Pengujian

```bash
flutter analyze
flutter test        # unit test kalkulator rekomendasi, validator, formatter, parsing model
```
