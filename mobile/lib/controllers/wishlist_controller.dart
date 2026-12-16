import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/dashboard_model.dart';
import '../models/savings_model.dart';
import '../models/wishlist_model.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/notification_service.dart';
import '../services/wishlist_service.dart';

/// Filter status pada halaman Daftar Wishlist.
enum WishlistFilter {
  semua('semua', 'Semua'),
  berjalan('berjalan', 'Berjalan'),
  tercapai('tercapai', 'Tercapai');

  const WishlistFilter(this.value, this.label);

  final String value;
  final String label;
}

/// Penghubung aplikasi dengan REST API CI4 untuk Dashboard, Wishlist & Setoran.
///
/// Fungsi bagian "INTEGRASI ML KIT" di bawah disediakan untuk halaman
/// konfirmasi Google ML Kit (Orang 2) agar hasil scan langsung tersimpan ke database.
class WishlistController extends GetxController {
  WishlistController({WishlistService? service, ApiClient? client})
      : _service = service ?? WishlistService(),
        _client = client ?? Get.find<ApiClient>();

  final WishlistService _service;
  final ApiClient _client;

  // ----- State Daftar Wishlist -----
  final wishlists = <WishlistModel>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final filter = WishlistFilter.semua.obs;
  final searchQuery = ''.obs;

  // ----- State Dashboard -----
  final dashboard = Rxn<DashboardModel>();
  final isDashboardLoading = false.obs;
  final dashboardError = RxnString();

  // ----- State proses simpan (form / setoran) -----
  final isSubmitting = false.obs;

  /// Dinaikkan setiap ada perubahan data agar halaman detail ikut memuat ulang.
  final dataVersion = 0.obs;

  @override
  void onInit() {
    super.onInit();
    refreshAll();
    // Pencarian dikirim ke server setelah pengguna berhenti mengetik.
    debounce(searchQuery, (_) => fetchWishlists(), time: const Duration(milliseconds: 500));
  }

  String? fotoUrl(String? path) => _client.fileUrl(path);

  Future<void> refreshAll() => Future.wait([fetchWishlists(), fetchDashboard()]);

  // ===================== READ =====================
  Future<void> fetchWishlists() async {
    isLoading(true);
    errorMessage.value = null;
    try {
      final result = await _service.getWishlists(
        status: filter.value.value,
        q: searchQuery.value,
      );
      wishlists.assignAll(result.data);
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } finally {
      isLoading(false);
    }
  }

  Future<void> fetchDashboard() async {
    isDashboardLoading(true);
    dashboardError.value = null;
    try {
      final result = await _service.getDashboard();
      dashboard.value = result.data;
    } on ApiException catch (e) {
      dashboardError.value = e.message;
    } finally {
      isDashboardLoading(false);
    }
  }

  void changeFilter(WishlistFilter value) {
    if (filter.value == value) return;
    filter.value = value;
    fetchWishlists();
  }

  /// Dipakai FutureBuilder di halaman detail (error dilempar sebagai ApiException).
  Future<WishlistModel> getDetail(int id) async {
    final result = await _service.getWishlist(id);
    return result.data;
  }

  // ===================== CREATE / UPDATE =====================
  /// Membuat wishlist baru lalu (opsional) mengunggah fotonya.
  Future<WishlistModel?> createWishlist(WishlistInput input, {String? fotoPath}) async {
    return _submit(() async {
      final result = await _service.createWishlist(input);
      final wishlist = await _uploadFotoJikaAda(result.data, fotoPath);
      _sukses(result.message);
      return wishlist;
    });
  }

  Future<WishlistModel?> updateWishlist(int id, WishlistInput input, {String? fotoPath}) async {
    return _submit(() async {
      final result = await _service.updateWishlist(id, input);
      final wishlist = await _uploadFotoJikaAda(result.data, fotoPath);
      _sukses(result.message);
      return wishlist;
    });
  }

  Future<WishlistModel> _uploadFotoJikaAda(WishlistModel wishlist, String? fotoPath) async {
    if (fotoPath == null) return wishlist;
    try {
      return (await _service.uploadFoto(wishlist.id, fotoPath)).data;
    } on ApiException catch (e) {
      // Data utama sudah tersimpan; cukup beri tahu bahwa foto gagal diunggah.
      _gagal('Foto gagal diunggah: ${e.message}');
      return wishlist;
    } catch (e) {
      // Error lain (mis. file tidak bisa dibaca) juga tidak boleh menggagalkan simpan:
      // wishlist sudah dibuat, jadi tetap dikembalikan agar tidak tersimpan dobel.
      _gagal('Foto gagal diunggah.');
      return wishlist;
    }
  }

  // ===================== DELETE =====================
  Future<bool> deleteWishlist(int id) async {
    final result = await _submit(() async {
      final res = await _service.deleteWishlist(id);
      wishlists.removeWhere((w) => w.id == id);
      _sukses(res.message);
      return true;
    });
    return result ?? false;
  }

