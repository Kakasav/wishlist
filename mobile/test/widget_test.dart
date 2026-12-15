import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tabungan_wishlist/models/dashboard_model.dart';
import 'package:tabungan_wishlist/models/wishlist_model.dart';
import 'package:tabungan_wishlist/utils/formatters.dart';
import 'package:tabungan_wishlist/utils/rupiah_input_formatter.dart';
import 'package:tabungan_wishlist/utils/savings_calculator.dart';
import 'package:tabungan_wishlist/utils/validators.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  group('SavingsCalculator (sama dengan rumus backend)', () {
    final hariIni = DateTime(2026, 12, 14);

    test('target 3.000.000 dalam 90 hari', () {
      final r = SavingsCalculator.hitung(
        hargaTarget: 3000000,
        tanggalTarget: DateTime(2027, 3, 14),
        hariIni: hariIni,
      );
      expect(r.sisaHari, 90);
      expect(r.harian, 33334); // ceil(3.000.000 / 90)
      expect(r.bulanan, 1000000); // 3 bulan
    });

    test('dana sudah memenuhi target -> rekomendasi 0', () {
      final r = SavingsCalculator.hitung(
        hargaTarget: 500000,
        terkumpul: 600000,
        tanggalTarget: DateTime(2027, 1, 1),
        hariIni: hariIni,
      );
      expect(r.sisaDana, 0);
      expect(r.harian, 0);
    });

    test('tanggal target sudah lewat -> sisa dana harus dipenuhi sekaligus', () {
      final r = SavingsCalculator.hitung(
        hargaTarget: 1000000,
        terkumpul: 400000,
        tanggalTarget: DateTime(2026, 12, 1),
        hariIni: hariIni,
      );
      expect(r.sisaHari, 0);
      expect(r.harian, 600000);
    });
  });

  group('Validators', () {
    test('nama barang wajib & minimal 3 karakter', () {
      expect(Validators.namaBarang(''), isNotNull);
      expect(Validators.namaBarang('ab'), isNotNull);
      expect(Validators.namaBarang('Laptop'), isNull);
    });

    test('harga harus lebih dari nol', () {
      expect(Validators.nominal(''), isNotNull);
      expect(Validators.nominal('0'), isNotNull);
      expect(Validators.nominal('1.500.000'), isNull);
    });

    test('penarikan tidak boleh melebihi saldo', () {
      expect(Validators.nominal('200.000', max: 100000), isNotNull);
      expect(Validators.nominal('50.000', max: 100000), isNull);
    });

    test('tanggal target tidak boleh lampau, kecuali tanggal lama saat edit', () {
      final kemarin = DateTime.now().subtract(const Duration(days: 1));
      expect(Validators.tanggalTarget(null), isNotNull);
      expect(Validators.tanggalTarget(kemarin), isNotNull);
      expect(Validators.tanggalTarget(kemarin, tanggalLama: kemarin), isNull);
      expect(Validators.tanggalTarget(DateTime.now()), isNull);
    });

    test('email', () {
      expect(Validators.email('salah'), isNotNull);
      expect(Validators.email('demo@wishlist.test'), isNull);
    });
  });

  group('Formatter', () {
    test('Rupiah & parse input', () {
      expect(Fmt.rupiah(1500000), 'Rp 1.500.000');
      expect(Fmt.rupiah(1500000, hidden: true), 'Rp ••••••');
      expect(RupiahInputFormatter.parse('1.500.000'), 1500000);
      expect(RupiahInputFormatter.parse(''), isNull);
    });
  });

  group('Model parsing dari JSON REST API', () {
    test('WishlistModel menerima angka berupa string (MySQL) maupun int', () {
      final w = WishlistModel.fromJson({
        'id': '4',
        'nama_barang': 'Kamera',
        'harga_target': '2500000',
        'dana_terkumpul': 2500000,
        'progress_persen': 100,
        'tanggal_target': '2027-03-14',
        'status': 'tercapai',
        'sumber_input': 'ml_scan',
        'riwayat': [
          {
            'id': 1,
            'wishlist_id': 4,
            'tipe': 'setor',
            'nominal': '2500000',
            'tanggal': '2026-12-14 10:00:00'
          },
        ],
      });
      expect(w.id, 4);
      expect(w.hargaTarget, 2500000);
      expect(w.isTercapai, isTrue);
      expect(w.isFromMlScan, isTrue);
      expect(w.progress, 1.0);
      expect(w.riwayat.single.isSetor, isTrue);
    });

    test('WishlistInput.toJson sesuai kontrak API', () {
      final json = WishlistInput(
        namaBarang: '  Sepatu  ',
        hargaTarget: 750000,
        tanggalTarget: DateTime(2027, 1, 14),
        sumberInput: WishlistModel.sumberMlScan,
      ).toJson();
      expect(json['nama_barang'], 'Sepatu');
      expect(json['tanggal_target'], '2027-01-14');
      expect(json['sumber_input'], 'ml_scan');
    });

    test('DashboardModel', () {
      final d = DashboardModel.fromJson({
        'ringkasan': {
          'total_terkumpul': 3050000,
          'total_target': 10450000,
          'progress_global': 29.19
        },
        'prioritas': [],
        'riwayat_terbaru': [],
      });
      expect(d.totalTerkumpul, 3050000);
      expect(d.progress, closeTo(0.2919, 0.0001));
    });
  });
}
