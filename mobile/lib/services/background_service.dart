import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../config/env.dart';
import '../models/wishlist_model.dart';
import '../utils/formatters.dart';
import 'notification_service.dart';
import 'storage_service.dart';

// =====================================================================
// ISOLATE: Kalkulator Proyeksi Multi-Wishlist
// =====================================================================

/// Data satu wishlist untuk simulasi (objek sederhana agar aman dikirim ke isolate lain).
class ProyeksiInput {
  const ProyeksiInput({
    required this.id,
    required this.nama,
    required this.sisaDana,
    required this.sisaHari,
    this.tanggalTarget,
  });

  factory ProyeksiInput.dariWishlist(WishlistModel w) => ProyeksiInput(
        id: w.id,
        nama: w.namaBarang,
        sisaDana: w.sisaDana,
        sisaHari: w.sisaHari,
        tanggalTarget: w.tanggalTarget,
      );

  final int id;
  final String nama;
  final int sisaDana;
  final int sisaHari;

  /// Tanggal target asli (untuk ditampilkan).
  final DateTime? tanggalTarget;

  /// Batas bulan target (dibulatkan ke atas, minimal 1).
  int get bulanTarget => sisaHari <= 0 ? 1 : (sisaHari / 30).ceil();
}

class ProyeksiItem {
  const ProyeksiItem({
    required this.input,
    required this.alokasiBulanPertama,
    required this.bulanTercapai,
  });

  final ProyeksiInput input;
  final int alokasiBulanPertama;

  /// Bulan ke-n tercapai (1 = bulan ini), atau null jika tidak tercapai dalam batas simulasi.
  final int? bulanTercapai;

  bool get tepatWaktu =>
      bulanTercapai != null && bulanTercapai! <= input.bulanTarget;
}

class HasilProyeksi {
  const HasilProyeksi({
    required this.budgetBulanan,
    required this.items,
    required this.kebutuhanBulanan,
    required this.lamaHitung,
  });

  final int budgetBulanan;
  final List<ProyeksiItem> items;

  /// Total setoran per bulan yang dibutuhkan agar semua wishlist tepat waktu.
  final int kebutuhanBulanan;
  final Duration lamaHitung;

  int? get bulanSemuaTercapai {
    if (items.isEmpty) return 0;
    if (items.any((i) => i.bulanTercapai == null)) return null;
    return items.map((i) => i.bulanTercapai!).reduce((a, b) => a > b ? a : b);
  }

  int get jumlahTepatWaktu => items.where((i) => i.tepatWaktu).length;
}

/// Titik masuk top-level untuk `compute` (Isolate).
HasilProyeksi _jalankanSimulasi((List<ProyeksiInput>, int) pesan) =>
    IsolateService.simulasi(pesan.$1, pesan.$2);

/// Menjalankan simulasi di background thread (Isolate) agar UI tidak freeze.
class IsolateService {
  IsolateService._();

  /// Batas simulasi: 50 tahun.
  static const maksBulan = 600;

  /// `compute` menjalankan simulasi di Isolate terpisah pada Android. Di browser (web)
  /// Isolate tidak tersedia, sehingga `compute` otomatis menjalankannya langsung.
  static Future<HasilProyeksi> hitungProyeksi(
      List<ProyeksiInput> data, int budgetBulanan) {
    return compute(_jalankanSimulasi, (data, budgetBulanan));
  }

  /// Simulasi bulan demi bulan (fungsi murni, juga dipakai unit test):
  /// 1. Setiap wishlist mendapat jatah sesuai kebutuhan agar tepat waktu, mulai dari
  ///    tanggal target terdekat.
  /// 2. Sisa anggaran dipakai untuk mempercepat wishlist dengan target terdekat.
  static HasilProyeksi simulasi(List<ProyeksiInput> data, int budgetBulanan) {
    final sw = Stopwatch()..start();
    final urut = [...data]..sort((a, b) => a.sisaHari.compareTo(b.sisaHari));
    final sisa = {for (final w in urut) w.id: w.sisaDana};
    final tercapai = <int, int>{
      for (final w in urut)
        if (w.sisaDana <= 0) w.id: 0
    };
    final alokasiAwal = <int, int>{for (final w in urut) w.id: 0};

    final kebutuhan = urut.fold<int>(
        0,
        (t, w) =>
            t + (w.sisaDana <= 0 ? 0 : (w.sisaDana / w.bulanTarget).ceil()));

    for (var bulan = 1;
        bulan <= maksBulan &&
            tercapai.length < urut.length &&
            budgetBulanan > 0;
        bulan++) {
      var anggaran = budgetBulanan;
      final jatah = <int, int>{};

      // Tahap 1: jatah minimum agar tetap sesuai target.
      for (final w in urut) {
        final s = sisa[w.id]!;
        if (s <= 0 || anggaran <= 0) continue;
        final bulanTersisa = w.bulanTarget - bulan + 1;
        final perlu = bulanTersisa >= 1 ? (s / bulanTersisa).ceil() : s;
        final beri = perlu < anggaran ? perlu : anggaran;
        jatah[w.id] = beri;
        anggaran -= beri;
      }
      // Tahap 2: sisa anggaran ke target terdekat.
      for (final w in urut) {
        if (anggaran <= 0) break;
        final kurang = sisa[w.id]! - (jatah[w.id] ?? 0);
        if (kurang <= 0) continue;
        final beri = kurang < anggaran ? kurang : anggaran;
        jatah[w.id] = (jatah[w.id] ?? 0) + beri;
        anggaran -= beri;
      }

      jatah.forEach((id, n) {
        if (bulan == 1) alokasiAwal[id] = n;
        sisa[id] = sisa[id]! - n;
        if (sisa[id]! <= 0) tercapai.putIfAbsent(id, () => bulan);
      });
    }

    sw.stop();
    return HasilProyeksi(
      budgetBulanan: budgetBulanan,
      kebutuhanBulanan: kebutuhan,
      lamaHitung: sw.elapsed,
      items: [
        for (final w in urut)
          ProyeksiItem(
              input: w,
              alokasiBulanPertama: alokasiAwal[w.id]!,
              bulanTercapai: tercapai[w.id]),
      ],
    );
  }
}

