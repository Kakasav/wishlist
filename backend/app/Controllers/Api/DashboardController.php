<?php

namespace App\Controllers\Api;

use App\Models\SavingsModel;
use App\Models\WishlistModel;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * GET /api/dashboard — ringkasan KPI tabungan milik user yang login.
 */
class DashboardController extends BaseApiController
{
    public function index(): ResponseInterface
    {
        $userId = $this->userId();
        $rows   = model(WishlistModel::class)->where('user_id', $userId)->findAll();
        $items  = array_map([WishlistModel::class, 'format'], $rows);

        $totalTarget    = 0;
        $totalTerkumpul = 0;
        $totalTercapai  = 0; // dana yang dihitung untuk progres (dibatasi maksimal harga target)
        $sisaDana       = 0;
        $jumlahTercapai = 0;

        foreach ($items as $item) {
            $totalTarget += $item['harga_target'];
            $totalTerkumpul += $item['dana_terkumpul'];
            $totalTercapai += min($item['dana_terkumpul'], $item['harga_target']);
            $sisaDana += $item['sisa_dana'];

            if ($item['status'] === WishlistModel::STATUS_TERCAPAI) {
                $jumlahTercapai++;
            }
        }

        // Prioritas: wishlist berjalan yang paling dekat tanggal targetnya.
        $berjalan = array_values(array_filter(
            $items,
            static fn (array $i): bool => $i['status'] === WishlistModel::STATUS_BERJALAN,
        ));
        usort($berjalan, static fn (array $a, array $b): int => [$a['tanggal_target'], $a['id']] <=> [$b['tanggal_target'], $b['id']]);

        $riwayat = model(SavingsModel::class)
            ->select('savings_history.*, wishlists.nama_barang')
            ->join('wishlists', 'wishlists.id = savings_history.wishlist_id')
            ->where('wishlists.user_id', $userId)
            ->orderBy('savings_history.tanggal', 'DESC')
            ->orderBy('savings_history.id', 'DESC')
            ->findAll(5);

        return $this->success([
            'ringkasan' => [
                'total_terkumpul'       => $totalTerkumpul,
                'total_target'          => $totalTarget,
                'sisa_dana'             => $sisaDana,
                'progress_global'       => $totalTarget > 0 ? round($totalTercapai / $totalTarget * 100, 2) : 0,
                'jumlah_wishlist'       => count($items),
                'jumlah_berjalan'       => count($items) - $jumlahTercapai,
                'jumlah_tercapai'       => $jumlahTercapai,
            ],
            'prioritas'        => array_slice($berjalan, 0, 5),
            'riwayat_terbaru'  => array_map(static function (array $row): array {
                $formatted                = SavingsModel::format($row);
                $formatted['nama_barang'] = $row['nama_barang'];

                return $formatted;
            }, $riwayat),
        ], 'Ringkasan dashboard berhasil diambil');
    }
}
