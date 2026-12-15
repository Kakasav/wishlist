# Dokumentasi Endpoint REST API — Tabungan Wishlist

Backend: **CodeIgniter 4** · Format data: **JSON** · Autentikasi: **Bearer token**

| Lingkungan | Base URL |
|---|---|
| Laptop / Postman | `http://localhost:8080/api` |
| Emulator Android | `http://10.0.2.2:8080/api` |
| HP fisik (satu Wi-Fi) | `http://<IP-laptop>:8080/api` (jalankan `php spark serve --host 0.0.0.0`) |

Koleksi Postman siap impor: [`docs/postman/Tabungan_Wishlist.postman_collection.json`](postman/Tabungan_Wishlist.postman_collection.json) (24 request + test otomatis; token tersimpan otomatis setelah request **Login**).

---

## 1. Konvensi Umum

### 1.1 Header

| Header | Nilai | Keterangan |
|---|---|---|
| `Content-Type` | `application/json` | Body juga boleh `x-www-form-urlencoded` / `form-data` (seperti contoh modul) |
| `Accept` | `application/json` | Agar error bawaan framework juga berbentuk JSON |
| `Authorization` | `Bearer <token>` | Wajib untuk semua endpoint kecuali register & login |

### 1.2 Format Respons (kontrak JSON yang disepakati Orang 1 & Orang 2)

Sukses:

```json
{
  "success": true,
  "message": "Wishlist berhasil ditambahkan",
  "data": { }
}
```

Gagal:

```json
{
  "success": false,
  "message": "Validasi gagal",
  "errors": {
    "nama_barang": "Nama barang minimal 3 karakter.",
    "harga_target": "Harga target harus berupa angka bulat lebih dari 0."
  }
}
```

### 1.3 Kode Status HTTP

| Kode | Arti | Contoh |
|---|---|---|
| 200 | OK | GET, PUT, DELETE berhasil |
| 201 | Created | Wishlist / transaksi / akun baru dibuat |
| 400 | Bad Request | Validasi gagal, JSON rusak, body kosong |
| 401 | Unauthorized | Token tidak ada / salah / sudah logout; email/password salah |
| 404 | Not Found | Data tidak ditemukan atau milik user lain |
| 422 | Unprocessable | Aturan bisnis dilanggar (tarik melebihi saldo, setor melebihi sisa target / ke wishlist yang sudah tercapai) |
| 500 | Server Error | Kesalahan server / database |

### 1.4 Objek `Wishlist`

| Field | Tipe | Keterangan |
|---|---|---|
| `id` | int | |
| `user_id` | int | Pemilik |
| `nama_barang` | string | |
| `kategori` | string \| null | |
| `harga_target` | int | Rupiah |
| `dana_terkumpul` | int | Rupiah |
| `sisa_dana` | int | `max(0, harga_target − dana_terkumpul)` |
| `progress_persen` | number | 0–100 |
| `tanggal_target` | string | `YYYY-MM-DD` |
| `sisa_hari` | int | Hari tersisa menuju tanggal target (0 jika lewat) |
| `rekomendasi_harian` | int | Setoran per hari agar tercapai tepat waktu |
| `rekomendasi_bulanan` | int | Setoran per bulan |
| `foto` | string \| null | Path relatif (`uploads/wishlists/...`) → URL = `http://host:8080/` + path |
| `catatan` | string \| null | |
| `sumber_input` | string | `manual` \| `ml_scan` |
| `status` | string | `berjalan` \| `tercapai` (otomatis) |
| `created_at`, `updated_at` | string | `YYYY-MM-DD HH:MM:SS` |

### 1.5 Objek `Saving` (riwayat transaksi)

| Field | Tipe | Keterangan |
|---|---|---|
| `id` | int | |
| `wishlist_id` | int | |
| `tipe` | string | `setor` \| `tarik` |
| `nominal` | int | Rupiah |
| `catatan` | string \| null | |
| `sumber_input` | string | `manual` \| `ml_scan` |
| `tanggal` | string | `YYYY-MM-DD HH:MM:SS` |
| `created_at` | string | |

---

## 2. Ringkasan Endpoint

