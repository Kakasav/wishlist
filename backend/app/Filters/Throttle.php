<?php

namespace App\Filters;

use CodeIgniter\Filters\FilterInterface;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Membatasi percobaan login/register: maksimal 5 permintaan per menit per alamat IP
 * (mencegah tebak password / brute force). Kelebihan dibalas 429.
 */
class Throttle implements FilterInterface
{
    public const BATAS_PER_MENIT = 5;

    public function before(RequestInterface $request, $arguments = null)
    {
        $kunci = 'auth_' . md5($request->getIPAddress() . '|' . $request->getUri()->getPath());

        if (service('throttler')->check($kunci, self::BATAS_PER_MENIT, MINUTE) === false) {
            return service('response')
                ->setStatusCode(429)
                ->setHeader('Retry-After', '60')
                ->setJSON([
                    'success' => false,
                    'message' => 'Terlalu banyak percobaan. Silakan coba lagi dalam 1 menit.',
                ]);
        }

        return null;
    }

    public function after(RequestInterface $request, ResponseInterface $response, $arguments = null)
    {
        return $response;
    }
}