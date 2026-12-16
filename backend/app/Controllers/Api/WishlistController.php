<?php

namespace App\Controllers\Api;

use App\Models\SavingsModel;
use App\Models\WishlistModel;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Endpoint CRUD Wishlist.
 *
 *  GET    /api/wishlists              daftar (filter ?status=berjalan|tercapai & ?q=kata)
 *  GET    /api/wishlists/{id}         detail + riwayat setoran
 *  POST   /api/wishlists              tambah (manual atau hasil scan ML Kit)
 *  PUT    /api/wishlists/{id}         ubah
 *  DELETE /api/wishlists/{id}         hapus beserta riwayat setoran
 *  POST   /api/wishlists/{id}/foto    unggah foto barang (multipart)
 */
class WishlistController extends BaseApiController
{
    protected $modelName = WishlistModel::class;

    /**
     * Field yang boleh diisi lewat JSON. `foto` sengaja tidak termasuk: path foto hanya
     * diisi server lewat POST /wishlists/{id}/foto, agar klien tidak bisa menunjuk file
     * milik pengguna lain (yang kemudian ikut terhapus saat wishlist dihapus).
     */
    private const FIELDS = ['nama_barang', 'kategori', 'harga_target', 'tanggal_target', 'catatan', 'sumber_input'];

    private const MAX_HARGA = 999999999999;

    public function index(): ResponseInterface
    {
        $status = $this->request->getGet('status');
        $q      = $this->request->getGet('q');

        // Parameter berupa array (mis. ?status[]=x) ditolak, bukan memicu error 500.
        if (($status !== null && ! is_string($status)) || ($q !== null && ! is_string($q))) {
            return $this->validationError(['q' => 'Parameter pencarian tidak valid.']);
        }

        $status = (string) $status;
        $q      = mb_substr(trim((string) $q), 0, 100);

        $builder = $this->model->where('user_id', $this->userId());

        if (in_array($status, [WishlistModel::STATUS_BERJALAN, WishlistModel::STATUS_TERCAPAI], true)) {
            $builder->where('status', $status);
        } elseif ($status !== '' && $status !== 'semua') {
            return $this->validationError(['status' => 'Status harus salah satu dari: semua, berjalan, tercapai.']);
        }

        if ($q !== '') {
            $builder->like('nama_barang', $q);
        }

        $rows = $builder->orderBy('status', 'ASC')
            ->orderBy('tanggal_target', 'ASC')
            ->orderBy('id', 'DESC')
            ->findAll();

        return $this->success(array_map([WishlistModel::class, 'format'], $rows), 'Data wishlist berhasil diambil');
    }

    public function show($id = null): ResponseInterface
    {
        $wishlist = $this->model->findForUser((int) $id, $this->userId());

        if ($wishlist === null) {
            return $this->error('Wishlist tidak ditemukan.', 404);
        }

        $data             = WishlistModel::format($wishlist);
        $data['riwayat']  = array_map([SavingsModel::class, 'format'], model(SavingsModel::class)->forWishlist((int) $id));

        return $this->success($data, 'Detail wishlist berhasil diambil');
    }

    public function create(): ResponseInterface
    {
        $input = $this->input();
        if ($input === null) {
            return $this->invalidJson();
        }
        $data = $this->only($input, self::FIELDS);

        $rules = $this->rules(false);

        if (! $this->validateData($data, $rules)) {
            return $this->validationError($this->validator->getErrors());
        }

        $data['user_id']        = $this->userId();
        $data['harga_target']   = (int) $data['harga_target'];
        $data['dana_terkumpul'] = 0;
        $data['sumber_input']   = ($data['sumber_input'] ?? '') !== '' ? $data['sumber_input'] : 'manual';
        $data['kategori']       = ($data['kategori'] ?? '') !== '' ? $data['kategori'] : null;
        $data['catatan']        = ($data['catatan'] ?? '') !== '' ? $data['catatan'] : null;
        $data['foto']           = null;
        $data                   = WishlistModel::lengkapiFieldTurunan($data);

        $id = $this->model->insert($data);

        if ($id === false) {
            return $this->error('Gagal menambahkan wishlist.', 500, $this->model->errors());
        }

        return $this->success(WishlistModel::format($this->model->find($id)), 'Wishlist berhasil ditambahkan', 201);
    }

