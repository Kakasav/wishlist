-- =====================================================================
-- Database  : tabungan_wishlist (MySQL / MariaDB)
-- Aplikasi  : Tabungan Wishlist (Flutter + Google ML Kit + REST API CI4)
-- Catatan   : Struktur ini identik dengan file migration di
--             app/Database/Migrations. Cara yang dianjurkan adalah
--             `php spark migrate` + `php spark db:seed DemoSeeder`;
--             file ini disediakan untuk impor manual lewat phpMyAdmin.
--             Setelah impor, tetap jalankan `php spark migrate` agar
--             migrasi tercatat (tabel yang sudah ada otomatis dilewati).
-- =====================================================================

CREATE DATABASE IF NOT EXISTS `tabungan_wishlist`
  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `tabungan_wishlist`;

-- ---------------------------------------------------------------------
-- Tabel users: akun pengguna
-- ---------------------------------------------------------------------
CREATE TABLE `users` (
  `id`         INT(11) UNSIGNED NOT NULL AUTO_INCREMENT,
  `name`       VARCHAR(100)     NOT NULL,
  `email`      VARCHAR(150)     NOT NULL,
  `password`   VARCHAR(255)     NOT NULL COMMENT 'password_hash() bcrypt',
  `foto`       VARCHAR(255)     NULL     COMMENT 'path relatif, mis. uploads/users/xxx.jpg',
  `api_token`  VARCHAR(64)      NULL     COMMENT 'SHA-256 dari token Bearer',
  `token_expires_at` DATETIME   NULL     COMMENT 'token login berlaku 30 hari',
  `created_at` DATETIME         NULL,
  `updated_at` DATETIME         NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_email` (`email`),
  UNIQUE KEY `users_api_token_unique` (`api_token`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- Tabel wishlists: barang incaran & progres tabungan
-- ---------------------------------------------------------------------
CREATE TABLE `wishlists` (
  `id`                  INT(11) UNSIGNED    NOT NULL AUTO_INCREMENT,
  `user_id`             INT(11) UNSIGNED    NOT NULL,
  `nama_barang`         VARCHAR(150)        NOT NULL,
  `kategori`            VARCHAR(50)         NULL,
  `harga_target`        BIGINT(20) UNSIGNED NOT NULL DEFAULT 0,
  `dana_terkumpul`      BIGINT(20) UNSIGNED NOT NULL DEFAULT 0,
  `tanggal_target`      DATE                NOT NULL,
  `foto`                VARCHAR(255)        NULL COMMENT 'path relatif, mis. uploads/wishlists/xxx.jpg',
  `catatan`             TEXT                NULL,
  `sumber_input`        VARCHAR(20)         NOT NULL DEFAULT 'manual' COMMENT 'manual | ml_scan',
  `status`              VARCHAR(20)         NOT NULL DEFAULT 'berjalan' COMMENT 'berjalan | tercapai',
  `rekomendasi_harian`  BIGINT(20) UNSIGNED NOT NULL DEFAULT 0,
  `rekomendasi_bulanan` BIGINT(20) UNSIGNED NOT NULL DEFAULT 0,
  `created_at`          DATETIME            NULL,
  `updated_at`          DATETIME            NULL,
  PRIMARY KEY (`id`),
  KEY `wishlists_user_id_status` (`user_id`, `status`),
  CONSTRAINT `wishlists_user_id_foreign` FOREIGN KEY (`user_id`)
    REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- Tabel savings_history: riwayat setoran / penarikan dana
-- ---------------------------------------------------------------------
CREATE TABLE `savings_history` (
  `id`           INT(11) UNSIGNED    NOT NULL AUTO_INCREMENT,
  `wishlist_id`  INT(11) UNSIGNED    NOT NULL,
  `tipe`         VARCHAR(10)         NOT NULL DEFAULT 'setor' COMMENT 'setor | tarik',
  `nominal`      BIGINT(20) UNSIGNED NOT NULL,
  `catatan`      VARCHAR(255)        NULL,
  `sumber_input` VARCHAR(20)         NOT NULL DEFAULT 'manual' COMMENT 'manual | ml_scan',
  `tanggal`      DATETIME            NOT NULL,
  `created_at`   DATETIME            NULL,
  `updated_at`   DATETIME            NULL,
  PRIMARY KEY (`id`),
  KEY `savings_history_wishlist_id` (`wishlist_id`),
  KEY `savings_wishlist_tanggal` (`wishlist_id`, `tanggal`),
  CONSTRAINT `savings_history_wishlist_id_foreign` FOREIGN KEY (`wishlist_id`)
    REFERENCES `wishlists` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- Data contoh (akun demo: demo@wishlist.test / password123)
-- ---------------------------------------------------------------------
INSERT INTO `users` (`id`, `name`, `email`, `password`, `created_at`, `updated_at`) VALUES
(1, 'Pengguna Demo', 'demo@wishlist.test',
 '$2y$10$1jZUH/UBpJE0Cqc4VSvr9enyP03N9QOBPPZ6CHKB9VBX59albx7EW', NOW(), NOW());

INSERT INTO `wishlists`
(`id`, `user_id`, `nama_barang`, `kategori`, `harga_target`, `dana_terkumpul`, `tanggal_target`,
 `catatan`, `sumber_input`, `status`, `rekomendasi_harian`, `rekomendasi_bulanan`, `created_at`, `updated_at`) VALUES
(1, 1, 'Laptop Kuliah', 'Elektronik', 8500000, 2000000, DATE_ADD(CURDATE(), INTERVAL 120 DAY),
 'Data contoh', 'manual', 'berjalan', 54167, 1625000, NOW(), NOW()),
(2, 1, 'Sepatu Lari', 'Fashion', 750000, 750000, DATE_ADD(CURDATE(), INTERVAL 30 DAY),
 'Data contoh', 'ml_scan', 'tercapai', 0, 0, NOW(), NOW()),
(3, 1, 'Headphone Bluetooth', 'Elektronik', 1200000, 300000, DATE_ADD(CURDATE(), INTERVAL 45 DAY),
 'Data contoh', 'manual', 'berjalan', 20000, 450000, NOW(), NOW());

INSERT INTO `savings_history` (`wishlist_id`, `tipe`, `nominal`, `catatan`, `sumber_input`, `tanggal`, `created_at`, `updated_at`) VALUES
(1, 'setor', 1500000, 'Setoran rutin', 'manual', DATE_SUB(NOW(), INTERVAL 10 DAY), NOW(), NOW()),
(1, 'setor',  500000, 'Setoran rutin', 'manual', DATE_SUB(NOW(), INTERVAL 9 DAY),  NOW(), NOW()),
(2, 'setor',  750000, 'Setoran rutin', 'manual', DATE_SUB(NOW(), INTERVAL 10 DAY), NOW(), NOW()),
(3, 'setor',  400000, 'Setoran rutin', 'manual', DATE_SUB(NOW(), INTERVAL 10 DAY), NOW(), NOW()),
(3, 'tarik',  100000, 'Penarikan darurat', 'manual', DATE_SUB(NOW(), INTERVAL 9 DAY), NOW(), NOW());
