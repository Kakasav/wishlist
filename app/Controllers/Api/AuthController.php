<?php

namespace App\Controllers\Api;

use App\Libraries\AuthContext;
use App\Models\UserModel;
use CodeIgniter\HTTP\ResponseInterface;

class AuthController extends BaseApiController
{
    protected $modelName = UserModel::class;

    /**
     * POST /api/auth/register
     */
    public function register(): ResponseInterface
    {
        $data = $this->input();
        if ($data === null) {
            return $this->invalidJson();
        }
        $data = $this->only($data, ['name', 'email', 'password']);

        $rules = [
            'name'     => ['label' => 'Nama', 'rules' => 'required|min_length[3]|max_length[100]'],
            'email'    => ['label' => 'Email', 'rules' => 'required|valid_email|max_length[150]|is_unique[users.email]'],
            'password' => ['label' => 'Password', 'rules' => 'required|min_length[6]|max_length[72]'],
        ];
        $messages = [
            'email' => ['is_unique' => 'Email sudah terdaftar.'],
        ];

        if (! $this->validateData($data, $rules, $messages)) {
            return $this->validationError($this->validator->getErrors());
        }

        $token = bin2hex(random_bytes(32));
        $id    = $this->model->insert([
            'name'      => $data['name'],
            'email'     => strtolower($data['email']),
            'password'  => password_hash($data['password'], PASSWORD_DEFAULT),
            'api_token' => hash('sha256', $token),
        ]);

        if ($id === false) {
            return $this->error('Gagal mendaftarkan akun.', 500, $this->model->errors());
        }

        return $this->success([
            'user'  => UserModel::toPublic($this->model->find($id)),
            'token' => $token,
        ], 'Registrasi berhasil', 201);
    }

    /**
     * POST /api/auth/login
     */
    public function login(): ResponseInterface
    {
        $data = $this->input();
        if ($data === null) {
            return $this->invalidJson();
        }
        $data = $this->only($data, ['email', 'password']);

        $rules = [
            'email'    => ['label' => 'Email', 'rules' => 'required|valid_email'],
            'password' => ['label' => 'Password', 'rules' => 'required'],
        ];

        if (! $this->validateData($data, $rules)) {
            return $this->validationError($this->validator->getErrors());
        }

        $user = $this->model->where('email', strtolower($data['email']))->first();

        if ($user === null || ! password_verify((string) $data['password'], $user['password'])) {
            return $this->error('Email atau password salah.', 401);
        }

        $token = bin2hex(random_bytes(32));
        $this->model->update($user['id'], ['api_token' => hash('sha256', $token)]);

        return $this->success([
            'user'  => UserModel::toPublic($user),
            'token' => $token,
        ], 'Login berhasil');
    }

    /**
     * GET /api/auth/me
     */
    public function me(): ResponseInterface
    {
        return $this->success(UserModel::toPublic(AuthContext::user()), 'Data pengguna');
    }

    /**
     * POST /api/auth/logout — mencabut token di server.
     */
    public function logout(): ResponseInterface
    {
        $this->model->update($this->userId(), ['api_token' => null]);

        return $this->success(null, 'Logout berhasil');
    }
}
