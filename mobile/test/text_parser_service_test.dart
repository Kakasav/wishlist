import 'package:flutter_test/flutter_test.dart';
import 'package:tabungan_wishlist/services/text_parser_service.dart';

/// Uji engine pengolahan hasil OCR Google ML Kit dengan contoh teks mentah
/// yang meniru keluaran TextRecognizer (baris dipisah "\n").
void main() {
  const parser = TextParserService();

  group('parseNominal', () {
    test('pemisah ribuan titik', () {
      expect(TextParserService.parseNominal('2.499.000'), 2499000);
    });
    test('desimal ,00 tidak dikalikan 100', () {
      expect(TextParserService.parseNominal('50.000,00'), 50000);
    });
    test('format internasional', () {
      expect(TextParserService.parseNominal('1,250,000.00'), 1250000);
    });
    test('akhiran ,- dan spasi', () {
      expect(TextParserService.parseNominal('75.000,-'), 75000);
      expect(TextParserService.parseNominal('1. 500.000'), 1500000);
    });
    test('huruf O/l hasil salah baca OCR', () {
      expect(TextParserService.parseNominal('1OO.OOO'), 100000);
      expect(TextParserService.parseNominal('l5.000'), 15000);
    });
    test('teks tanpa angka', () {
      expect(TextParserService.parseNominal('abc'), isNull);
    });
  });

  group('Scan label harga', () {
    test('memilih harga promo, bukan harga normal / hemat', () {
      final hasil = parser.parseLabelHarga('''
SEPATU RUNNING ABC PRO
Harga Normal Rp 3.000.000
Harga Promo Rp 2.499.000
Hemat Rp 501.000''');
      expect(hasil.harga, 2499000);
      expect(hasil.namaBarang, 'SEPATU RUNNING ABC PRO');
      expect(hasil.kandidatHarga, containsAll([2499000, 3000000]));
      expect(hasil.kandidatHarga, isNot(contains(501000)));
    });

    test('screenshot e-commerce: abaikan harga coret berpersen & teks UI', () {
      final hasil = parser.parseLabelHarga('''
Rp2.499.000
Rp3.000.000 17%
Sepatu Running Pria ABC Pro Original
Terjual 1rb+ 4.9
Beli Sekarang''');
      expect(hasil.harga, 2499000);
      expect(hasil.namaBarang, 'Sepatu Running Pria ABC Pro Original');
    });

    test('mengabaikan cicilan per bulan', () {
      final hasil = parser.parseLabelHarga('''
Laptop XYZ 14
Rp 8.999.000
Cicilan Rp 750.000/bln''');
      expect(hasil.harga, 8999000);
      expect(hasil.namaBarang, 'Laptop XYZ 14');
    });

    test('nominal tanpa Rp tetap terbaca', () {
      final hasil = parser.parseLabelHarga('Kemeja Flanel\n149.000');
      expect(hasil.harga, 149000);
    });

    test('tidak ada nominal', () {
      final hasil = parser.parseLabelHarga('Barang Bagus\nStok terbatas');
      expect(hasil.nominalDitemukan, isFalse);
      expect(hasil.namaBarang, 'Barang Bagus');
    });
  });

  group('Scan bukti transfer', () {
    test('m-banking: nominal berlabel di baris sebelumnya, admin Rp 0', () {
      final hasil = parser.parseStrukTransfer('''
Transfer Berhasil
15 Des 2026 10:23:11
Rekening Tujuan
1234567890
Nominal
Rp 250.000,00
Biaya Admin
Rp 0,00
Total
Rp 250.000,00''');
      expect(hasil.nominal, 250000);
      expect(hasil.tanggal, DateTime(2026, 12, 15));
    });

    test('e-wallet: nominal bukan total yang termasuk biaya', () {
      final hasil = parser.parseStrukTransfer('''
Kirim Uang Berhasil
Jumlah Rp50.000
Biaya Admin Rp1.000
Total Rp51.000
Tanggal 14/12/2026''');
      expect(hasil.nominal, 50000);
      expect(hasil.tanggal, DateTime(2026, 12, 14));
    });

    test('biaya di baris sendiri tidak menyingkirkan Total sesudahnya', () {
      final hasil = parser.parseStrukTransfer('''
Biaya Admin Rp 2.500
Total Rp 102.500''');
      expect(hasil.nominal, 102500);
    });

    test('mengabaikan saldo & nomor rekening', () {
      final hasil = parser.parseStrukTransfer('''
Setor Tunai
No. Rek 0987654321
Rp 300.000
Saldo Akhir Rp 4.300.000''');
      expect(hasil.nominal, 300000);
    });

    test('tanggal ISO & tanggal dua digit', () {
      expect(parser.cariTanggal('Waktu: 2026-12-01 08:00'), DateTime(2026, 12, 1));
      expect(parser.cariTanggal('Tgl 05-11-26'), DateTime(2026, 11, 5));
      expect(parser.cariTanggal('Date: 3 December 2026'), DateTime(2026, 12, 3));
    });

    test('jam berformat titik tidak dianggap tanggal, tanggal tidak valid ditolak', () {
      expect(parser.cariTanggal('10.23.11'), isNull);
      expect(parser.cariTanggal('31/02/2026'), isNull);
    });

    test('struk tanpa nominal', () {
      expect(parser.parseStrukTransfer('Terima kasih').nominalDitemukan, isFalse);
    });
  });

  test('estimasi setoran memakai rumus yang sama dengan server', () {
    final r = parser.estimasiSetoran(
      harga: 3000000,
      tanggalTarget: DateTime.now().add(const Duration(days: 30)),
    );
    expect(r.harian, 100000);
    expect(r.bulanan, 3000000);
  });
}
