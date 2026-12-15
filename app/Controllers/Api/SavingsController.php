<?php

namespace App\Controllers\Api;

use App\Models\SavingsModel;
use App\Models\WishlistModel;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Endpoint Setoran / Penarikan Dana per wishlist.
 *
 *  GET    /api/wishlists/{id}/savings             riwayat setoran
 *  POST   /api/wishlists/{id}/savings             catat setoran / tarik dana
 *  DELETE /api/wishlists/{id}/savings/{savingId}  batalkan (hapus) satu transaksi
 */
class SavingsController extends BaseApiController
{
    protected $modelName = SavingsModel::class;

    public function index($wishlistId = null): ResponseInterface
    {
        $wishlist = model(WishlistModel::class)->findForUser((int) $wishlistId, $this->userId());

        if ($wishlist === null) {
            return $this->error('Wishlist tidak ditemukan.', 404);
        }

        $rows = $this->model->forWishlist((int) $wishlistId);

        return $this->success(array_map([SavingsModel::class, 'format'], $rows), 'Riwayat setoran berhasil diambil');
    }

    public function create($wishlistId = null): ResponseInterface
    {
        $wishlistModel = model(WishlistModel::class);
        $wishlist      = $wishlistModel->findForUser((int) $wishlistId, $this->userId());

        if ($wishlist === null) {
            return $this->error('Wishlist tidak ditemukan.', 404);
        }

        $input = $this->input();
        if ($input === null) {
            return $this->invalidJson();
        }
        $data = $this->only($input, ['tipe', 'nominal', 'catatan', 'sumber_input', 'tanggal']);

        $rules = [
            'tipe' => [
                'label'  => 'Tipe transaksi',
                'rules'  => 'permit_empty|in_list[setor,tarik]',
                'errors' => ['in_list' => 'Tipe transaksi harus "setor" atau "tarik".'],
            ],
            'nominal' => [
                'label'  => 'Nominal',
                'rules'  => 'required|is_natural_no_zero|less_than_equal_to[999999999999]',
                'errors' => ['is_natural_no_zero' => 'Nominal harus berupa angka bulat lebih dari 0.'],
            ],
            'catatan' => [
                'label' => 'Catatan',
                'rules' => 'permit_empty|string|max_length[255]',
            ],
            'sumber_input' => [
                'label' => 'Sumber input',
                'rules' => 'permit_empty|in_list[manual,ml_scan]',
            ],
            'tanggal' => [
                'label'  => 'Tanggal',
                'rules'  => 'permit_empty|valid_date',
                'errors' => ['valid_date' => 'Tanggal harus berformat YYYY-MM-DD atau YYYY-MM-DD HH:MM:SS.'],
            ],
        ];

        if (! $this->validateData($data, $rules)) {
            return $this->validationError($this->validator->getErrors());
        }

        $tipe      = ($data['tipe'] ?? '') !== '' ? $data['tipe'] : SavingsModel::TIPE_SETOR;
        $nominal   = (int) $data['nominal'];
        $terkumpul = (int) $wishlist['dana_terkumpul'];

        if ($tipe === SavingsModel::TIPE_TARIK && $nominal > $terkumpul) {
            return $this->error('Saldo tidak mencukupi.', 422, [
                'nominal' => 'Nominal penarikan melebihi dana terkumpul (Rp ' . number_format($terkumpul, 0, ',', '.') . ').',
            ]);
        }

        $danaBaru = $tipe === SavingsModel::TIPE_SETOR ? $terkumpul + $nominal : $terkumpul - $nominal;
        $tanggal  = ($data['tanggal'] ?? '') !== ''
            ? date('Y-m-d H:i:s', strtotime((string) $data['tanggal']))
            : date('Y-m-d H:i:s');

        $db = db_connect();
        $db->transStart();

        $savingId = $this->model->insert([
            'wishlist_id'  => (int) $wishlistId,
            'tipe'         => $tipe,
            'nominal'      => $nominal,
            'catatan'      => ($data['catatan'] ?? '') !== '' ? $data['catatan'] : null,
            'sumber_input' => ($data['sumber_input'] ?? '') !== '' ? $data['sumber_input'] : 'manual',
            'tanggal'      => $tanggal,
        ]);
        $this->simpanSaldo($wishlistModel, $wishlist, $danaBaru);

        $db->transComplete();

        if ($savingId === false || $db->transStatus() === false) {
            return $this->error('Gagal mencatat transaksi.', 500);
        }

        $updated      = WishlistModel::format($wishlistModel->find((int) $wishlistId));
        $baruTercapai = $wishlist['status'] !== WishlistModel::STATUS_TERCAPAI
            && $updated['status'] === WishlistModel::STATUS_TERCAPAI;

        $message = $tipe === SavingsModel::TIPE_SETOR ? 'Setoran berhasil dicatat' : 'Penarikan dana berhasil dicatat';
        if ($baruTercapai) {
            $message .= '. Selamat, target wishlist tercapai!';
        }

        return $this->success([
            'saving'   => SavingsModel::format($this->model->find($savingId)),
            'wishlist' => $updated,
        ], $message, 201);
    }

    public function delete($wishlistId = null, $savingId = null): ResponseInterface
    {
        $wishlistModel = model(WishlistModel::class);
        $wishlist      = $wishlistModel->findForUser((int) $wishlistId, $this->userId());

        if ($wishlist === null) {
            return $this->error('Wishlist tidak ditemukan.', 404);
        }

        $saving = $this->model->where('wishlist_id', (int) $wishlistId)->find((int) $savingId);

        if ($saving === null) {
            return $this->error('Transaksi tidak ditemukan.', 404);
        }

        $terkumpul = (int) $wishlist['dana_terkumpul'];
        $danaBaru  = $saving['tipe'] === SavingsModel::TIPE_SETOR
            ? $terkumpul - (int) $saving['nominal']
            : $terkumpul + (int) $saving['nominal'];

        if ($danaBaru < 0) {
            return $this->error('Setoran ini tidak bisa dibatalkan karena dananya sudah ditarik.', 422);
        }

        $db = db_connect();
        $db->transStart();
        $this->model->delete((int) $savingId);
        $this->simpanSaldo($wishlistModel, $wishlist, $danaBaru);
        $db->transComplete();

        if ($db->transStatus() === false) {
            return $this->error('Gagal membatalkan transaksi.', 500);
        }

        return $this->success([
            'saving'   => SavingsModel::format($saving),
            'wishlist' => WishlistModel::format($wishlistModel->find((int) $wishlistId)),
        ], 'Transaksi berhasil dibatalkan');
    }

    /**
     * Memperbarui dana terkumpul, status (otomatis "tercapai" saat 100%) dan rekomendasi setoran.
     */
    private function simpanSaldo(WishlistModel $wishlistModel, array $wishlist, int $danaBaru): void
    {
        $data = WishlistModel::lengkapiFieldTurunan([
            'harga_target'   => $wishlist['harga_target'],
            'dana_terkumpul' => $danaBaru,
            'tanggal_target' => $wishlist['tanggal_target'],
        ]);

        $wishlistModel->update((int) $wishlist['id'], [
            'dana_terkumpul'      => $danaBaru,
            'status'              => $data['status'],
            'rekomendasi_harian'  => $data['rekomendasi_harian'],
            'rekomendasi_bulanan' => $data['rekomendasi_bulanan'],
        ]);
    }
}
