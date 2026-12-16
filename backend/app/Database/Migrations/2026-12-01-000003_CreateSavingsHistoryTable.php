<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

/**
 * Tabel savings_history: riwayat setoran dan penarikan dana per wishlist.
 */
class CreateSavingsHistoryTable extends Migration
{
    public function up()
    {
        $this->forge->addField([
            'id'           => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true, 'auto_increment' => true],
            'wishlist_id'  => ['type' => 'INT', 'constraint' => 11, 'unsigned' => true],
            // setor | tarik
            'tipe'         => ['type' => 'VARCHAR', 'constraint' => 10, 'default' => 'setor'],
            'nominal'      => ['type' => 'BIGINT', 'constraint' => 20, 'unsigned' => true],
            'catatan'      => ['type' => 'VARCHAR', 'constraint' => 255, 'null' => true],
            // manual | ml_scan (mis. hasil scan struk transfer)
            'sumber_input' => ['type' => 'VARCHAR', 'constraint' => 20, 'default' => 'manual'],
            'tanggal'      => ['type' => 'DATETIME'],
            'created_at'   => ['type' => 'DATETIME', 'null' => true],
            'updated_at'   => ['type' => 'DATETIME', 'null' => true],
        ]);

        $this->forge->addKey('id', true);
        $this->forge->addKey('wishlist_id');
        $this->forge->addForeignKey('wishlist_id', 'wishlists', 'id', 'CASCADE', 'CASCADE');
        // true = IF NOT EXISTS: aman bila tabel sudah dibuat lewat impor database/tabungan_wishlist.sql.
        $this->forge->createTable('savings_history', true);
    }

    public function down()
    {
        $this->forge->dropTable('savings_history');
    }
}