  // ===================== SETORAN / TARIK DANA =====================
  /// Mencatat setoran (tipe "setor") atau penarikan darurat (tipe "tarik").
  /// Status wishlist otomatis berubah menjadi "tercapai" oleh server saat 100%.
  Future<WishlistModel?> addSaving({
    required int wishlistId,
    required int nominal,
    String tipe = SavingsModel.tipeSetor,
    String? catatan,
    String sumberInput = WishlistModel.sumberManual,
    DateTime? tanggal,
  }) async {
    return _submit(() async {
      final statusLama = wishlists.firstWhereOrNull((w) => w.id == wishlistId)?.status;
      final result = await _service.addSaving(
        wishlistId,
        tipe: tipe,
        nominal: nominal,
        catatan: catatan,
        sumberInput: sumberInput,
        tanggal: tanggal,
      );
      final wishlist = result.data.wishlist;
      _gantiItem(wishlist);
      _sukses(result.message);
      if (tipe == SavingsModel.tipeSetor) {
        // Notifikasi lokal instan (Orang 2): setoran tercatat / target 100% tercapai.
        _notifikasiSetoran(
          wishlist,
          nominal,
          baruTercapai: wishlist.isTercapai &&
              (statusLama != null ? statusLama != WishlistModel.statusTercapai : result.message.contains('tercapai')),
        );
      }
      return wishlist;
    });
  }

  void _notifikasiSetoran(WishlistModel wishlist, int nominal, {required bool baruTercapai}) {
    if (!Get.isRegistered<NotificationService>()) return;
    Get.find<NotificationService>()
        .notifikasiSetoran(wishlist: wishlist, nominal: nominal, baruTercapai: baruTercapai)
        .catchError((Object _) {}); // notifikasi gagal tidak boleh membatalkan setoran
  }

  Future<WishlistModel?> cancelSaving(int wishlistId, int savingId) async {
    return _submit(() async {
      final result = await _service.deleteSaving(wishlistId, savingId);
      _gantiItem(result.data.wishlist);
      _sukses(result.message);
      return result.data.wishlist;
    });
  }

  // ===================== INTEGRASI ML KIT (dipanggil Orang 2) =====================
  /// Membuat wishlist dari hasil scan label harga (Text Recognition ML Kit).
  /// Data disimpan dengan sumber_input = "ml_scan".
  Future<WishlistModel?> createWishlistFromScan({
    required String namaBarang,
    required int hargaTarget,
    DateTime? tanggalTarget,
    String? kategori,
    String? catatan,
    String? fotoPath,
  }) {
    return createWishlist(
      WishlistInput(
        namaBarang: namaBarang,
        hargaTarget: hargaTarget,
        tanggalTarget: tanggalTarget ?? DateTime.now().add(const Duration(days: 30)),
        kategori: kategori,
        catatan: catatan ?? 'Dibuat dari scan label harga',
        sumberInput: WishlistModel.sumberMlScan,
      ),
      fotoPath: fotoPath,
    );
  }

  /// Menambah setoran dari hasil scan struk / bukti transfer.
  Future<WishlistModel?> addSavingFromScan({
    required int wishlistId,
    required int nominal,
    String? catatan,
    DateTime? tanggal,
  }) {
    return addSaving(
      wishlistId: wishlistId,
      nominal: nominal,
      tipe: SavingsModel.tipeSetor,
      catatan: catatan ?? 'Dari scan struk transfer',
      sumberInput: WishlistModel.sumberMlScan,
      tanggal: tanggal,
    );
  }

  /// Daftar wishlist berjalan untuk dipilih sebagai tujuan setoran hasil scan.
  Future<List<WishlistModel>> getActiveWishlists() async {
    final result = await _service.getWishlists(status: WishlistFilter.berjalan.value);
    return result.data;
  }

  // ===================== Helper =====================
  /// Menjalankan aksi simpan dengan indikator loading, pesan error, lalu memuat ulang data.
  Future<T?> _submit<T>(Future<T> Function() action) async {
    if (isSubmitting.value) return null;
    isSubmitting(true);
    try {
      final result = await action();
      dataVersion.value++;
      refreshAll();
      return result;
    } on ApiException catch (e) {
      _gagal(e.message);
      return null;
    } finally {
      isSubmitting(false);
    }
  }

  void _gantiItem(WishlistModel updated) {
    final index = wishlists.indexWhere((w) => w.id == updated.id);
    if (index != -1) wishlists[index] = updated;
  }

  void _sukses(String message) {
    Get.snackbar(
      'Berhasil',
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
      duration: const Duration(seconds: 2),
    );
  }

  void _gagal(String message) {
    Get.snackbar(
      'Gagal',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade600,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }
}
