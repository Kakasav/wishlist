<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

/**
 * Menambah kolom foto profil pada tabel users.
 */
class AddFotoToUsers extends Migration
{
    public function up()
    {
        // Lewati bila kolom sudah ada (mis. database dibuat dari impor file SQL terbaru).
        if ($this->db->fieldExists('foto', 'users')) {
            return;
        }

        $this->forge->addColumn('users', [
            'foto' => ['type' => 'VARCHAR', 'constraint' => 255, 'null' => true, 'after' => 'password'],
        ]);
    }

    public function down()
    {
        $this->forge->dropColumn('users', 'foto');
    }
}
