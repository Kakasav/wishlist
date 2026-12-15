<?php

namespace App\Models;

use CodeIgniter\Model;

/**
 * Model riwayat setoran / penarikan dana (tabel savings_history).
 */
class SavingsModel extends Model
{
    public const TIPE_SETOR = 'setor';
    public const TIPE_TARIK = 'tarik';

    protected $table            = 'savings_history';
    protected $primaryKey       = 'id';
    protected $useAutoIncrement = true;
    protected $returnType       = 'array';
    protected $useTimestamps    = true;
    protected $allowedFields    = ['wishlist_id', 'tipe', 'nominal', 'catatan', 'sumber_input', 'tanggal'];

    public function forWishlist(int $wishlistId): array
    {
        return $this->where('wishlist_id', $wishlistId)
            ->orderBy('tanggal', 'DESC')
            ->orderBy('id', 'DESC')
            ->findAll();
    }

    public static function format(array $row): array
    {
        return [
            'id'           => (int) $row['id'],
            'wishlist_id'  => (int) $row['wishlist_id'],
            'tipe'         => $row['tipe'],
            'nominal'      => (int) $row['nominal'],
            'catatan'      => $row['catatan'],
            'sumber_input' => $row['sumber_input'],
            'tanggal'      => $row['tanggal'],
            'created_at'   => $row['created_at'],
        ];
    }
}
