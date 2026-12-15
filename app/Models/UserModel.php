<?php

namespace App\Models;

use CodeIgniter\Model;

class UserModel extends Model
{
    protected $table            = 'users';
    protected $primaryKey       = 'id';
    protected $useAutoIncrement = true;
    protected $returnType       = 'array';
    protected $allowedFields    = ['name', 'email', 'password', 'api_token'];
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
            'created_at' => $user['created_at'] ?? null,
        ];
    }

    public function findByToken(string $plainToken): ?array
    {
        if ($plainToken === '') {
            return null;
        }

        return $this->where('api_token', hash('sha256', $plainToken))->first();
    }
}
