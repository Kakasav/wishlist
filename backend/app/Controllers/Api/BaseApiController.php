<?php

namespace App\Controllers\Api;

use App\Libraries\AuthContext;
use CodeIgniter\HTTP\ResponseInterface;
use CodeIgniter\RESTful\ResourceController;

/**
 * Kontrak respons JSON standar yang disepakati dengan tim Android:
 *   sukses : { "success": true,  "message": "...", "data": ... }
 *   gagal  : { "success": false, "message": "...", "errors": { "field": "pesan" } }
 */
abstract class BaseApiController extends ResourceController
{
    protected $format = 'json';

    protected function success($data = null, string $message = 'Berhasil', int $status = 200): ResponseInterface
    {
        return $this->respond([
            'success' => true,
            'message' => $message,
            'data'    => $data,
        ], $status);
    }

    protected function error(string $message, int $status = 400, ?array $errors = null): ResponseInterface
    {
        $body = ['success' => false, 'message' => $message];

        if ($errors !== null) {
            $body['errors'] = $errors;
        }

        return $this->respond($body, $status);
    }

    protected function validationError(array $errors): ResponseInterface
    {
        return $this->error('Data yang Anda masukkan belum sesuai.', 400, $errors);
    }

    /**
     * Membaca body request. Mendukung JSON (dipakai aplikasi Flutter/dio),
     * form-data / x-www-form-urlencoded (Postman, seperti contoh modul), dan PUT raw input.
     *
     * @return array|null null jika body JSON tidak valid
     */
    protected function input(): ?array
    {
        $contentType = strtolower($this->request->getHeaderLine('Content-Type'));

        if (str_contains($contentType, 'application/json')) {
            $raw = trim((string) $this->request->getBody());

            if ($raw === '') {
                return [];
            }

            $json = json_decode($raw, true);

            return is_array($json) ? $json : null;
        }

        if (strtoupper($this->request->getMethod()) === 'POST') {
            return $this->request->getPost() ?? [];
        }

        return $this->request->getRawInput() ?? [];
    }

    protected function invalidJson(): ResponseInterface
    {
        return $this->error('Data yang dikirim tidak lengkap atau rusak. Silakan coba lagi.', 400);
    }

    protected function userId(): int
    {
        return AuthContext::id();
    }

    /**
     * Menyaring hanya field yang diizinkan & membersihkan spasi pada string.
     */
    protected function only(array $data, array $fields): array
    {
        $result = [];

        foreach ($fields as $field) {
            if (array_key_exists($field, $data)) {
                $value          = $data[$field];
                $result[$field] = is_string($value) ? trim($value) : $value;
            }
        }

        return $result;
    }
}
