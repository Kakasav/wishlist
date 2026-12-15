<?php

namespace App\Filters;

use CodeIgniter\Filters\FilterInterface;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Filter CORS (Modul 10.2) agar REST API juga bisa diakses dari Flutter Web / klien lain.
 */
class Cors implements FilterInterface
{
    private const HEADERS = [
        'Access-Control-Allow-Origin'  => '*',
        'Access-Control-Allow-Methods' => 'GET, POST, OPTIONS, PUT, PATCH, DELETE',
        'Access-Control-Allow-Headers' => 'Origin, X-Requested-With, Content-Type, Accept, Authorization',
        'Access-Control-Max-Age'       => '86400',
    ];

    public function before(RequestInterface $request, $arguments = null)
    {
        // Preflight OPTIONS langsung dijawab 200 tanpa masuk controller.
        if (strtoupper($request->getMethod()) === 'OPTIONS') {
            $response = service('response')->setStatusCode(200);

            foreach (self::HEADERS as $name => $value) {
                $response->setHeader($name, $value);
            }

            return $response;
        }

        return null;
    }

    public function after(RequestInterface $request, ResponseInterface $response, $arguments = null)
    {
        foreach (self::HEADERS as $name => $value) {
            $response->setHeader($name, $value);
        }

        return $response;
    }
}
