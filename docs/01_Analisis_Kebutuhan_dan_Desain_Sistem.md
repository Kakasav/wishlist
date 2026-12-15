# Dokumen Analisis Kebutuhan & Desain Sistem

**Aplikasi Android Tabungan Wishlist** — Integrated Project: Pengembangan Aplikasi Android Berbasis Google ML Kit dan REST API

| Item | Keterangan |
|---|---|
| Platform | Android (Flutter) + Backend REST API CodeIgniter 4 |
| Database | MySQL / MariaDB (alternatif SQLite untuk pengembangan) |
| Machine Learning | Google ML Kit — Text Recognition (scan label harga & struk transfer) |
| Penyusun dokumen | Orang 1 (Backend, Core Android & System Designer) |
| Rekan integrasi | Orang 2 (Google ML Kit, Notifikasi & Pengujian) |

---

> Seluruh diagram di dokumen ini ditulis dengan Mermaid (tampil otomatis di GitHub). Versi gambar PNG untuk laporan Word/PDF tersedia di [`docs/diagrams/`](diagrams/).

## 1. Latar Belakang Masalah

Banyak mahasiswa dan pekerja muda memiliki barang incaran (laptop, gawai, sepatu, tiket liburan) tetapi gagal mewujudkannya karena:

1. **Tidak ada target yang terukur.** Keinginan membeli barang tidak diterjemahkan menjadi nominal dan tenggat waktu yang jelas.
2. **Tidak tahu harus menabung berapa.** Tanpa perhitungan, orang tidak tahu besaran setoran harian/bulanan agar barang terbeli tepat waktu.
3. **Pencatatan manual merepotkan.** Mengetik ulang nama barang dan harga dari label toko, atau nominal dari bukti transfer, memakan waktu dan rawan salah ketik.
4. **Progres tidak terlihat.** Uang tabungan bercampur dengan uang harian sehingga motivasi menabung menurun.

**Solusi:** aplikasi Tabungan Wishlist yang:

- mencatat setiap barang incaran beserta harga target, tanggal target, dan foto;
- **menghitung otomatis rekomendasi setoran** harian/mingguan/bulanan;
- memakai **Google ML Kit** untuk membaca teks dari **label harga** (membuat wishlist) dan **struk transfer** (mencatat setoran) sehingga pengguna tidak perlu mengetik ulang;
- **mengolah hasil ML Kit** (bukan sekadar menampilkan): teks hasil OCR diekstrak menjadi nominal Rupiah, divalidasi, lalu dikirim ke REST API sehingga memengaruhi saldo, progres, status, dan rekomendasi setoran;
- menyimpan data di server melalui **REST API** sehingga data aman, bisa dipakai lintas perangkat, dan backend tidak bergantung pada satu jenis antarmuka.

## 2. Tujuan & Ruang Lingkup

**Tujuan:** membantu pengguna mencapai barang incaran tepat waktu melalui target terukur, rekomendasi setoran, dan pencatatan cepat berbasis ML Kit.

**Ruang lingkup:**

| Termasuk | Tidak termasuk |
|---|---|
| Registrasi, login, sesi otomatis, logout | Integrasi rekening bank / dompet digital |
| CRUD wishlist + foto | Transfer uang sungguhan |
| Pencatatan setoran & penarikan dana | Multi-mata uang |
| Dashboard KPI tabungan | Fitur sosial / berbagi wishlist |
| Scan label harga & struk transfer (ML Kit) | |
| Catatan lokal (SQLite) & pengingat menabung (notifikasi) | |

## 3. Pengguna (Aktor)

| Aktor | Deskripsi |
|---|---|
| **Pengguna** | Orang yang menabung untuk satu atau beberapa barang incaran. |
| **Google ML Kit** | Layanan on-device yang mengenali teks dari gambar kamera. |
| **REST API (Sistem Backend)** | Layanan CI4 yang memvalidasi, menghitung, dan menyimpan data ke database. |

