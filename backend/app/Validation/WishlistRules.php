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
     * Tanggal transaksi tidak boleh melewati hari ini (setoran tidak bisa dicatat
     * untuk tanggal besok atau seterusnya).
     */
    public function tanggal_tidak_akan_datang($value, ?string &$error = null): bool
    {
        $waktu = strtotime((string) $value);

        if ($waktu === false) {
            $error = 'Format tanggal tidak dikenali.';

            return false;
        }

        // Paling lambat akhir hari ini (23.59.59 waktu server).
        if ($waktu > strtotime('tomorrow') - 1) {
            $error = 'Tanggal transaksi tidak boleh melebihi hari ini.';

            return false;
        }

        return true;
    }
}
