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

    // Autentikasi (tanpa token)
    $routes->post('auth/register', 'AuthController::register');
    $routes->post('auth/login', 'AuthController::login');

    // Endpoint yang wajib membawa header "Authorization: Bearer <token>"
    $routes->group('', ['filter' => 'apiauth'], static function (RouteCollection $routes): void {
        $routes->get('auth/me', 'AuthController::me');
        $routes->post('auth/logout', 'AuthController::logout');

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