## 4. Analisis Kebutuhan

### 4.1 Kebutuhan Fungsional

| Kode | Kebutuhan | Penanggung jawab |
|---|---|---|
| F-01 | Pengguna dapat mendaftar akun dan login dengan email & password. | Orang 1 |
| F-02 | Sesi login tersimpan (SharedPreferences) sehingga tidak perlu login ulang saat aplikasi dibuka kembali. | Orang 1 |
| F-03 | Pengguna dapat logout; data sesi lokal dihapus dan token dicabut di server. | Orang 1 |
| F-04 | Pengguna dapat mengatur Dark/Light Mode dan **Sembunyikan Saldo** (`Rp ••••••`) yang tersimpan permanen. | Orang 1 |
| F-05 | Dashboard menampilkan Total Tabungan Terkumpul, Total Harga Target, Sisa Dana Dibutuhkan, Persentase Progres Global, jumlah wishlist berjalan/tercapai, wishlist prioritas, dan riwayat terbaru. | Orang 1 |
| F-06 | **Create** wishlist manual: nama, kategori, harga target, tanggal target, foto, catatan + pratinjau rekomendasi setoran. | Orang 1 |
| F-07 | **Read** daftar wishlist dengan progress bar, filter status (Semua/Berjalan/Tercapai), pencarian, dan pull-to-refresh. | Orang 1 |
| F-08 | **Read** detail wishlist beserta riwayat setoran. | Orang 1 |
| F-09 | **Update** wishlist (harga, tanggal target, deskripsi, foto). | Orang 1 |
| F-10 | **Delete** wishlist beserta riwayatnya dengan dialog konfirmasi. | Orang 1 |
| F-11 | Mencatat **setoran** dan **penarikan darurat**; saldo langsung diperbarui dan status otomatis **Tercapai** saat 100 %. | Orang 1 |
| F-12 | Membatalkan transaksi setoran/penarikan yang salah input. | Orang 1 |
| F-13 | **Scan label harga** (ML Kit) → ekstraksi nama & harga → konfirmasi → wishlist baru (`sumber_input = ml_scan`). | Orang 2 (memakai fungsi Orang 1) |
| F-14 | **Scan struk transfer** (ML Kit) → ekstraksi nominal → pilih wishlist → setoran baru (`sumber_input = ml_scan`). | Orang 2 (memakai fungsi Orang 1) |
| F-15 | Catatan lokal (SQLite) dan pengingat menabung terjadwal (notifikasi). | Orang 2 |

### 4.2 Kebutuhan Non-Fungsional

| Kode | Aspek | Kebutuhan |
|---|---|---|
| NF-01 | Validasi | Validasi berlapis: di form Android (sebelum request) **dan** di controller CI4 (sebelum disimpan). |
| NF-02 | Error handling | Semua kegagalan jaringan (tanpa internet, timeout, 400/401/404/422/500, JSON rusak) diterjemahkan menjadi pesan yang jelas + tombol **Coba Lagi**. |
| NF-03 | Keamanan | Password di-hash (`password_hash`/bcrypt); endpoint data wajib token Bearer; token disimpan di DB sebagai hash SHA-256; data user terisolasi (user A tidak bisa membaca/mengubah data user B). |
| NF-04 | Konsistensi data | Perubahan saldo memakai transaksi database (setoran + update saldo atomik). Penarikan tidak boleh melebihi saldo. |
| NF-05 | Interoperabilitas | Kontrak JSON seragam `{success, message, data}` sehingga backend dapat dipakai klien selain Android (web, Postman). CORS aktif. |
| NF-06 | UX | Setiap daftar menangani 4 kondisi: *loading*, *error*, *kosong*, *data tersedia*. Format Rupiah & tanggal Indonesia. |
| NF-07 | Portabilitas | Backend berjalan di MySQL (XAMPP) maupun SQLite; alamat server dapat diganti dari aplikasi (emulator / HP fisik). |

