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
}
