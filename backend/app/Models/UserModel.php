<?php

namespace App\Models;

use CodeIgniter\Model;

class UserModel extends Model
{
    /** Masa berlaku token login. Setelah lewat, pengguna harus login ulang. */
    public const MASA_BERLAKU_TOKEN = '+30 days';

    protected $table            = 'users';
    protected $primaryKey       = 'id';
    protected $useAutoIncrement = true;
    protected $returnType       = 'array';
    protected $allowedFields    = ['name', 'email', 'password', 'foto', 'api_token', 'token_expires_at'];
    protected $useTimestamps    = true;

    /**
     * Data user yang aman dikirim ke klien (tanpa password & token).
     */
    public static function toPublic(array $user): array
    {
        return [
            'id'         => (int) $user['id'],
            'name'       => $user['name'],
            'email'      => $user['email'],
            'foto'       => $user['foto'] ?? null,
            'created_at' => $user['created_at'] ?? null,
        ];
    }

    /**
     * Membuat token baru.
     *
     * @return array{0: string, 1: array{api_token: string, token_expires_at: string}}
     *               [token asli untuk klien, kolom yang disimpan ke database (hash + kedaluwarsa)]
     */
    public static function buatToken(): array
    {
        $plain = bin2hex(random_bytes(32));

        return [$plain, [
            'api_token'        => hash('sha256', $plain),
            'token_expires_at' => date('Y-m-d H:i:s', strtotime(self::MASA_BERLAKU_TOKEN)),
        ]];
    }

    /**
     * Mencari user dari token yang masih berlaku.
     */
    public function findByToken(string $plainToken): ?array
    {
        if ($plainToken === '' || strlen($plainToken) > 128) {
            return null;
        }

        return $this->where('api_token', hash('sha256', $plainToken))
            ->where('token_expires_at >=', date('Y-m-d H:i:s'))
            ->first();
    }
}