# Backend REST API — Tabungan Wishlist (CodeIgniter 4)

REST API untuk aplikasi Android Tabungan Wishlist. Dokumentasi lengkap endpoint: [`../docs/02_Dokumentasi_API.md`](../docs/02_Dokumentasi_API.md).

## Instalasi

```bash
composer install
cp .env.example .env
php spark migrate
php spark db:seed DemoSeeder     # akun demo: demo@wishlist.test / password123
php spark serve --host 0.0.0.0 --port 8080
```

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
tests/api_smoke_test.sh                # uji otomatis 39 skenario endpoint
```

## Pengujian

```bash
bash tests/api_smoke_test.sh                       # server harus sudah berjalan
npx newman run ../docs/postman/Tabungan_Wishlist.postman_collection.json
```