| No | Method | URL | Auth | Fungsi |
|---|---|---|---|---|
| 1 | POST | `/auth/register` | – | Daftar akun |
| 2 | POST | `/auth/login` | – | Login, mendapatkan token |
| 3 | GET | `/auth/me` | ✔ | Profil user login |
| 4 | POST | `/auth/logout` | ✔ | Cabut token |
| 5 | GET | `/dashboard` | ✔ | Ringkasan KPI tabungan |
| 6 | GET | `/wishlists` | ✔ | Daftar wishlist (filter & cari) |
| 7 | GET | `/wishlists/{id}` | ✔ | Detail + riwayat setoran |
| 8 | POST | `/wishlists` | ✔ | Tambah wishlist (manual / ML Kit) |
| 9 | PUT | `/wishlists/{id}` | ✔ | Ubah wishlist (`PATCH` juga diterima) |
| 10 | DELETE | `/wishlists/{id}` | ✔ | Hapus wishlist + riwayat |
| 11 | POST | `/wishlists/{id}/foto` | ✔ | Unggah foto barang (multipart) |
| 12 | GET | `/wishlists/{id}/savings` | ✔ | Riwayat setoran |
| 13 | POST | `/wishlists/{id}/savings` | ✔ | Catat setoran / tarik dana |
| 14 | DELETE | `/wishlists/{id}/savings/{savingId}` | ✔ | Batalkan transaksi |

---

## 3. Autentikasi

### 3.1 `POST /auth/register`

| Parameter (body) | Tipe | Aturan |
|---|---|---|
| `name` | string | wajib, 3–100 karakter |
| `email` | string | wajib, email valid, unik |
| `password` | string | wajib, 6–72 karakter |

Request:

```json
{ "name": "Budi Santoso", "email": "budi@example.com", "password": "rahasia1" }
```

Respons **201**:

```json
{
  "success": true,
  "message": "Registrasi berhasil",
  "data": {
    "user": { "id": 2, "name": "Budi Santoso", "email": "budi@example.com", "created_at": "2026-12-14 22:40:06" },
    "token": "0eff41dbff69988fceece28128ec27ab7d084bc86a898575e5721de58e5c1111"
  }
}
```

Respons **400**:

```json
{
  "success": false,
  "message": "Validasi gagal",
  "errors": {
    "name": "Nama minimal 3 karakter.",
    "email": "Email sudah terdaftar.",
    "password": "Password minimal 6 karakter."
  }
}
```

### 3.2 `POST /auth/login`

| Parameter (body) | Tipe | Aturan |
|---|---|---|
| `email` | string | wajib, email valid |
| `password` | string | wajib |

Request:

```json
{ "email": "demo@wishlist.test", "password": "password123" }
```

Respons **200**:

```json
{
  "success": true,
  "message": "Login berhasil",
  "data": {
    "user": { "id": 1, "name": "Pengguna Demo", "email": "demo@wishlist.test", "created_at": "2026-12-14 14:39:24" },
    "token": "42474fead774135fd89032732423b23388d94f9252d51ae789537c81396f53f7"
  }
}
```

Respons **401**:

```json
{ "success": false, "message": "Email atau password salah." }
```

> Setiap login menghasilkan token baru (token lama tidak berlaku lagi). Simpan token lalu kirim di header `Authorization: Bearer <token>`.

### 3.3 `GET /auth/me`

Respons **200**:

```json
{
  "success": true,
  "message": "Data pengguna",
  "data": { "id": 1, "name": "Pengguna Demo", "email": "demo@wishlist.test", "created_at": "2026-12-14 14:39:24" }
}
```

Respons **401** (berlaku untuk semua endpoint ber-auth bila token salah/tidak ada):

```json
{ "success": false, "message": "Sesi tidak valid atau sudah berakhir. Silakan login kembali." }
```

### 3.4 `POST /auth/logout`

Respons **200**:

```json
{ "success": true, "message": "Logout berhasil", "data": null }
```

---

## 4. Dashboard

### 4.1 `GET /dashboard`

Respons **200**:

```json
{
  "success": true,
  "message": "Ringkasan dashboard berhasil diambil",
  "data": {
    "ringkasan": {
      "total_terkumpul": 3050000,
      "total_target": 10450000,
      "sisa_dana": 7400000,
      "progress_global": 29.19,
      "jumlah_wishlist": 3,
      "jumlah_berjalan": 2,
      "jumlah_tercapai": 1
    },
    "prioritas": [
      {
        "id": 3, "user_id": 1, "nama_barang": "Headphone Bluetooth", "kategori": "Elektronik",
        "harga_target": 1200000, "dana_terkumpul": 300000, "sisa_dana": 900000, "progress_persen": 25,
        "tanggal_target": "2027-01-28", "sisa_hari": 45,
        "rekomendasi_harian": 20000, "rekomendasi_bulanan": 450000,
        "foto": null, "catatan": "Data contoh", "sumber_input": "manual", "status": "berjalan",
        "created_at": "2026-12-14 14:39:24", "updated_at": "2026-12-14 14:39:24"
      }
    ],
    "riwayat_terbaru": [
      {
        "id": 5, "wishlist_id": 3, "tipe": "tarik", "nominal": 100000, "catatan": "Penarikan darurat",
        "sumber_input": "manual", "tanggal": "2026-12-05 14:39:24", "created_at": "2026-12-14 14:39:24",
        "nama_barang": "Headphone Bluetooth"
      }
    ]
  }
}
```

