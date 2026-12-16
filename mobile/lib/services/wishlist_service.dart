import 'package:dio/dio.dart';
import 'package:get/get.dart' show Get, Inst;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:intl/intl.dart';

import '../models/dashboard_model.dart';
import '../models/savings_model.dart';
import '../models/wishlist_model.dart';
import 'api_client.dart';

/// Hasil transaksi setoran: data transaksi + wishlist yang sudah diperbarui.
class SavingsResult {
  final SavingsModel saving;
  final WishlistModel wishlist;

  const SavingsResult(this.saving, this.wishlist);
}

/// Seluruh endpoint Wishlist, Setoran & Dashboard pada REST API CI4.
class WishlistService {
  WishlistService({ApiClient? client}) : _client = client ?? Get.find<ApiClient>();

  final ApiClient _client;

  static WishlistModel _wishlist(dynamic data) =>
      WishlistModel.fromJson(data as Map<String, dynamic>);

  static SavingsResult _savings(dynamic data) {
    final map = data as Map<String, dynamic>;
    return SavingsResult(
      SavingsModel.fromJson(map['saving'] as Map<String, dynamic>),
      WishlistModel.fromJson(map['wishlist'] as Map<String, dynamic>),
    );
  }

  // GET /api/dashboard
  Future<ApiResult<DashboardModel>> getDashboard() {
    return _client.request(
      (dio) => dio.get('/dashboard'),
      (data) => DashboardModel.fromJson(data as Map<String, dynamic>),
    );
  }

  // GET /api/wishlists?status=...&q=...
  Future<ApiResult<List<WishlistModel>>> getWishlists({String status = 'semua', String? q}) {
    return _client.request(
      (dio) => dio.get('/wishlists', queryParameters: {
        if (status != 'semua') 'status': status,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      }),
      (data) => (data as List<dynamic>).map(_wishlist).toList(),
    );
  }

  // GET /api/wishlists/{id}
  Future<ApiResult<WishlistModel>> getWishlist(int id) {
    return _client.request((dio) => dio.get('/wishlists/$id'), _wishlist);
  }

  // POST /api/wishlists
  Future<ApiResult<WishlistModel>> createWishlist(WishlistInput input) {
    return _client.request((dio) => dio.post('/wishlists', data: input.toJson()), _wishlist);
  }

  // PUT /api/wishlists/{id}
  Future<ApiResult<WishlistModel>> updateWishlist(int id, WishlistInput input) {
    return _client.request((dio) => dio.put('/wishlists/$id', data: input.toJson()), _wishlist);
  }

  // DELETE /api/wishlists/{id}
  Future<ApiResult<void>> deleteWishlist(int id) {
    return _client.request((dio) => dio.delete('/wishlists/$id'), (_) {});
  }

  // POST /api/wishlists/{id}/foto (multipart)
  Future<ApiResult<WishlistModel>> uploadFoto(int id, String filePath) async {
    // XFile membaca file di Android/iOS maupun blob URL di Chrome (web),
    // sedangkan MultipartFile.fromFile hanya bisa di Android/iOS/desktop.
    final file = XFile(filePath);
    final nama = file.name.isNotEmpty ? file.name : filePath.split(RegExp(r'[/\\]')).last;
    final fileName = nama.contains('.') ? nama : '$nama.jpg';
    final form = FormData.fromMap({
      'foto': MultipartFile.fromBytes(await file.readAsBytes(), filename: fileName),
    });
    return _client.request((dio) => dio.post('/wishlists/$id/foto', data: form), _wishlist);
  }

  // GET /api/wishlists/{id}/savings
  Future<ApiResult<List<SavingsModel>>> getSavings(int wishlistId) {
    return _client.request(
      (dio) => dio.get('/wishlists/$wishlistId/savings'),
      (data) => (data as List<dynamic>)
          .map((e) => SavingsModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  // POST /api/wishlists/{id}/savings
  Future<ApiResult<SavingsResult>> addSaving(
    int wishlistId, {
    required String tipe,
    required int nominal,
    String? catatan,
    String sumberInput = 'manual',
    DateTime? tanggal,
  }) {
    return _client.request(
      (dio) => dio.post('/wishlists/$wishlistId/savings', data: {
        'tipe': tipe,
        'nominal': nominal,
        'catatan': catatan?.trim() ?? '',
        'sumber_input': sumberInput,
        // Tanggal transaksi (mis. hasil scan struk); kosong = waktu server saat ini.
        if (tanggal != null) 'tanggal': DateFormat('yyyy-MM-dd HH:mm:ss').format(tanggal),
      }),
      _savings,
    );
  }

  // DELETE /api/wishlists/{id}/savings/{savingId}
  Future<ApiResult<SavingsResult>> deleteSaving(int wishlistId, int savingId) {
    return _client.request(
      (dio) => dio.delete('/wishlists/$wishlistId/savings/$savingId'),
      _savings,
    );
  }
}
