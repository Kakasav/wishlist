<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

/**
 * Hasil audit keamanan:
 * - users.token_expires_at : token login punya masa berlaku.
 * - users.api_token        : index biasa diganti UNIQUE (token wajib unik).
 * - savings_history        : index gabungan (wishlist_id, tanggal) sesuai urutan query riwayat.
 */
class PerkuatTokenDanIndex extends Migration
{
    public function up()
    {
        // Aman dijalankan ulang bila migrasi sebelumnya sempat gagal di tengah jalan.
        if (! $this->db->fieldExists('token_expires_at', 'users')) {
            $this->forge->addColumn('users', [
                'token_expires_at' => ['type' => 'DATETIME', 'null' => true, 'after' => 'api_token'],
            ]);
        }

        // Nama index lama berbeda per driver (MySQL: "api_token", SQLite: "users_api_token").
        $this->hapusIndexKolom('users', 'api_token');
        if (! $this->punyaIndex('users', 'users_api_token_unique')) {
            $this->forge->addKey('api_token', false, true, 'users_api_token_unique');
            $this->forge->processIndexes('users');
        }

        if (! $this->punyaIndex('savings_history', 'savings_wishlist_tanggal')) {
            $this->forge->addKey(['wishlist_id', 'tanggal'], false, false, 'savings_wishlist_tanggal');
            $this->forge->processIndexes('savings_history');
        }
    }

    public function down()
    {
        $this->forge->dropKey('savings_history', 'savings_wishlist_tanggal', false);
        $this->forge->dropKey('users', 'users_api_token_unique', false);
        $this->forge->addKey('api_token', false, false, 'users_api_token');
        $this->forge->processIndexes('users');
        $this->forge->dropColumn('users', 'token_expires_at');
    }

    /**
     * Menghapus index biasa (bukan PRIMARY/UNIQUE) yang hanya berisi kolom $kolom.
     */
    private function hapusIndexKolom(string $tabel, string $kolom): void
    {
        foreach ($this->db->getIndexData($tabel) as $index) {
            if ($index->fields === [$kolom] && $index->type === 'INDEX') {
                $this->forge->dropKey($tabel, $index->name, false);
            }
        }
    }

    private function punyaIndex(string $tabel, string $nama): bool
    {
        return array_key_exists($nama, $this->db->getIndexData($tabel));
    }
}