    public function update($id = null): ResponseInterface
    {
        $wishlist = $this->model->findForUser((int) $id, $this->userId());

        if ($wishlist === null) {
            return $this->error('Wishlist tidak ditemukan.', 404);
        }

        $input = $this->input();
        if ($input === null) {
            return $this->invalidJson();
        }
        $data = $this->only($input, self::FIELDS);

        // `foto` hanya boleh dikirim kosong (null / "") untuk menghapus foto barang.
        $hapusFoto = array_key_exists('foto', $input);
        if ($hapusFoto && $input['foto'] !== null && $input['foto'] !== '') {
            return $this->validationError([
                'foto' => 'Foto hanya bisa diubah lewat POST /wishlists/{id}/foto. Kirim null untuk menghapus foto.',
            ]);
        }

        if ($data === [] && ! $hapusFoto) {
            return $this->error('Tidak ada data yang diubah. Kirim minimal satu field: ' . implode(', ', self::FIELDS) . ', atau foto: null.', 400);
        }

        // Tanggal target lama yang sudah lewat tetap boleh dikirim ulang tanpa perubahan.
        $tanggalBerubah = isset($data['tanggal_target'])
            && $data['tanggal_target'] !== substr((string) $wishlist['tanggal_target'], 0, 10);

        if (! $this->validateData($data, $this->rules(true, $tanggalBerubah))) {
            return $this->validationError($this->validator->getErrors());
        }

        // Harga target tidak boleh lebih kecil dari dana yang sudah terkumpul.
        if (isset($data['harga_target']) && (int) $data['harga_target'] < (int) $wishlist['dana_terkumpul']) {
            return $this->validationError([
                'harga_target' => 'Harga target tidak boleh lebih kecil dari dana terkumpul ('
                    . self::rupiah((int) $wishlist['dana_terkumpul']) . ').',
            ]);
        }

        foreach (['kategori', 'catatan'] as $nullable) {
            if (array_key_exists($nullable, $data) && $data[$nullable] === '') {
                $data[$nullable] = null;
            }
        }

        $merged = array_merge($wishlist, $data);
        $merged = WishlistModel::lengkapiFieldTurunan($merged);
        $update = array_intersect_key($merged, array_flip(array_merge(
            self::FIELDS,
            ['status', 'rekomendasi_harian', 'rekomendasi_bulanan'],
        )));
        if ($hapusFoto) {
            $update['foto'] = null;
        }

        if (! $this->model->update((int) $id, $update)) {
            return $this->error('Gagal mengubah wishlist.', 500, $this->model->errors());
        }

        if ($hapusFoto) {
            $this->hapusFileFoto($wishlist['foto']);
        }

        return $this->success(WishlistModel::format($this->model->find($id)), 'Wishlist berhasil diubah');
    }

    public function delete($id = null): ResponseInterface
    {
        $wishlist = $this->model->findForUser((int) $id, $this->userId());

        if ($wishlist === null) {
            return $this->error('Wishlist tidak ditemukan.', 404);
        }

        $db = db_connect();
        $db->transStart();
        model(SavingsModel::class)->where('wishlist_id', (int) $id)->delete();
        $this->model->delete((int) $id);
        $db->transComplete();

        if ($db->transStatus() === false) {
            return $this->error('Gagal menghapus wishlist.', 500);
        }

        $this->hapusFileFoto($wishlist['foto']);

        return $this->success(WishlistModel::format($wishlist), 'Wishlist beserta riwayat setorannya berhasil dihapus');
    }

    /**
     * POST /api/wishlists/{id}/foto  (multipart/form-data, field: foto)
     */
    public function uploadFoto($id = null): ResponseInterface
    {
        $wishlist = $this->model->findForUser((int) $id, $this->userId());

        if ($wishlist === null) {
            return $this->error('Wishlist tidak ditemukan.', 404);
        }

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
        $dir  = FCPATH . 'uploads/wishlists';

        if (! is_dir($dir)) {
            mkdir($dir, 0755, true);
        }

        $name = $file->getRandomName();
        $file->move($dir, $name);

        // Database diperbarui dulu, baru foto lama dihapus.
        if (! $this->model->update((int) $id, ['foto' => 'uploads/wishlists/' . $name])) {
            @unlink($dir . '/' . $name);

            return $this->error('Gagal menyimpan foto barang.', 500);
        }
        $this->hapusFileFoto($wishlist['foto']);

        return $this->success(WishlistModel::format($this->model->find($id)), 'Foto berhasil diunggah');
    }

    private function rules(bool $isUpdate, bool $cekTanggal = true): array
    {
        $req = $isUpdate ? 'if_exist|required' : 'required';

        $tanggal = $req . '|string|valid_date[Y-m-d]';
        if (! $isUpdate || $cekTanggal) {
            $tanggal .= '|tanggal_tidak_lampau';
        }

        return [
            'nama_barang' => [
                'label' => 'Nama barang',
                'rules' => $req . '|string|min_length[3]|max_length[150]',
            ],
            'kategori' => [
                'label' => 'Kategori',
                'rules' => 'permit_empty|string|max_length[50]',
            ],
            'harga_target' => [
                'label'  => 'Harga target',
                'rules'  => $req . '|is_natural_no_zero|less_than_equal_to[' . self::MAX_HARGA . ']',
                'errors' => ['is_natural_no_zero' => 'Harga target harus berupa angka bulat lebih dari 0.'],
            ],
            'tanggal_target' => [
                'label'  => 'Tanggal target',
                'rules'  => $tanggal,
                'errors' => ['valid_date' => 'Tanggal target harus berformat YYYY-MM-DD.'],
            ],
            'catatan' => [
                'label' => 'Catatan',
                'rules' => 'permit_empty|string|max_length[1000]',
            ],
            'sumber_input' => [
                'label' => 'Sumber input',
                'rules' => 'permit_empty|string|in_list[' . implode(',', WishlistModel::SUMBER_INPUT) . ']',
            ],
        ];
    }

    private static function rupiah(int $nilai): string
    {
        return 'Rp ' . number_format($nilai, 0, ',', '.');
    }

    private function hapusFileFoto(?string $foto): void
    {
        if ($foto === null || ! preg_match('#^uploads/wishlists/[A-Za-z0-9_.-]+$#', $foto) || str_contains($foto, '..')) {
            return;
        }

        $path = FCPATH . $foto;

        if (is_file($path)) {
            @unlink($path);
        }
    }
}