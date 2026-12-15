<?php

namespace App\Validation;

/**
 * Aturan validasi khusus aplikasi Tabungan Wishlist.
 */
class WishlistRules
{
    /**
     * Tanggal (format Y-m-d) tidak boleh sebelum hari ini.
     */
    public function tanggal_tidak_lampau($value, ?string &$error = null): bool
    {
        $date = \DateTimeImmutable::createFromFormat('!Y-m-d', (string) $value);

        if ($date === false) {
            $error = 'Format tanggal harus YYYY-MM-DD.';

            return false;
        }

        if ($date < new \DateTimeImmutable('today')) {
            $error = 'Tanggal target tidak boleh sebelum hari ini.';

            return false;
        }

        return true;
    }

    /**
     * Tanggal transaksi tidak boleh berada di masa depan.
     * Diberi toleransi 1 hari agar perbedaan zona waktu (WIB/WITA/WIT) atau jam
     * ponsel yang sedikit maju tidak membuat setoran hari ini ditolak.
     */
    public function tanggal_tidak_akan_datang($value, ?string &$error = null): bool
    {
        $waktu = strtotime((string) $value);

        if ($waktu === false) {
            $error = 'Format tanggal tidak dikenali.';

            return false;
        }

        if ($waktu > strtotime('+1 day')) {
            $error = 'Tanggal transaksi tidak boleh di masa depan.';

            return false;
        }

        return true;
    }
}
