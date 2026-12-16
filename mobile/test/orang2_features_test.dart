import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabungan_wishlist/controllers/note_controller.dart';
import 'package:tabungan_wishlist/models/note_model.dart';
import 'package:tabungan_wishlist/models/reminder_model.dart';
import 'package:tabungan_wishlist/models/wishlist_model.dart';
import 'package:tabungan_wishlist/services/background_service.dart';
import 'package:tabungan_wishlist/services/mlkit_service.dart';
import 'package:tabungan_wishlist/utils/date_formatter.dart';

NoteModel _note(int id, String title, {String? toko, int? harga}) {
  final t = DateTime(2026, 12, 1).add(Duration(minutes: id));
  return NoteModel(id: id, title: title, toko: toko, harga: harga, createdAt: t, updatedAt: t);
}

WishlistModel _wishlist(int id, {required int sisaHari, int sisaDana = 100000, String status = 'berjalan'}) =>
    WishlistModel.fromJson({
      'id': id,
      'nama_barang': 'Barang $id',
      'harga_target': 1000000,
      'dana_terkumpul': 1000000 - sisaDana,
      'sisa_dana': sisaDana,
      'sisa_hari': sisaHari,
      'status': status,
      'tanggal_target': '2027-01-01',
    });

void main() {
  group('Catatan perbandingan harga', () {
    test('mengelompokkan per nama barang & menandai toko termurah', () {
      final kelompok = NoteController.kelompokkan([
        _note(1, 'Sepatu ABC', toko: 'Toko A', harga: 750000),
        _note(2, 'sepatu  abc ', toko: 'Toko B', harga: 699000),
        _note(3, 'Sepatu ABC', toko: 'Toko C'),
        _note(4, 'Laptop', toko: 'Toko A', harga: 9000000),
      ]);
      final sepatu = kelompok.firstWhere((k) => k.judul.toLowerCase().startsWith('sepatu'));
      expect(sepatu.catatan, hasLength(3));
      expect(sepatu.termurah?.toko, 'Toko B');
      expect(sepatu.selisih, 51000);
      expect(sepatu.catatan.last.harga, isNull); // tanpa harga di urutan terakhir

      final laptop = kelompok.firstWhere((k) => k.judul == 'Laptop');
      expect(laptop.termurah, isNull); // tidak ada pembanding
    });

    test('NoteModel toMap/fromMap', () {
      final n = _note(7, 'Kamera', toko: 'Toko X', harga: 5000000);
      final m = NoteModel.fromMap(n.toMap());
      expect(m.title, 'Kamera');
      expect(m.toko, 'Toko X');
      expect(m.harga, 5000000);
      expect(m.copyWith(hapusHarga: true).harga, isNull);
    });
  });

  group('Pengingat', () {
    final sekarang = DateTime(2026, 12, 15, 21, 0);

    test('pengingat harian dijadwalkan besok jika jamnya sudah lewat', () {
      const r = ReminderModel(id: 1, judul: 'Nabung', jam: 20, menit: 0);
      expect(r.jadwalBerikutnya(sekarang), DateTime(2026, 12, 16, 20, 0));
      expect(r.idNotifikasi, ReminderModel.offsetIdNotifikasi + 1);
    });

    test('pengingat sekali-jalan yang sudah lewat tidak dijadwalkan', () {
      final r = ReminderModel(id: 2, judul: 'Nabung', jam: 8, menit: 0, tanggal: DateTime(2026, 12, 15));
      expect(r.jadwalBerikutnya(sekarang), isNull);
      final besok = r.copyWith(tanggal: DateTime(2026, 12, 16));
      expect(besok.jadwalBerikutnya(sekarang), DateTime(2026, 12, 16, 8, 0));
    });

    test('ReminderModel toMap/fromMap', () {
      final r = ReminderModel(id: 3, judul: 'A', jam: 7, menit: 5, tanggal: DateTime(2027, 1, 2), aktif: false);
      final m = ReminderModel.fromMap(r.toMap());
      expect(m.harian, isFalse);
      expect(m.aktif, isFalse);
      expect(m.tanggal, DateTime(2027, 1, 2));
    });
  });

  group('Simulasi proyeksi (Isolate)', () {
    const a = ProyeksiInput(id: 1, nama: 'A', sisaDana: 600000, sisaHari: 90); // butuh 200rb/bln
    const b = ProyeksiInput(id: 2, nama: 'B', sisaDana: 1200000, sisaHari: 180); // butuh 200rb/bln

    test('anggaran cukup: semua tepat waktu', () {
      final h = IsolateService.simulasi([b, a], 400000);
      expect(h.kebutuhanBulanan, 400000);
      expect(h.items.first.input.id, 1); // target terdekat diprioritaskan
      expect(h.items.every((i) => i.tepatWaktu), isTrue);
      expect(h.items.first.alokasiBulanPertama, 200000);
    });

    test('anggaran kurang: ada yang telat, total dana tetap habis terbagi', () {
      final h = IsolateService.simulasi([a, b], 250000);
      expect(h.jumlahTepatWaktu, lessThan(2));
      expect(h.bulanSemuaTercapai, 8); // 1.800.000 / 250.000 = 7,2 -> 8 bulan
    });

    test('anggaran 0: tidak tercapai', () {
      final h = IsolateService.simulasi([a], 0);
      expect(h.bulanSemuaTercapai, isNull);
    });

    test('dijalankan lewat Isolate.run', () async {
      final h = await IsolateService.hitungProyeksi([a, b], 400000);
      expect(h.items, hasLength(2));
    });
  });

  test('WorkManager: memilih wishlist yang mendekati deadline', () {
    final dipilih = BackgroundService.pilihMendekatiDeadline([
      _wishlist(1, sisaHari: 30),
      _wishlist(2, sisaHari: 5),
      _wishlist(3, sisaHari: 0),
      _wishlist(4, sisaHari: 2, sisaDana: 0, status: 'tercapai'),
    ]);
    expect(dipilih.map((w) => w.id), [3, 2]);
  });

  group('Kualitas foto', () {
    Uint8List gambar(int w, int h, int Function(int x, int y) nilai) {
      final data = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final p = (y * w + x) * 4;
          final v = nilai(x, y);
          data[p] = v;
          data[p + 1] = v;
          data[p + 2] = v;
          data[p + 3] = 255;
        }
      }
      return data;
    }

    test('foto gelap & rata terdeteksi', () {
      final k = KualitasGambar.analisis(gambar(50, 50, (x, y) => 20), 50, 50);
      expect(k.terlaluGelap, isTrue);
      expect(k.buram, isTrue);
      expect(k.saran, contains('gelap'));
    });

    test('pola teks tajam dianggap baik', () {
      final k = KualitasGambar.analisis(gambar(50, 50, (x, y) => (x ~/ 2 + y ~/ 3).isEven ? 30 : 230), 50, 50);
      expect(k.baik, isTrue);
      expect(k.saran, isNull);
    });
  });

  test('DateFormatter.durasi', () {
    expect(DateFormatter.durasi(const Duration(minutes: 4, seconds: 59)), '04:59');
    expect(DateFormatter.durasi(const Duration(hours: 1, seconds: 5)), '1:00:05');
  });
}
