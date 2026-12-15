import 'package:intl/intl.dart';

import 'json_utils.dart';
import 'savings_model.dart';

/// Barang incaran beserta progres tabungannya (sesuai respons REST API CI4).
class WishlistModel {
  static const statusBerjalan = 'berjalan';
  static const statusTercapai = 'tercapai';
  static const sumberManual = 'manual';
  static const sumberMlScan = 'ml_scan';

  final int id;
  final String namaBarang;
  final String? kategori;
  final int hargaTarget;
  final int danaTerkumpul;
  final int sisaDana;
  final double progressPersen;
  final DateTime tanggalTarget;
  final int sisaHari;
  final int rekomendasiHarian;
  final int rekomendasiBulanan;
  final String? foto;
  final String? catatan;
  final String sumberInput;
  final String status;
  final DateTime? createdAt;
  final List<SavingsModel> riwayat;

  const WishlistModel({
    required this.id,
    required this.namaBarang,
    required this.hargaTarget,
    required this.danaTerkumpul,
    required this.tanggalTarget,
    this.kategori,
    this.sisaDana = 0,
    this.progressPersen = 0,
    this.sisaHari = 0,
    this.rekomendasiHarian = 0,
    this.rekomendasiBulanan = 0,
    this.foto,
    this.catatan,
    this.sumberInput = sumberManual,
    this.status = statusBerjalan,
    this.createdAt,
    this.riwayat = const [],
  });

  bool get isTercapai => status == statusTercapai;
  bool get isFromMlScan => sumberInput == sumberMlScan;

  /// Progres 0.0 – 1.0 untuk LinearProgressIndicator.
  double get progress => (progressPersen / 100).clamp(0.0, 1.0);

  factory WishlistModel.fromJson(Map<String, dynamic> json) {
    final riwayat = json['riwayat'];
    return WishlistModel(
      id: asInt(json['id']),
      namaBarang: json['nama_barang']?.toString() ?? 'Tanpa Nama',
      kategori: asStringOrNull(json['kategori']),
      hargaTarget: asInt(json['harga_target']),
      danaTerkumpul: asInt(json['dana_terkumpul']),
      sisaDana: asInt(json['sisa_dana']),
      progressPersen: asDouble(json['progress_persen']),
      tanggalTarget: asDate(json['tanggal_target']) ?? DateTime.now(),
      sisaHari: asInt(json['sisa_hari']),
      rekomendasiHarian: asInt(json['rekomendasi_harian']),
      rekomendasiBulanan: asInt(json['rekomendasi_bulanan']),
      foto: asStringOrNull(json['foto']),
      catatan: asStringOrNull(json['catatan']),
      sumberInput: json['sumber_input']?.toString() ?? sumberManual,
      status: json['status']?.toString() ?? statusBerjalan,
      createdAt: asDate(json['created_at']),
      riwayat: riwayat is List
          ? riwayat.map((e) => SavingsModel.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
    );
  }
}

/// Data yang dikirim ke server saat membuat / mengubah wishlist.
/// Dipakai oleh form manual maupun halaman konfirmasi hasil scan ML Kit.
class WishlistInput {
  final String namaBarang;
  final String? kategori;
  final int hargaTarget;
  final DateTime tanggalTarget;
  final String? catatan;
  final String sumberInput;

  const WishlistInput({
    required this.namaBarang,
    required this.hargaTarget,
    required this.tanggalTarget,
    this.kategori,
    this.catatan,
    this.sumberInput = WishlistModel.sumberManual,
  });

  Map<String, dynamic> toJson() => {
        'nama_barang': namaBarang.trim(),
        'kategori': kategori?.trim() ?? '',
        'harga_target': hargaTarget,
        'tanggal_target': DateFormat('yyyy-MM-dd').format(tanggalTarget),
        'catatan': catatan?.trim() ?? '',
        'sumber_input': sumberInput,
      };
}