// =====================================================================
// WORKMANAGER: Pengecekan Deadline Berkala
// =====================================================================

/// Entry point WorkManager (dijalankan Android di isolate terpisah, meski aplikasi ditutup).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == BackgroundService.taskCekDeadline) {
      return BackgroundService.cekDeadline();
    }
    return true;
  });
}

class BackgroundService {
  BackgroundService._();

  static const taskCekDeadline = 'cek_deadline_wishlist';
  static const _uniqueBerkala = 'tabungan_wishlist.cek_deadline';
  static const _uniqueSekarang = 'tabungan_wishlist.cek_deadline_sekarang';
  static const _prefAktif = 'cek_deadline_aktif';

  /// Wishlist dengan sisa hari ≤ batas ini akan diingatkan.
  static const batasHari = 7;

  static bool get didukung =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> initialize() async {
    if (!didukung) return;
    await Workmanager().initialize(callbackDispatcher);
  }

  static Future<bool> isAktif() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefAktif) ?? false;
  }

  /// Mengaktifkan/mematikan pengecekan deadline harian.
  static Future<void> setAktif(bool aktif) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefAktif, aktif);
    if (!didukung) return;
    if (aktif) {
      await Workmanager().registerPeriodicTask(
        _uniqueBerkala,
        taskCekDeadline,
        frequency: const Duration(hours: 24),
        initialDelay: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    } else {
      await Workmanager().cancelByUniqueName(_uniqueBerkala);
    }
  }

  /// Menjalankan pengecekan sekali lewat WorkManager (untuk demo/uji).
  static Future<void> jalankanSekarang() async {
    if (!didukung) return;
    await Workmanager().registerOneOffTask(
      _uniqueSekarang,
      taskCekDeadline,
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }

  /// Isi tugas latar belakang: ambil wishlist berjalan dari REST API, lalu kirim notifikasi
  /// untuk yang mendekati tanggal target. Tidak memakai GetX (isolate terpisah).
  /// Mengembalikan false agar WorkManager mencoba ulang jika jaringan bermasalah.
  static Future<bool> cekDeadline() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(StorageService.keyToken);
    if (token == null) return true; // belum login: tidak ada yang dicek

    final dio = Dio(BaseOptions(
      baseUrl: Env.rapikan(
          prefs.getString(StorageService.keyBaseUrl) ?? Env.apiBaseUrl),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    ));

    try {
      final res = await dio.get('/wishlists',
          queryParameters: {'status': WishlistModel.statusBerjalan});
      final data = (res.data as Map<String, dynamic>)['data'] as List<dynamic>;
      final wishlists =
          data.map((e) => WishlistModel.fromJson(e as Map<String, dynamic>));
      final mendekati = pilihMendekatiDeadline(wishlists);

      final notif = NotificationService();
      await notif.initialize();
      for (final w in mendekati) {
        await notif.tampilkan(
          id: NotificationService.idDeadlineAwal + w.id,
          kanal: KanalNotifikasi.deadline,
          judul: w.sisaHari <= 0
              ? '⏰ ${w.namaBarang}: jatuh tempo!'
              : '⏰ ${w.namaBarang}: ${Fmt.sisaHari(w.sisaHari)}',
          isi: 'Kurang ${Fmt.rupiah(w.sisaDana)}. '
              '${w.sisaHari > 0 ? 'Setor ${Fmt.rupiah(w.rekomendasiHarian)}/hari agar tercapai tepat waktu.' : 'Perpanjang tanggal target atau setor sekarang.'}',
        );
      }
      return true;
    } on DioException catch (e) {
      // 401 = sesi berakhir: tidak perlu diulang.
      return e.response?.statusCode == 401;
    } catch (_) {
      return true;
    }
  }

  /// Wishlist berjalan dengan sisa hari ≤ [batasHari], paling mendesak dulu (maks. 5 notifikasi).
  static List<WishlistModel> pilihMendekatiDeadline(
      Iterable<WishlistModel> data) {
    final hasil = data
        .where(
            (w) => !w.isTercapai && w.sisaDana > 0 && w.sisaHari <= batasHari)
        .toList()
      ..sort((a, b) => a.sisaHari.compareTo(b.sisaHari));
    return hasil.take(5).toList();
  }
}
