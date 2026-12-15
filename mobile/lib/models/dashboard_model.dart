import 'json_utils.dart';
import 'savings_model.dart';
import 'wishlist_model.dart';

/// Ringkasan KPI tabungan dari endpoint GET /api/dashboard.
class DashboardModel {
  final int totalTerkumpul;
  final int totalTarget;
  final int sisaDana;
  final double progressGlobal;
  final int jumlahWishlist;
  final int jumlahBerjalan;
  final int jumlahTercapai;
  final List<WishlistModel> prioritas;
  final List<SavingsModel> riwayatTerbaru;

  const DashboardModel({
    this.totalTerkumpul = 0,
    this.totalTarget = 0,
    this.sisaDana = 0,
    this.progressGlobal = 0,
    this.jumlahWishlist = 0,
    this.jumlahBerjalan = 0,
    this.jumlahTercapai = 0,
    this.prioritas = const [],
    this.riwayatTerbaru = const [],
  });

  double get progress => (progressGlobal / 100).clamp(0.0, 1.0);

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    final ringkasan = (json['ringkasan'] as Map<String, dynamic>?) ?? const {};
    final prioritas = json['prioritas'] as List<dynamic>? ?? const [];
    final riwayat = json['riwayat_terbaru'] as List<dynamic>? ?? const [];

    return DashboardModel(
      totalTerkumpul: asInt(ringkasan['total_terkumpul']),
      totalTarget: asInt(ringkasan['total_target']),
      sisaDana: asInt(ringkasan['sisa_dana']),
      progressGlobal: asDouble(ringkasan['progress_global']),
      jumlahWishlist: asInt(ringkasan['jumlah_wishlist']),
      jumlahBerjalan: asInt(ringkasan['jumlah_berjalan']),
      jumlahTercapai: asInt(ringkasan['jumlah_tercapai']),
      prioritas: prioritas.map((e) => WishlistModel.fromJson(e as Map<String, dynamic>)).toList(),
      riwayatTerbaru: riwayat.map((e) => SavingsModel.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
