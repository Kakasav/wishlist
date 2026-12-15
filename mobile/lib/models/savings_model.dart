import 'json_utils.dart';

/// Satu transaksi setoran / penarikan dana pada wishlist.
class SavingsModel {
  static const tipeSetor = 'setor';
  static const tipeTarik = 'tarik';

  final int id;
  final int wishlistId;
  final String tipe;
  final int nominal;
  final String? catatan;
  final String sumberInput;
  final DateTime tanggal;

  /// Hanya terisi pada data riwayat di dashboard.
  final String? namaBarang;

  const SavingsModel({
    required this.id,
    required this.wishlistId,
    required this.tipe,
    required this.nominal,
    required this.tanggal,
    this.catatan,
    this.sumberInput = 'manual',
    this.namaBarang,
  });

  bool get isSetor => tipe == tipeSetor;
  bool get isFromMlScan => sumberInput == 'ml_scan';

  factory SavingsModel.fromJson(Map<String, dynamic> json) {
    return SavingsModel(
      id: asInt(json['id']),
      wishlistId: asInt(json['wishlist_id']),
      tipe: json['tipe']?.toString() ?? tipeSetor,
      nominal: asInt(json['nominal']),
      catatan: asStringOrNull(json['catatan']),
      sumberInput: json['sumber_input']?.toString() ?? 'manual',
      tanggal: asDate(json['tanggal']) ?? DateTime.now(),
      namaBarang: asStringOrNull(json['nama_barang']),
    );
  }
}