## 5. Arsitektur Sistem

```mermaid
flowchart LR
    U([Pengguna]) --> A

    subgraph A[Android Application - Flutter + GetX]
        V[Views / Widgets] --> C[Controllers<br/>AuthController<br/>WishlistController]
        C --> S[Services<br/>ApiClient dio + ApiException<br/>WishlistService, AuthService]
        C --> P[(SharedPreferences<br/>sesi, tema, privasi saldo)]
        CAM[Kamera] --> ML[Google ML Kit<br/>Text Recognition]
        ML --> PROC[Pengolahan Hasil<br/>ekstraksi nominal Rupiah,<br/>validasi, konfirmasi]
        PROC --> C
    end

    S -- HTTP JSON + Bearer token --> API

    subgraph B[Backend - CodeIgniter 4]
        API[Routes + Filter<br/>cors, apiauth] --> CT[Controllers Api<br/>Auth, Wishlist,<br/>Savings, Dashboard]
        CT --> M[Models<br/>UserModel, WishlistModel,<br/>SavingsModel]
    end

    M --> DB[(MySQL<br/>users, wishlists,<br/>savings_history)]
```

**Alur sistem utama** (sesuai ketentuan proyek):

`Pengguna → Android Application → Google ML Kit → Pengolahan Hasil → REST API → Database → Tampil di Dashboard`

### 5.1 Lapisan Aplikasi Android

| Lapisan | Folder | Isi |
|---|---|---|
| Routing | `lib/routes` | `AppRoutes` (nama route) & `AppPages` (GetPage + binding) |
| View | `lib/views`, `lib/widgets` | Halaman & komponen UI (Material 3) |
| Controller | `lib/controllers` | State reaktif GetX (`.obs`, `Obx`) |
| Service | `lib/services` | `ApiClient` (dio, interceptor token, LogInterceptor, timeout), `ApiException`, `StorageService` |
| Model | `lib/models` | `WishlistModel`, `SavingsModel`, `DashboardModel`, `UserModel` |
| Utilitas | `lib/utils` | Format Rupiah/tanggal, validator, kalkulator rekomendasi, tema |

### 5.2 Lapisan Backend CI4

| Komponen | File |
|---|---|
| Migration | `app/Database/Migrations/*` |
| Model | `app/Models/UserModel.php`, `WishlistModel.php`, `SavingsModel.php` |
| Controller | `app/Controllers/Api/{Auth,Wishlist,Savings,Dashboard}Controller.php` (turunan `ResourceController` via `BaseApiController`) |
| Filter | `app/Filters/Cors.php`, `app/Filters/ApiAuth.php` |
| Validasi khusus | `app/Validation/WishlistRules.php` (`tanggal_tidak_lampau`), `app/Language/id/Validation.php` |
| Rute | `app/Config/Routes.php` |

## 6. Use Case

```mermaid
flowchart LR
    P([Pengguna])
    ML([Google ML Kit])

    subgraph SYS[Sistem Tabungan Wishlist]
        UC1((Registrasi / Login))
        UC2((Logout))
        UC3((Atur tema &<br/>sembunyikan saldo))
        UC4((Lihat dashboard))
        UC5((Kelola wishlist<br/>CRUD))
        UC6((Catat setoran /<br/>tarik dana))
        UC7((Scan label harga))
        UC8((Scan struk transfer))
        UC9((Catatan lokal))
        UC10((Pengingat menabung))
    end

    P --- UC1 & UC2 & UC3 & UC4 & UC5 & UC6 & UC7 & UC8 & UC9 & UC10
    UC7 -. include .-> UC5
    UC8 -. include .-> UC6
    UC7 --- ML
    UC8 --- ML
```

