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
            // Format array dipakai agar pola regex tidak terpotong pemisah "|".
            // Aturan "string" menolak kiriman berupa array/objek (mencegah error 500).
            'name'     => ['label' => 'Nama', 'rules' => ['required', 'string', 'min_length[3]', 'max_length[100]', "regex_match[/^[\\p{L} .'-]+$/u]"]],
            'email'    => ['label' => 'Email', 'rules' => 'required|string|valid_email|max_length[150]|is_unique[users.email]'],
            'password' => ['label' => 'Password', 'rules' => 'required|string|min_length[6]|max_length[72]'],
        ];
        $messages = [
            'name'  => ['regex_match' => 'Nama hanya boleh berisi huruf.'],
            'email' => ['is_unique' => 'Email sudah terdaftar.'],
        ];

        if (! $this->validateData($data, $rules, $messages)) {
            return $this->validationError($this->validator->getErrors());
        }

        [$token, $kolomToken] = UserModel::buatToken();
        $id = $this->model->insert([
            'name'     => $data['name'],
            'email'    => strtolower($data['email']),
            'password' => password_hash($data['password'], PASSWORD_DEFAULT),
        ] + $kolomToken);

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
            'email'    => ['label' => 'Email', 'rules' => 'required|string|valid_email'],
            'password' => ['label' => 'Password', 'rules' => 'required|string'],
        ];

        if (! $this->validateData($data, $rules)) {
            return $this->validationError($this->validator->getErrors());
        }

        $user = $this->model->where('email', strtolower($data['email']))->first();

        if ($user === null || ! password_verify($data['password'], $user['password'])) {
            return $this->error('Email atau password salah.', 401);
        }

        [$token, $kolomToken] = UserModel::buatToken();
        $this->model->update($user['id'], $kolomToken);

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
        $this->model->update($this->userId(), ['api_token' => null, 'token_expires_at' => null]);

        return $this->success(null, 'Logout berhasil');
    }

    /**
     * POST /api/auth/foto — unggah/ganti foto profil (multipart, field "foto", maks. 3 MB).
     */
    public function uploadFoto(): ResponseInterface
    {
        // File yang melewati batas upload_max_filesize di php.ini ditolak PHP sebelum validasi.
        $kiriman = $this->request->getFile('foto');
        if ($kiriman !== null && in_array($kiriman->getError(), [UPLOAD_ERR_INI_SIZE, UPLOAD_ERR_FORM_SIZE], true)) {
            return $this->validationError(['foto' => 'Ukuran foto maksimal 3 MB.']);
        }

        $rules = [
            'foto' => [
                'label'  => 'Foto',
                'rules'  => 'uploaded[foto]|is_image[foto]|mime_in[foto,image/jpg,image/jpeg,image/png,image/webp]|max_size[foto,3072]',
                'errors' => [
                    'uploaded' => 'Pilih foto terlebih dahulu.',
                    'is_image' => 'File harus berupa gambar.',
                    'mime_in'  => 'Format foto harus JPG, PNG, atau WEBP.',
                    'max_size' => 'Ukuran foto maksimal 3 MB.',
                ],
            ],
        ];

        if (! $this->validate($rules)) {
            return $this->validationError($this->validator->getErrors());
        }

        $file = $this->request->getFile('foto');
        $dir  = FCPATH . 'uploads/users';

        if (! is_dir($dir)) {
            mkdir($dir, 0755, true);
        }

        $name = $file->getRandomName();
        $file->move($dir, $name);

        $lama = $this->model->find($this->userId())['foto'] ?? null;

        // Database diperbarui dulu; foto lama baru dihapus setelah berhasil,
        // supaya user tidak kehilangan foto bila penyimpanan gagal.
        if (! $this->model->update($this->userId(), ['foto' => 'uploads/users/' . $name])) {
            @unlink($dir . '/' . $name);

            return $this->error('Gagal menyimpan foto profil.', 500);
        }

        $this->hapusFileFoto($lama);

        return $this->success(UserModel::toPublic($this->model->find($this->userId())), 'Foto profil berhasil diperbarui');
    }

    /**
     * PUT /api/auth/password — ganti password (wajib password lama).
     * Token diganti baru sehingga sesi di perangkat lain otomatis berakhir;
     * token baru dikirim di data.token untuk disimpan aplikasi.
     */
    public function gantiPassword(): ResponseInterface
    {
        $data = $this->input();
        if ($data === null) {
            return $this->invalidJson();
        }
        $data = $this->only($data, ['password_lama', 'password_baru', 'konfirmasi_password']);

        $rules = [
            'password_lama'       => ['label' => 'Password lama', 'rules' => 'required|string'],
            'password_baru'       => ['label' => 'Password baru', 'rules' => 'required|string|min_length[6]|max_length[72]|differs[password_lama]'],
            'konfirmasi_password' => ['label' => 'Konfirmasi password', 'rules' => 'required|string|matches[password_baru]'],
        ];
        $messages = [
            'password_baru'       => ['differs' => 'Password baru harus berbeda dari password lama.'],
            'konfirmasi_password' => ['matches' => 'Konfirmasi password tidak sama.'],
        ];

        if (! $this->validateData($data, $rules, $messages)) {
            return $this->validationError($this->validator->getErrors());
        }

        $user = $this->model->find($this->userId());
        if (! password_verify($data['password_lama'], $user['password'])) {
            return $this->validationError(['password_lama' => 'Password lama salah.']);
        }

        [$token, $kolomToken] = UserModel::buatToken();
        $this->model->update($this->userId(), [
            'password' => password_hash($data['password_baru'], PASSWORD_DEFAULT),
        ] + $kolomToken);

        return $this->success(['token' => $token], 'Password berhasil diganti');
    }

    /**
     * Menghapus file foto profil lama (hanya path di dalam uploads/users).
     */
    private function hapusFileFoto(?string $foto): void
    {
        if ($foto === null || preg_match('#^uploads/users/[A-Za-z0-9_.-]+$#', $foto) !== 1) {
            return;
        }

        if (is_file(FCPATH . $foto)) {
            @unlink(FCPATH . $foto);
        }
    }
}