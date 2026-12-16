<?php

namespace App\Controllers\Api;

use App\Models\SavingsModel;
use App\Models\WishlistModel;
use CodeIgniter\HTTP\ResponseInterface;

/**
 * Endpoint Setoran / Penarikan Dana per wishlist.
 *
 * GET    /api/wishlists/{id}/savings             riwayat setoran
 * POST   /api/wishlists/{id}/savings             catat setoran / tarik dana
 * DELETE /api/wishlists/{id}/savings/{savingId}  batalkan (hapus) satu transaksi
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
                'rules'  => 'permit_empty|string|in_list[setor,tarik]',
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
                'rules' => 'permit_empty|string|in_list[manual,ml_scan]',
            ],
            'tanggal' => [
                'label'  => 'Tanggal',
                'rules'  => 'permit_empty|string|valid_date|tanggal_tidak_akan_datang',
                'errors' => ['valid_date' => 'Tanggal harus berformat YYYY-MM-DD atau YYYY-MM-DD HH:MM:SS.'],
            ],
        ];

        if (! $this->validateData($data, $rules)) {
            return $this->validationError($this->validator->getErrors());
        }

        $tipe      = ($data['tipe'] ?? '') !== '' ? $data['tipe'] : SavingsModel::TIPE_SETOR;
        $nominal   = (int) $data['nominal'];
        $terkumpul = (int) $wishlist['dana_terkumpul'];
        $sisa      = max(0, (int) $wishlist['harga_target'] - $terkumpul);

        if ($tipe === SavingsModel::TIPE_TARIK && $nominal > $terkumpul) {
            return $this->saldoTidakCukup($terkumpul);
        }

        if ($tipe === SavingsModel::TIPE_SETOR && $wishlist['status'] === WishlistModel::STATUS_TERCAPAI) {
            return $this->error('Target wishlist sudah tercapai.', 422, [
                'nominal' => 'Wishlist ini sudah tercapai, tidak perlu setoran lagi.',
            ]);
        }

        if ($tipe === SavingsModel::TIPE_SETOR && $nominal > $sisa) {
            return $this->melebihiSisa($sisa);
        }

        $tanggal = ($data['tanggal'] ?? '') !== ''
            ? date('Y-m-d H:i:s', strtotime((string) $data['tanggal']))
            : date('Y-m-d H:i:s');

        $db = db_connect();
        $db->transBegin();

        // Saldo diubah dengan satu UPDATE atomik bersyarat, sehingga dua transaksi
        // yang masuk bersamaan tidak saling menimpa dan batas saldo/sisa tetap terjaga.
        $delta = $tipe === SavingsModel::TIPE_SETOR ? $nominal : -$nominal;
        if (! $this->ubahSaldo($wishlistModel, (int) $wishlistId, $delta, $tipe === SavingsModel::TIPE_SETOR)) {
            $db->transRollback();
            $terbaru = $wishlistModel->find((int) $wishlistId);

            return $tipe === SavingsModel::TIPE_SETOR
                ? $this->melebihiSisa(max(0, (int) $terbaru['harga_target'] - (int) $terbaru['dana_terkumpul']))
                : $this->saldoTidakCukup((int) $terbaru['dana_terkumpul']);
        }

        $savingId = $this->model->insert([
            'wishlist_id'  => (int) $wishlistId,
            'tipe'         => $tipe,
            'nominal'      => $nominal,
            'catatan'      => ($data['catatan'] ?? '') !== '' ? $data['catatan'] : null,
            'sumber_input' => ($data['sumber_input'] ?? '') !== '' ? $data['sumber_input'] : 'manual',
            'tanggal'      => $tanggal,
        ]);
        $this->perbaruiTurunan($wishlistModel, (int) $wishlistId);

        if ($savingId === false || $db->transStatus() === false) {
            $db->transRollback();

            return $this->error('Gagal mencatat transaksi.', 500);
        }
        $db->transCommit();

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

        // Membatalkan setoran = mengurangi saldo; membatalkan penarikan = menambah saldo.
        $delta = $saving['tipe'] === SavingsModel::TIPE_SETOR ? -(int) $saving['nominal'] : (int) $saving['nominal'];

        $db = db_connect();
        $db->transBegin();

        if (! $this->ubahSaldo($wishlistModel, (int) $wishlistId, $delta, false)) {
            $db->transRollback();

            return $this->error('Setoran ini tidak bisa dibatalkan karena dananya sudah ditarik.', 422);
        }

        $this->model->delete((int) $savingId);
        $this->perbaruiTurunan($wishlistModel, (int) $wishlistId);

        if ($db->transStatus() === false) {
            $db->transRollback();

            return $this->error('Gagal membatalkan transaksi.', 500);
        }
        $db->transCommit();

        return $this->success([
            'saving'   => SavingsModel::format($saving),
            'wishlist' => WishlistModel::format($wishlistModel->find((int) $wishlistId)),
        ], 'Transaksi berhasil dibatalkan');
    }

    /**
     * Mengubah dana terkumpul sebesar $delta dalam satu UPDATE atomik.
     * Gagal (mengembalikan false) bila saldo akan negatif, atau bila $batasiTarget
     * aktif dan saldo akan melebihi harga target.
     */
    private function ubahSaldo(WishlistModel $wishlistModel, int $id, int $delta, bool $batasiTarget): bool
    {
        // Kolom saldo bertipe BIGINT UNSIGNED di MySQL: ekspresi tidak boleh menghasilkan
        // nilai negatif sementara, jadi pengurangan dijaga dengan `dana_terkumpul >= n`.
        $n       = abs($delta);
        $builder = $wishlistModel->builder()->where('id', $id);

        if ($delta < 0) {
            $builder->set('dana_terkumpul', 'dana_terkumpul - ' . $n, false)
                ->where('dana_terkumpul >=', $n);
        } else {
            $builder->set('dana_terkumpul', 'dana_terkumpul + ' . $n, false);

            if ($batasiTarget) {
                $builder->where('dana_terkumpul + ' . $n . ' <= harga_target', null, false);
            }
        }

        $builder->update();

        return $builder->db()->affectedRows() > 0;
    }

    /**
     * Menghitung ulang status (otomatis "tercapai" saat 100%) dan rekomendasi setoran
     * dari saldo terbaru di database.
     */
    private function perbaruiTurunan(WishlistModel $wishlistModel, int $id): void
    {
        $wishlist = $wishlistModel->find($id);
        $data     = WishlistModel::lengkapiFieldTurunan([
            'harga_target'   => $wishlist['harga_target'],
            'dana_terkumpul' => $wishlist['dana_terkumpul'],
            'tanggal_target' => $wishlist['tanggal_target'],
        ]);

        $wishlistModel->update($id, [
            'status'              => $data['status'],
            'rekomendasi_harian'  => $data['rekomendasi_harian'],
            'rekomendasi_bulanan' => $data['rekomendasi_bulanan'],
        ]);
    }

    private function saldoTidakCukup(int $terkumpul): ResponseInterface
    {
        return $this->error('Saldo tidak mencukupi.', 422, [
            'nominal' => 'Nominal penarikan melebihi dana terkumpul (' . self::rupiah($terkumpul) . ').',
        ]);
    }

    private function melebihiSisa(int $sisa): ResponseInterface
    {
        return $this->error('Setoran melebihi sisa target.', 422, [
            'nominal' => 'Nominal setoran melebihi sisa target (' . self::rupiah($sisa) . ').',
        ]);
    }

    private static function rupiah(int $nilai): string
    {
        return 'Rp ' . number_format($nilai, 0, ',', '.');
    }
}