| Use case | Aktor | Skenario utama |
|---|---|---|
| Login | Pengguna | Isi email & password → validasi lokal → `POST /auth/login` → token & data user disimpan di SharedPreferences → ke Dashboard. |
| Kelola wishlist | Pengguna | Tambah/ubah lewat form (rekomendasi setoran dihitung otomatis) → `POST`/`PUT /wishlists` → unggah foto (opsional) → daftar & dashboard diperbarui. |
| Catat setoran | Pengguna | Pilih wishlist → modal Setor/Tarik → `POST /wishlists/{id}/savings` → saldo, progres, status & rekomendasi diperbarui. |
| Scan label harga | Pengguna, ML Kit | Kamera → ML Kit membaca teks → aplikasi mengekstrak nama & harga → halaman konfirmasi (form terisi otomatis) → `POST /wishlists` dengan `sumber_input = ml_scan`. |
| Scan struk transfer | Pengguna, ML Kit | Kamera → ML Kit membaca teks → ekstraksi nominal transfer → pilih wishlist tujuan → `POST /wishlists/{id}/savings` dengan `sumber_input = ml_scan`. |

## 7. Diagram Alur (Flowchart)

### 7.1 Login & Sesi Otomatis

```mermaid
flowchart TD
    A([Aplikasi dibuka]) --> B{logged_in & token<br/>ada di SharedPreferences?}
    B -- Ya --> H[Dashboard]
    B -- Tidak --> L[Halaman Login]
    L --> V{Validasi form<br/>email & password}
    V -- Tidak valid --> L
    V -- Valid --> R[POST /api/auth/login]
    R --> S{Respons}
    S -- 200 --> SV[Simpan logged_in, token, user] --> H
    S -- 401 / error jaringan --> E[Snackbar pesan ApiException] --> L
    H --> X{Server membalas 401?}
    X -- Ya --> CL[Hapus sesi lokal] --> L
```

### 7.2 Catat Setoran / Tarik Dana

```mermaid
flowchart TD
    A([Tekan Setor / Tarik]) --> B[Modal: tipe, nominal, catatan]
    B --> C{"Validasi Android:<br/>nominal > 0,<br/>tarik ≤ saldo"}
    C -- Gagal --> B
    C -- Lolos --> D[POST /api/wishlists/id/savings]
    D --> E{Validasi CI4}
    E -- 400 / 422 --> F[Pesan error] --> B
    E -- Lolos --> G[Transaksi DB:<br/>insert savings_history<br/>update dana_terkumpul]
    G --> H{"dana ≥ harga target?"}
    H -- Ya --> I[status = tercapai]
    H -- Tidak --> J[status = berjalan<br/>hitung ulang rekomendasi]
    I & J --> K[Respons 201 + wishlist terbaru]
    K --> L[Detail, Daftar & Dashboard diperbarui]
```

### 7.3 Integrasi Google ML Kit (Scan Label Harga)

```mermaid
sequenceDiagram
    actor U as Pengguna
    participant Cam as Kamera
    participant ML as Google ML Kit
    participant App as Pengolahan Hasil (Orang 2)
    participant WC as WishlistController (Orang 1)
    participant API as REST API CI4
    participant DB as MySQL

    U->>Cam: Arahkan ke label harga
    Cam->>ML: InputImage
    ML-->>App: RecognizedText (blok teks)
    App->>App: Ekstrak nama barang & nominal "Rp 1.299.000" -> 1299000
    App->>U: Halaman konfirmasi (dapat dikoreksi)
    U->>App: Simpan
    App->>WC: createWishlistFromScan(nama, harga, tanggal)
    WC->>API: POST /api/wishlists {sumber_input: "ml_scan"}
    API->>API: Validasi + hitung status & rekomendasi
    API->>DB: INSERT wishlists
    API-->>WC: 201 {success, message, data}
    WC-->>U: Snackbar berhasil, Dashboard diperbarui
```

## 8. Desain Database

### 8.1 ERD