| Field ringkasan | Rumus |
|---|---|
| `total_terkumpul` | Σ dana_terkumpul |
| `total_target` | Σ harga_target |
| `sisa_dana` | Σ max(0, harga_target − dana_terkumpul) |
| `progress_global` | Σ min(dana_terkumpul, harga_target) / Σ harga_target × 100 |
| `prioritas` | Maks. 5 wishlist **berjalan** dengan tanggal target terdekat |
| `riwayat_terbaru` | 5 transaksi terakhir semua wishlist |

---

## 5. Wishlist

### 5.1 `GET /wishlists`

| Query | Tipe | Keterangan |
|---|---|---|
| `status` | string | opsional: `semua` (default), `berjalan`, `tercapai` |
| `q` | string | opsional: cari berdasarkan nama barang |

Contoh: `GET /wishlists?status=berjalan&q=laptop`

Respons **200**: `data` berupa array objek Wishlist, diurutkan status (berjalan dahulu) lalu tanggal target terdekat.

```json
{
  "success": true,
  "message": "Data wishlist berhasil diambil",
  "data": [
    {
      "id": 1, "user_id": 1, "nama_barang": "Laptop Kuliah", "kategori": "Elektronik",
      "harga_target": 8500000, "dana_terkumpul": 2000000, "sisa_dana": 6500000, "progress_persen": 23.53,
      "tanggal_target": "2027-04-13", "sisa_hari": 120,
      "rekomendasi_harian": 54167, "rekomendasi_bulanan": 1625000,
      "foto": null, "catatan": "Data contoh", "sumber_input": "manual", "status": "berjalan",
      "created_at": "2026-12-14 14:39:24", "updated_at": "2026-12-14 14:39:24"
    }
  ]
}
```

Respons **400** (status tidak dikenal):

```json
{ "success": false, "message": "Validasi gagal", "errors": { "status": "Status harus salah satu dari: semua, berjalan, tercapai." } }
```

### 5.2 `GET /wishlists/{id}`

Respons **200**: objek Wishlist + array `riwayat` (urut terbaru).

```json
{
  "success": true,
  "message": "Detail wishlist berhasil diambil",
  "data": {
    "id": 4, "user_id": 1, "nama_barang": "Kamera Mirrorless", "kategori": "Elektronik",
    "harga_target": 2500000, "dana_terkumpul": 800000, "sisa_dana": 1700000, "progress_persen": 32,
    "tanggal_target": "2027-03-14", "sisa_hari": 90,
    "rekomendasi_harian": 18889, "rekomendasi_bulanan": 566667,
    "foto": null, "catatan": "scan label harga", "sumber_input": "ml_scan", "status": "berjalan",
    "created_at": "2026-12-14 14:39:44", "updated_at": "2026-12-14 14:39:44",
    "riwayat": [
      { "id": 8, "wishlist_id": 4, "tipe": "tarik", "nominal": 200000, "catatan": null, "sumber_input": "manual", "tanggal": "2026-12-14 14:39:44", "created_at": "2026-12-14 14:39:44" },
      { "id": 6, "wishlist_id": 4, "tipe": "setor", "nominal": 1000000, "catatan": "gaji", "sumber_input": "manual", "tanggal": "2026-12-14 14:39:44", "created_at": "2026-12-14 14:39:44" }
    ]
  }
}
```

Respons **404**:

```json
{ "success": false, "message": "Wishlist tidak ditemukan." }
```

### 5.3 `POST /wishlists`

| Parameter (body) | Tipe | Aturan |
|---|---|---|
| `nama_barang` | string | **wajib**, 3–150 karakter |
| `kategori` | string | opsional, maks. 50 |
| `harga_target` | int | **wajib**, bilangan bulat > 0, maks. 999.999.999.999 |
| `tanggal_target` | string | **wajib**, format `YYYY-MM-DD`, tidak boleh sebelum hari ini |
| `catatan` | string | opsional, maks. 1000 |
| `sumber_input` | string | opsional: `manual` (default) atau `ml_scan` |

