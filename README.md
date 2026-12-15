<<<<<<< HEAD
# Backend REST API — Tabungan Wishlist (CodeIgniter 4)

REST API untuk aplikasi Android Tabungan Wishlist. Dokumentasi lengkap endpoint: [`../docs/02_Dokumentasi_API.md`](../docs/02_Dokumentasi_API.md).

## Instalasi

```bash
composer install
cp .env.example .env
=======
# Tabungan Wishlist — Integrated Project

Aplikasi Android untuk menabung menuju barang incaran (wishlist), dibangun dengan **Flutter + GetX**, **Google ML Kit**, dan **REST API CodeIgniter 4**.

```
Pengguna → Android (Flutter) → Google ML Kit → Pengolahan Hasil → REST API (CI4) → Database (MySQL) → Dashboard
```

| Bagian | Folder | Teknologi |
|---|---|---|
| Backend REST API | [`backend/`](backend/) | CodeIgniter 4.7, MySQL/MariaDB (atau SQLite) |
| Aplikasi Android | [`mobile/`](mobile/) | Flutter, GetX, dio, shared_preferences, intl, image_picker, google_mlkit_text_recognition, sqflite, flutter_local_notifications, timezone, workmanager |
| Dokumentasi | [`docs/`](docs/) | Analisis & desain sistem, dokumentasi API, Postman, diagram, screenshot |

## Dokumen Luaran

- [Dokumen Analisis Kebutuhan & Desain Sistem](docs/01_Analisis_Kebutuhan_dan_Desain_Sistem.md) — latar belakang, kebutuhan, arsitektur, use case, flowchart, ERD
- [Dokumentasi Endpoint REST API](docs/02_Dokumentasi_API.md) — URL, method, parameter, contoh request & respons sukses/error
- [Koleksi Postman](docs/postman/Tabungan_Wishlist.postman_collection.json) · [Struktur database SQL](backend/database/tabungan_wishlist.sql) · [Diagram PNG](docs/diagrams/) · [Screenshot](docs/screenshots/)

## Menjalankan Proyek

### 1. Backend (CodeIgniter 4)

Prasyarat: PHP ≥ 8.2 (ekstensi `intl`, `mbstring`, `mysqli`), Composer, MySQL/MariaDB (XAMPP).

```bash
cd backend
composer install
cp .env.example .env          # sesuaikan koneksi database
```

Buat database `tabungan_wishlist` (phpMyAdmin / `CREATE DATABASE tabungan_wishlist;`), lalu:

```bash
>>>>>>> 2dfc7d7e22795ee4a7a4e1f6b5e394988016d88d
php spark migrate
php spark db:seed DemoSeeder     # akun demo: demo@wishlist.test / password123
php spark serve --host 0.0.0.0 --port 8080
```

<<<<<<< HEAD
## Struktur

```
app/
├── Config/Routes.php                  # rute /api/*
├── Controllers/Api/
│   ├── BaseApiController.php          # format JSON {success, message, data}, pembaca body JSON/form
│   ├── AuthController.php             # register, login, me, logout
│   ├── DashboardController.php        # ringkasan KPI
│   ├── WishlistController.php         # CRUD wishlist + unggah foto
│   └── SavingsController.php          # setoran / tarik dana / batalkan transaksi
├── Database/
│   ├── Migrations/                    # users, wishlists, savings_history
│   └── Seeds/DemoSeeder.php
├── Filters/
│   ├── ApiAuth.php                    # validasi header Authorization: Bearer <token>
│   └── Cors.php                       # CORS (Modul 10.2)
├── Language/id/Validation.php         # pesan validasi Bahasa Indonesia
├── Libraries/AuthContext.php          # user yang sedang login
├── Models/                            # UserModel, WishlistModel, SavingsModel
└── Validation/WishlistRules.php       # aturan tanggal_tidak_lampau
database/tabungan_wishlist.sql         # struktur + data contoh untuk impor manual
tests/api_smoke_test.sh                # uji otomatis 31 skenario endpoint
```

## Pengujian

```bash
bash tests/api_smoke_test.sh                       # server harus sudah berjalan
npx newman run ../docs/postman/Tabungan_Wishlist.postman_collection.json
```
=======
Alternatif tanpa migration: impor `backend/database/tabungan_wishlist.sql` lewat phpMyAdmin.

Uji cepat seluruh endpoint: `bash tests/api_smoke_test.sh` (dari folder `backend`).

### 2. Aplikasi Android (Flutter)

Prasyarat: Flutter ≥ 3.27 (Dart ≥ 3.6), Android SDK / emulator.

```bash
cd mobile
flutter pub get
cp config/env.example.json config/env.json   # isi API_BASE_URL
flutter run --dart-define-from-file=config/env.json
```

| Perangkat | `API_BASE_URL` |
|---|---|
| Emulator Android | `http://10.0.2.2:8080/api` (default) |
| HP fisik (satu Wi-Fi dengan laptop) | `http://<IP-laptop>:8080/api` |

Alamat server juga bisa diganti langsung dari aplikasi: ikon server di halaman Login atau **Pengaturan → Alamat server REST API**.

Pengujian: `flutter analyze` dan `flutter test`.

