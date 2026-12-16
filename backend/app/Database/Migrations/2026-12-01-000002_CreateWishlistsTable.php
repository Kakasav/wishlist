<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

/**
 * Tabel wishlists: barang incaran beserta target dan dana yang sudah terkumpul.
 * Kolom sumber_input membedakan data hasil input manual dan hasil olahan Google ML Kit.
 */
class CreateWishlistsTable extends Migration
{
    public function up()
    {
        $this->forge->addField([
            'id'                  => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'auto_increment' => true],
            'user_id'             => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true],
            'nama_barang'         => ['type' => 'VARCHAR', 'constraint' => 150],
            'kategori'            => ['type' => 'VARCHAR', 'constraint' => 50, 'null' => true],
            'harga_target'        => ['type' => 'BIGINT', 'constraint' => 20, 'unsigned' => true, 'default' => 0],
            'dana_terkumpul'      => ['type' => 'BIGINT', 'constraint' => 20, 'unsigned' => true, 'default' => 0],
            'tanggal_target'      => ['type' => 'DATE'],
            'foto'                => ['type' => 'VARCHAR', 'constraint' => 255, 'null' => true],
            'catatan'             => ['type' => 'TEXT', 'null' => true],
            // manual | ml_scan
            'sumber_input'        => ['type' => 'VARCHAR', 'constraint' => 20, 'default' => 'manual'],
            // berjalan | tercapai
            'status'              => ['type' => 'VARCHAR', 'constraint' => 20, 'default' => 'berjalan'],
            'rekomendasi_harian'  => ['type' => 'BIGINT', 'constraint' => 20, 'unsigned' => true, 'default' => 0],
            'rekomendasi_bulanan' => ['type' => 'BIGINT', 'constraint' => 20, 'unsigned' => true, 'default' => 0],
            'created_at'          => ['type' => 'DATETIME', 'null' => true],
            'updated_at'          => ['type' => 'DATETIME', 'null' => true],
        ]);

        $this->forge->addKey('id', true);
        $this->forge->addKey(['user_id', 'status']);
        $this->forge->addForeignKey('user_id', 'users', 'id', 'CASCADE', 'CASCADE');
        // true = IF NOT EXISTS: aman bila tabel sudah dibuat lewat impor database/tabungan_wishlist.sql.
        $this->forge->createTable('wishlists', true);
    }

    public function down()
    {
        $this->forge->dropTable('wishlists');
    }
}
