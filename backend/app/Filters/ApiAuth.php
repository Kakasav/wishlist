<?php

namespace App\Filters;

use App\Libraries\AuthContext;
use App\Models\UserModel;
use CodeIgniter\Filters\FilterInterface;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Memastikan request membawa header "Authorization: Bearer <token>" yang valid
 * dan belum kedaluwarsa (lihat UserModel::MASA_BERLAKU_TOKEN).
 */
class ApiAuth implements FilterInterface
{
    public function before(RequestInterface $request, $arguments = null)
    {
        AuthContext::setUser(null);

        $header = $request->getHeaderLine('Authorization');
        $token  = '';

        // Token dibuat server dengan bin2hex(random_bytes(32)): 64 karakter heksadesimal.
        if (preg_match('/^Bearer\s+([A-Fa-f0-9]{64})$/', trim($header), $m) === 1) {
            $token = $m[1];
        }

        $user = $token !== '' ? model(UserModel::class)->findByToken($token) : null;

        if ($user === null) {
            return service('response')
                ->setStatusCode(401)
                ->setJSON([
                    'success' => false,
                    'message' => 'Sesi tidak valid atau sudah berakhir. Silakan login kembali.',
                ]);
        }

        AuthContext::setUser($user);

        return null;
    }

    public function after(RequestInterface $request, ResponseInterface $response, $arguments = null)
    {
        return $response;
    }
}