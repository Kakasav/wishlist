<?php

use CodeIgniter\Router\RouteCollection;

/** @var RouteCollection $routes */
$routes->get('/', 'Home::index');

/*
 * REST API Tabungan Wishlist
 * Semua respons berformat: { "success": bool, "message": string, "data": ... }
 */
$routes->group('api', ['namespace' => 'App\Controllers\Api'], static function (RouteCollection $routes): void {
    // Preflight CORS untuk semua endpoint API (dijawab oleh filter cors).
    $routes->options('(:any)', static fn () => service('response')->setStatusCode(200));

    // Cek server: buka http://IP-LAPTOP:8080/api/ di browser HP untuk memastikan tersambung.
    $routes->get('/', static fn () => service('response')->setJSON([
        'success' => true,
        'message' => 'Server Tabungan Wishlist aktif. Masukkan alamat ini di aplikasi.',
        'data'    => null,
    ]));

    // Autentikasi (tanpa token)
    $routes->post('auth/register', 'AuthController::register', ['filter' => 'throttle']);
    $routes->post('auth/login', 'AuthController::login', ['filter' => 'throttle']);

    // Endpoint yang wajib membawa header "Authorization: Bearer <token>"
    $routes->group('', ['filter' => 'apiauth'], static function (RouteCollection $routes): void {
        $routes->get('auth/me', 'AuthController::me');
        $routes->post('auth/logout', 'AuthController::logout');
        $routes->post('auth/foto', 'AuthController::uploadFoto');
        $routes->put('auth/password', 'AuthController::gantiPassword');

        $routes->get('dashboard', 'DashboardController::index');

        // CRUD Wishlist
        $routes->get('wishlists', 'WishlistController::index');
        $routes->post('wishlists', 'WishlistController::create');
        $routes->get('wishlists/(:num)', 'WishlistController::show/$1');
        $routes->put('wishlists/(:num)', 'WishlistController::update/$1');
        $routes->patch('wishlists/(:num)', 'WishlistController::update/$1');
        $routes->delete('wishlists/(:num)', 'WishlistController::delete/$1');
        $routes->post('wishlists/(:num)/foto', 'WishlistController::uploadFoto/$1');

        // Setoran & Penarikan Dana
        $routes->get('wishlists/(:num)/savings', 'SavingsController::index/$1');
        $routes->post('wishlists/(:num)/savings', 'SavingsController::create/$1');
        $routes->delete('wishlists/(:num)/savings/(:num)', 'SavingsController::delete/$1/$2');
    });
});