Server otomatis mengisi `dana_terkumpul = 0`, `foto = null`, `status`, `rekomendasi_harian`, `rekomendasi_bulanan`. Field `foto` **tidak** bisa diisi lewat JSON (diabaikan bila dikirim); unggah foto memakai endpoint 5.6.

Request (hasil scan label harga ML Kit):

```json
{
  "nama_barang": "Kamera Mirrorless",
  "kategori": "Elektronik",
  "harga_target": 3000000,
  "tanggal_target": "2027-03-14",
  "sumber_input": "ml_scan",
  "catatan": "scan label harga"
}
```

Respons **201**:

```json
{
  "success": true,
  "message": "Wishlist berhasil ditambahkan",
  "data": {
    "id": 4, "user_id": 1, "nama_barang": "Kamera Mirrorless", "kategori": "Elektronik",
    "harga_target": 3000000, "dana_terkumpul": 0, "sisa_dana": 3000000, "progress_persen": 0,
    "tanggal_target": "2027-03-14", "sisa_hari": 90,
    "rekomendasi_harian": 33334, "rekomendasi_bulanan": 1000000,
    "foto": null, "catatan": "scan label harga", "sumber_input": "ml_scan", "status": "berjalan",
    "created_at": "2026-12-14 14:39:44", "updated_at": "2026-12-14 14:39:44"
  }
}
```

Respons **400**:

```json
{
  "success": false,
  "message": "Validasi gagal",
  "errors": {
    "nama_barang": "Nama barang minimal 3 karakter.",
    "harga_target": "Harga target harus berupa angka bulat lebih dari 0.",
    "tanggal_target": "Tanggal target tidak boleh sebelum hari ini.",
    "sumber_input": "Sumber input harus salah satu dari: manual,ml_scan."
  }
}
```

Respons **400** (body JSON rusak):

```json
{ "success": false, "message": "Format JSON pada body request tidak valid." }
```

### 5.4 `PUT /wishlists/{id}`

Field sama dengan 5.3, **semuanya opsional** (kirim hanya yang diubah), minimal satu field. Untuk menghapus foto kirim `"foto": null` (file lama ikut dihapus); mengirim path foto lain ditolak **400**. Tanggal target lama yang sudah lewat boleh dikirim ulang tanpa perubahan; tanggal baru tidak boleh sebelum hari ini. Status & rekomendasi dihitung ulang otomatis.

Request:

```json
{ "harga_target": 2500000 }
```

Respons **200**: objek Wishlist terbaru, `message: "Wishlist berhasil diubah"`.

Respons **400** (tanpa field):

```json
{ "success": false, "message": "Tidak ada data yang diubah. Kirim minimal satu field: nama_barang, kategori, harga_target, tanggal_target, catatan, sumber_input, atau foto: null." }
```

### 5.5 `DELETE /wishlists/{id}`

Menghapus wishlist, seluruh riwayat setorannya, dan file fotonya.

Respons **200**: `data` = objek wishlist yang dihapus.

```json
{ "success": true, "message": "Wishlist beserta riwayat setorannya berhasil dihapus", "data": { "id": 5, "...": "..." } }
```

Respons **404**: `{ "success": false, "message": "Wishlist tidak ditemukan." }`

### 5.6 `POST /wishlists/{id}/foto`

`Content-Type: multipart/form-data`

| Field | Tipe | Aturan |
|---|---|---|
| `foto` | file | wajib, gambar JPG/PNG/WEBP, maks. 4 MB |

Respons **200**: objek Wishlist dengan `foto` = `"uploads/wishlists/1797259206_004c5273da4a8eff1704.png"`. Foto lama otomatis dihapus.

Respons **400**:

```json
{ "success": false, "message": "Validasi gagal", "errors": { "foto": "Foto harus berupa file gambar." } }
```

---

## 6. Setoran & Tarik Dana

### 6.1 `GET /wishlists/{id}/savings`

Respons **200**: array objek Saving (terbaru dahulu).

### 6.2 `POST /wishlists/{id}/savings`

