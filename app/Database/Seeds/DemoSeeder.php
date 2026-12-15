<?php

namespace App\Database\Seeds;

use App\Models\WishlistModel;
use CodeIgniter\Database\Seeder;

/**
 * Data contoh untuk demo & pengujian.
 * Jalankan: php spark db:seed DemoSeeder
 * Akun demo: demo@wishlist.test / password123
 */
class DemoSeeder extends Seeder
{
    public function run()
    {
        $now = date('Y-m-d H:i:s');

        $this->db->table('users')->insert([
            'name'       => 'Pengguna Demo',
            'email'      => 'demo@wishlist.test',
            'password'   => password_hash('password123', PASSWORD_DEFAULT),
            'created_at' => $now,
            'updated_at' => $now,
        ]);
        $userId = (int) $this->db->insertID();

        $items = [
            ['Laptop Kuliah', 'Elektronik', 8500000, '+120 days', 'manual', [[1500000, 'setor'], [500000, 'setor']]],
            ['Sepatu Lari', 'Fashion', 750000, '+30 days', 'ml_scan', [[750000, 'setor']]],
            ['Headphone Bluetooth', 'Elektronik', 1200000, '+45 days', 'manual', [[400000, 'setor'], [100000, 'tarik']]],
        ];

        foreach ($items as [$nama, $kategori, $harga, $offset, $sumber, $transaksi]) {
            $terkumpul = 0;
            foreach ($transaksi as [$nominal, $tipe]) {
                $terkumpul += $tipe === 'setor' ? $nominal : -$nominal;
            }

            $data = WishlistModel::lengkapiFieldTurunan([
                'user_id'        => $userId,
                'nama_barang'    => $nama,
                'kategori'       => $kategori,
                'harga_target'   => $harga,
                'dana_terkumpul' => $terkumpul,
                'tanggal_target' => date('Y-m-d', strtotime($offset)),
                'sumber_input'   => $sumber,
                'catatan'        => 'Data contoh',
                'created_at'     => $now,
                'updated_at'     => $now,
            ]);
            $this->db->table('wishlists')->insert($data);
            $wishlistId = (int) $this->db->insertID();

            foreach ($transaksi as $i => [$nominal, $tipe]) {
                $this->db->table('savings_history')->insert([
                    'wishlist_id'  => $wishlistId,
                    'tipe'         => $tipe,
                    'nominal'      => $nominal,
                    'catatan'      => $tipe === 'setor' ? 'Setoran rutin' : 'Penarikan darurat',
                    'sumber_input' => 'manual',
                    'tanggal'      => date('Y-m-d H:i:s', strtotime('-' . (10 - $i) . ' days')),
                    'created_at'   => $now,
                    'updated_at'   => $now,
                ]);
            }
        }
    }
}