```mermaid
erDiagram
    users ||--o{ wishlists : memiliki
    wishlists ||--o{ savings_history : mencatat

    users {
        INT id PK
        VARCHAR name
        VARCHAR email UK
        VARCHAR password "bcrypt"
        VARCHAR api_token "SHA-256 token"
        DATETIME created_at
        DATETIME updated_at
    }
    wishlists {
        INT id PK
        INT user_id FK
        VARCHAR nama_barang
        VARCHAR kategori
        BIGINT harga_target
        BIGINT dana_terkumpul
        DATE tanggal_target
        VARCHAR foto
        TEXT catatan
        VARCHAR sumber_input "manual | ml_scan"
        VARCHAR status "berjalan | tercapai"
        BIGINT rekomendasi_harian
        BIGINT rekomendasi_bulanan
        DATETIME created_at
        DATETIME updated_at
    }
    savings_history {
        INT id PK
        INT wishlist_id FK
        VARCHAR tipe "setor | tarik"
        BIGINT nominal
        VARCHAR catatan
        VARCHAR sumber_input "manual | ml_scan"
        DATETIME tanggal
        DATETIME created_at
        DATETIME updated_at
    }
```

### 8.2 Kamus Data

**`users`**

| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK, AI | |
| name | VARCHAR(100) | Nama pengguna |
| email | VARCHAR(150), UNIQUE | Email login |
| password | VARCHAR(255) | Hash bcrypt |
| api_token | VARCHAR(64), NULL | Hash SHA-256 token Bearer aktif; NULL setelah logout |

**`wishlists`**

| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK, AI | |
| user_id | INT UNSIGNED, FK → users.id (CASCADE) | Pemilik |
| nama_barang | VARCHAR(150) | Wajib, 3–150 karakter |
| kategori | VARCHAR(50), NULL | Elektronik, Fashion, dll. |
| harga_target | BIGINT UNSIGNED | Rupiah (bilangan bulat > 0) |
| dana_terkumpul | BIGINT UNSIGNED | Saldo terkini (diperbarui oleh transaksi) |
| tanggal_target | DATE | Tidak boleh sebelum hari ini saat dibuat/diubah |
| foto | VARCHAR(255), NULL | Path relatif `uploads/wishlists/...` atau URL |
| catatan | TEXT, NULL | |
| sumber_input | VARCHAR(20) | `manual` atau `ml_scan` (hasil olahan ML Kit) |
| status | VARCHAR(20) | `berjalan` / `tercapai` (otomatis) |
| rekomendasi_harian | BIGINT UNSIGNED | Dihitung server |
| rekomendasi_bulanan | BIGINT UNSIGNED | Dihitung server |

**`savings_history`**

| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK, AI | |
| wishlist_id | INT UNSIGNED, FK → wishlists.id (CASCADE) | |
| tipe | VARCHAR(10) | `setor` / `tarik` |
| nominal | BIGINT UNSIGNED | > 0 |
| catatan | VARCHAR(255), NULL | |
| sumber_input | VARCHAR(20) | `manual` / `ml_scan` (scan struk transfer) |
| tanggal | DATETIME | Waktu transaksi |

File: migration di `backend/app/Database/Migrations/`, skrip SQL di `backend/database/tabungan_wishlist.sql`.

## 9. Logika Bisnis

### 9.1 Rekomendasi Setoran

Dihitung identik di backend (`WishlistModel::hitungRekomendasi`) dan Android (`SavingsCalculator`) agar pratinjau di form sama dengan hasil server.

```
sisa_dana   = max(0, harga_target − dana_terkumpul)
sisa_hari   = max(0, tanggal_target − hari_ini)
hari        = max(1, sisa_hari)              // lewat tenggat → harus dipenuhi sekaligus
harian      = ceil(sisa_dana / hari)
bulanan     = ceil(sisa_dana / max(1, ceil(hari / 30)))
```

Contoh: target Rp 3.000.000 dalam 90 hari → **Rp 33.334/hari** atau **Rp 1.000.000/bulan**.