## Pembagian Kerja & Branch Git

| Branch | Isi |
|---|---|
| `main` | Kode stabil hasil merge (untuk demo & pengumpulan) |
| `dev-orang1` | Backend CI4, fondasi Flutter, Auth, Dashboard, CRUD, dokumentasi |
| `dev-orang2` | Google ML Kit, catatan lokal (SQLite), notifikasi pengingat, pengujian |

### File milik Orang 1 (hindari konflik)

| Bagian | File |
|---|---|
| Backend CI4 | `app/Database/Migrations/*`, `app/Models/*`, `app/Controllers/Api/*`, `app/Filters/*`, `app/Config/Routes.php` |
| Core & Routing | `lib/main.dart`, `lib/routes/app_routes.dart`, `lib/routes/app_pages.dart` |
| Model & Service | `lib/models/*`, `lib/services/*` |
| Controller & UI | `lib/controllers/auth_controller.dart`, `lib/controllers/wishlist_controller.dart`, `lib/views/*` (kecuali halaman Orang 2), `lib/widgets/*` |

### Panduan integrasi untuk Orang 2

1. Buat halaman di `lib/views/` (mis. `scan_page.dart`, `notes_page.dart`, `reminder_page.dart`), lalu ganti `FeaturePlaceholderPage` pada route `AppRoutes.scan`, `AppRoutes.notes`, `AppRoutes.reminders` di `lib/routes/app_pages.dart`. Menu menuju halaman tersebut sudah tersedia di Dashboard (Menu Cepat) dan Pengaturan.
2. Halaman scan menerima argumen `ScanMode.labelHarga` atau `ScanMode.strukTransfer` (`Get.arguments`).
3. Simpan hasil olahan ML Kit lewat `WishlistController` (sudah terhubung ke REST API & otomatis memperbarui dashboard):

```dart
final c = Get.find<WishlistController>();

// Scan label harga -> langsung buat wishlist (sumber_input = ml_scan)
await c.createWishlistFromScan(namaBarang: 'Sepatu Running', hargaTarget: 749000);

// ...atau buka form yang sudah terisi agar pengguna bisa mengoreksi dulu
Get.toNamed(AppRoutes.wishlistForm,
    arguments: WishlistFormArgs.fromScan(namaBarang: 'Sepatu Running', hargaTarget: 749000));

// Scan struk transfer -> setoran ke wishlist terpilih
final tujuan = await c.getActiveWishlists();
await c.addSavingFromScan(wishlistId: tujuan.first.id, nominal: 250000);
```

## Fitur Orang 2 (Google ML Kit, Catatan, Pengingat)

| Fitur | Alur | File utama |
|---|---|---|
| Scan label harga → wishlist | Kamera/galeri → ML Kit OCR → Regex (`Rp 2.499.000` → `2499000`, pilih harga promo) → halaman konfirmasi (koreksi nama, harga, kategori, tanggal + estimasi nabung) → `POST /api/wishlists` dengan `sumber_input: ml_scan` | `services/mlkit_service.dart`, `services/text_parser_service.dart`, `views/scan_page.dart`, `views/scan_confirm_page.dart` |
| Scan bukti transfer → setoran | OCR → nominal & tanggal transaksi → pilih wishlist → validasi (tidak 0, tidak melebihi sisa target) → `POST /api/wishlists/{id}/savings` (`ml_scan`) → notifikasi instan saat target tercapai | sama + `controllers/wishlist_controller.dart` |
| Error kamera/ML Kit | Izin ditolak, kamera tidak ada, teks kosong (dengan cek foto gelap/buram), nominal tidak ditemukan → tombol **Coba Lagi** / **Input Manual** | `controllers/scan_controller.dart` |
| Catatan perbandingan harga | CRUD offline (SQLite), dikelompokkan per barang, toko termurah & selisih harga | `databases/db_helper.dart`, `controllers/note_controller.dart`, `views/notes_page.dart` |
| Pengingat & tools | Pengingat harian/sekali (SQLite + notifikasi terjadwal), Timer tantangan (`Timer.periodic`), simulasi proyeksi multi-wishlist (`Isolate`), cek deadline harian (`WorkManager`), uji notifikasi | `services/notification_service.dart`, `services/background_service.dart`, `views/reminder_tools_page.dart` |

## Checklist Luaran Wajib Orang 1

| Status | Luaran | Bukti |
|---|---|---|
| ✅ | Source code backend REST API | `backend/app/Controllers/Api/*` — CRUD wishlist, setoran, dashboard, auth + validasi |
| ✅ | Database & struktur tabel | Migration + `backend/database/tabungan_wishlist.sql` (kolom `sumber_input` untuk data ML Kit) |
| ✅ | Modul inti aplikasi Android | Login permanen, Dashboard KPI, CRUD wishlist, setoran/tarik, error handling dio |
| ✅ | Dokumentasi endpoint REST API | `docs/02_Dokumentasi_API.md` + koleksi Postman |
| ✅ | Dokumen analisis & desain sistem | `docs/01_Analisis_Kebutuhan_dan_Desain_Sistem.md` + `docs/diagrams/` |
>>>>>>> 2dfc7d7e22795ee4a7a4e1f6b5e394988016d88d
