<?php

namespace App\Models;

use CodeIgniter\Model;

class WishlistModel extends Model
{
    public const STATUS_BERJALAN = 'berjalan';
    public const STATUS_TERCAPAI = 'tercapai';
    public const SUMBER_INPUT    = ['manual', 'ml_scan'];

    protected $table            = 'wishlists';
    protected $primaryKey       = 'id';
    protected $useAutoIncrement = true;
    protected $returnType       = 'array';
    protected $useTimestamps    = true;
    protected $allowedFields    = [
        'user_id',
        'nama_barang',
        'kategori',
        'harga_target',
        'dana_terkumpul',
        'tanggal_target',
        'foto',
        'catatan',
        'sumber_input',
        'status',
        'rekomendasi_harian',
        'rekomendasi_bulanan',
    ];

    /**
     * Wishlist milik user tertentu (mencegah user membaca data user lain).
     */
    public function findForUser(int $id, int $userId): ?array
    {
        return $this->where('id', $id)->where('user_id', $userId)->first();
    }

    /**
     * Menghitung rekomendasi setoran harian & bulanan agar target tercapai tepat waktu.
     *
     * @return array{rekomendasi_harian:int, rekomendasi_bulanan:int, sisa_hari:int}
     */
    public static function hitungRekomendasi(int $hargaTarget, int $terkumpul, string $tanggalTarget, ?string $hariIni = null): array
    {
        $sisaDana = max(0, $hargaTarget - $terkumpul);
        $today    = new \DateTimeImmutable($hariIni ?? 'today');
        $target   = \DateTimeImmutable::createFromFormat('!Y-m-d', substr($tanggalTarget, 0, 10)) ?: $today;

        $selisih  = (int) $today->diff($target)->format('%r%a');
        $sisaHari = max(0, $selisih);

        if ($sisaDana === 0) {
            return ['rekomendasi_harian' => 0, 'rekomendasi_bulanan' => 0, 'sisa_hari' => $sisaHari];
        }

        // Jika tanggal target sudah lewat / hari ini, sisa dana harus dipenuhi sekaligus.
        $hari  = max(1, $sisaHari);
        $bulan = max(1, (int) ceil($hari / 30));

        return [
            'rekomendasi_harian'  => (int) ceil($sisaDana / $hari),
            'rekomendasi_bulanan' => (int) ceil($sisaDana / $bulan),
            'sisa_hari'           => $sisaHari,
        ];
    }

    /**
     * Menentukan status otomatis: "tercapai" jika dana terkumpul >= harga target.
     */
    public static function tentukanStatus(int $hargaTarget, int $terkumpul): string
    {
        return ($hargaTarget > 0 && $terkumpul >= $hargaTarget) ? self::STATUS_TERCAPAI : self::STATUS_BERJALAN;
    }

    /**
     * Melengkapi field turunan (status, rekomendasi) sebelum disimpan.
     */
    public static function lengkapiFieldTurunan(array $data): array
    {
        $harga     = (int) $data['harga_target'];
        $terkumpul = (int) ($data['dana_terkumpul'] ?? 0);
        $rek       = self::hitungRekomendasi($harga, $terkumpul, (string) $data['tanggal_target']);

        $data['status']              = self::tentukanStatus($harga, $terkumpul);
        $data['rekomendasi_harian']  = $rek['rekomendasi_harian'];
        $data['rekomendasi_bulanan'] = $rek['rekomendasi_bulanan'];

        return $data;
    }

    /**
     * Mengubah baris database menjadi format JSON standar untuk klien,
     * termasuk progres, sisa dana, dan rekomendasi terbaru (dihitung ulang berdasarkan hari ini).
     */
    public static function format(array $row): array
    {
        $harga     = (int) $row['harga_target'];
        $terkumpul = (int) $row['dana_terkumpul'];
        $rek       = self::hitungRekomendasi($harga, $terkumpul, (string) $row['tanggal_target']);
        $progress  = $harga > 0 ? min(100, round($terkumpul / $harga * 100, 2)) : 0;

        return [
            'id'                  => (int) $row['id'],
            'user_id'             => (int) $row['user_id'],
            'nama_barang'         => $row['nama_barang'],
            'kategori'            => $row['kategori'],
            'harga_target'        => $harga,
            'dana_terkumpul'      => $terkumpul,
            'sisa_dana'           => max(0, $harga - $terkumpul),
            'progress_persen'     => $progress,
            'tanggal_target'      => substr((string) $row['tanggal_target'], 0, 10),
            'sisa_hari'           => $rek['sisa_hari'],
            'rekomendasi_harian'  => $rek['rekomendasi_harian'],
            'rekomendasi_bulanan' => $rek['rekomendasi_bulanan'],
            'foto'                => $row['foto'],
            'catatan'             => $row['catatan'],
            'sumber_input'        => $row['sumber_input'],
            'status'              => $row['status'],
            'created_at'          => $row['created_at'],
            'updated_at'          => $row['updated_at'],
        ];
    }
}