### 9.2 Status Otomatis

- `tercapai` jika `harga_target > 0` dan `dana_terkumpul ≥ harga_target`, selain itu `berjalan`.
- Dihitung ulang setiap kali ada setoran, penarikan, pembatalan transaksi, atau perubahan harga target.

### 9.3 Aturan Transaksi

- Setoran menambah saldo; penarikan mengurangi saldo dan **ditolak (422)** bila melebihi saldo.
- Pembatalan setoran ditolak bila saldo akan menjadi negatif (dananya sudah ditarik).
- Insert riwayat + update saldo dibungkus **transaksi database**.

### 9.4 Progres Global Dashboard

`progress_global = Σ min(dana_terkumpul, harga_target) / Σ harga_target × 100` — kelebihan setoran pada satu barang tidak menggelembungkan progres barang lain.

## 10. Desain Antarmuka

| Halaman | File | Keterangan |
|---|---|---|
| Login / Daftar | `login_page.dart`, `register_page.dart` | Validasi form, tombol ganti alamat server |
| Dashboard | `dashboard_page.dart` | Kartu Total Tabungan + progres global, KPI, Menu Cepat (termasuk Scan ML Kit), wishlist prioritas, riwayat terbaru |
| Daftar Wishlist | `wishlist_list_page.dart` | Filter chip, pencarian, pull-to-refresh, 4 kondisi tampilan |
| Detail Wishlist | `wishlist_detail_page.dart` | FutureBuilder, progres, rekomendasi, riwayat setoran, edit/hapus |
| Form Tambah/Edit | `wishlist_form_page.dart` | Input Rupiah berformat, date picker, foto, pratinjau rekomendasi; dapat diisi otomatis dari hasil ML Kit |
| Modal Setor/Tarik | `widgets/savings_sheet.dart` | Segmented Setor/Tarik, nominal cepat (rekomendasi) |
| Pengaturan | `settings_page.dart` | Dark mode, sembunyikan saldo, menu fitur Orang 2, alamat server, logout |

Tangkapan layar tersedia di folder [`docs/screenshots`](screenshots/).

| Dashboard | Daftar | Detail | Setoran |
|---|---|---|---|
| ![](screenshots/01_dashboard.png) | ![](screenshots/02_daftar_wishlist.png) | ![](screenshots/03_detail_wishlist.png) | ![](screenshots/04_modal_setoran.png) |

| Form + rekomendasi | Validasi | Dark mode & privasi | Error jaringan |
|---|---|---|---|
| ![](screenshots/05_form_rekomendasi.png) | ![](screenshots/08_validasi_form.png) | ![](screenshots/06_pengaturan_dark.png) | ![](screenshots/07_error_offline.png) |

## 11. Titik Integrasi dengan Orang 2

| Kebutuhan Orang 2 | Disediakan Orang 1 |
|---|---|
| Membuat wishlist dari scan label harga | `WishlistController.createWishlistFromScan(namaBarang, hargaTarget, {tanggalTarget, kategori, catatan, fotoPath})` atau buka form terisi: `Get.toNamed(AppRoutes.wishlistForm, arguments: WishlistFormArgs.fromScan(...))` |
| Menambah setoran dari scan struk | `WishlistController.addSavingFromScan(wishlistId, nominal, {catatan})` |
| Memilih wishlist tujuan setoran | `WishlistController.getActiveWishlists()` |
| Navigasi ke halaman ML Kit / Catatan / Pengingat | Route `AppRoutes.scan` (argumen `ScanMode.labelHarga` / `ScanMode.strukTransfer`), `AppRoutes.notes`, `AppRoutes.reminders` di `app_pages.dart` (ganti `FeaturePlaceholderPage`) |
| Endpoint backend | `POST /api/wishlists` dan `POST /api/wishlists/{id}/savings` dengan `sumber_input = "ml_scan"` |