| Parameter (body) | Tipe | Aturan |
|---|---|---|
| `tipe` | string | opsional: `setor` (default) atau `tarik` |
| `nominal` | int | **wajib**, bilangan bulat > 0; untuk `setor` tidak boleh melebihi sisa target, untuk `tarik` tidak boleh melebihi dana terkumpul |
| `catatan` | string | opsional, maks. 255 |
| `sumber_input` | string | opsional: `manual` (default) atau `ml_scan` (hasil scan struk transfer) |
| `tanggal` | string | opsional, `YYYY-MM-DD` atau `YYYY-MM-DD HH:MM:SS` (default: sekarang), tidak boleh di masa depan (toleransi 1 hari untuk selisih zona waktu) |

Efek: `dana_terkumpul` diperbarui dengan satu `UPDATE` atomik bersyarat di dalam transaksi database (dua setoran bersamaan tidak saling menimpa dan tidak bisa melewati batas); `status` menjadi `tercapai` saat dana ≥ harga target (kembali `berjalan` bila dana ditarik).

Request (setoran hasil scan struk ML Kit):

```json
{ "tipe": "setor", "nominal": 1500000, "sumber_input": "ml_scan" }
```

Respons **201**:

```json
{
  "success": true,
  "message": "Setoran berhasil dicatat. Selamat, target wishlist tercapai!",
  "data": {
    "saving": {
      "id": 7, "wishlist_id": 4, "tipe": "setor", "nominal": 1500000, "catatan": null,
      "sumber_input": "ml_scan", "tanggal": "2026-12-14 14:39:44", "created_at": "2026-12-14 14:39:44"
    },
    "wishlist": {
      "id": 4, "nama_barang": "Kamera Mirrorless", "harga_target": 2500000, "dana_terkumpul": 2500000,
      "sisa_dana": 0, "progress_persen": 100, "status": "tercapai",
      "rekomendasi_harian": 0, "rekomendasi_bulanan": 0, "...": "..."
    }
  }
}
```

Respons **400**:

```json
{
  "success": false,
  "message": "Validasi gagal",
  "errors": {
    "tipe": "Tipe transaksi harus \"setor\" atau \"tarik\".",
    "nominal": "Nominal harus berupa angka bulat lebih dari 0."
  }
}
```

Respons **422** (tarik melebihi saldo):

```json
{
  "success": false,
  "message": "Saldo tidak mencukupi.",
  "errors": { "nominal": "Nominal penarikan melebihi dana terkumpul (Rp 800.000)." }
}
```

Respons **422** (setor melebihi sisa target):

```json
{
  "success": false,
  "message": "Setoran melebihi sisa target.",
  "errors": { "nominal": "Nominal setoran melebihi sisa target (Rp 1.500.000)." }
}
```

Respons **422** (wishlist sudah tercapai):

```json
{
  "success": false,
  "message": "Target wishlist sudah tercapai.",
  "errors": { "nominal": "Wishlist ini sudah tercapai, tidak perlu setoran lagi." }
}
```

### 6.3 `DELETE /wishlists/{id}/savings/{savingId}`

Membatalkan satu transaksi dan mengembalikan efeknya pada saldo.

Respons **200**:

```json
{
  "success": true,
  "message": "Transaksi berhasil dibatalkan",
  "data": { "saving": { "id": 7, "...": "..." }, "wishlist": { "id": 4, "dana_terkumpul": 800000, "status": "berjalan", "...": "..." } }
}
```

Respons **404**: `{ "success": false, "message": "Transaksi tidak ditemukan." }`

Respons **422**: `{ "success": false, "message": "Setoran ini tidak bisa dibatalkan karena dananya sudah ditarik." }`

---

## 7. Pengujian Endpoint

| Cara | Perintah / File | Hasil terakhir |
|---|---|---|
| Postman / Newman | `npx newman run docs/postman/Tabungan_Wishlist.postman_collection.json` | 24 request, 48 asersi, 0 gagal |
| Skrip uji otomatis | `bash backend/tests/api_smoke_test.sh` | 39 skenario lulus (MySQL/MariaDB & SQLite) |

Skenario yang diuji: login benar/salah, akses tanpa token / token palsu, isolasi data antar-user, validasi input, JSON rusak, CRUD lengkap, input `ml_scan`, setoran hingga status otomatis *tercapai*, penarikan melebihi saldo, setoran melebihi sisa target / ke wishlist tercapai, tanggal setoran di masa depan, penolakan `foto` lewat JSON, pembatalan transaksi, hapus berantai (riwayat ikut terhapus), unggah foto valid/tidak valid, dan preflight CORS.
