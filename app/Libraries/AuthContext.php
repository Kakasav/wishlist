<?php

namespace App\Libraries;

/**
 * Menyimpan user yang sedang login selama satu request.
 * Diisi oleh filter ApiAuth, dibaca oleh controller API.
 */
final class AuthContext
{
    private static ?array $user = null;

    public static function setUser(?array $user): void
    {
        self::$user = $user;
    }

    public static function user(): ?array
    {
        return self::$user;
    }

    public static function id(): int
    {
        return (int) (self::$user['id'] ?? 0);
    }
}
