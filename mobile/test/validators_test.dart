import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabungan_wishlist/services/api_exception.dart';
import 'package:tabungan_wishlist/utils/validators.dart';

void main() {
  group('Validators.namaBarang', () {
    test('menerima nama wajar berisi huruf, angka & tanda baca umum', () {
      for (final nama in [
        'iPhone 15 Pro',
        'Sepatu Lari (Hitam)',
        "Kaos Levi's",
        'Laptop 14 inci ASUS',
        'Rice cooker 1.8 L',
        'Kursi & Meja'
      ]) {
        expect(Validators.namaBarang(nama), isNull, reason: nama);
      }
    });

    test('menolak simbol saja, angka saja, dan simbol aneh', () {
      expect(
          Validators.namaBarang('@@@'), 'Nama barang harus mengandung huruf');
      expect(
          Validators.namaBarang('12345'), 'Nama barang harus mengandung huruf');
      expect(Validators.namaBarang('Sepatu #1'),
          contains('tidak boleh berisi simbol'));
      expect(Validators.namaBarang('   '), 'Nama barang wajib diisi');
      expect(Validators.namaBarang('TV'), 'Nama barang minimal 3 karakter');
      expect(Validators.namaBarang('a' * 151),
          'Nama barang maksimal 150 karakter');
    });
  });

  group('Validators.namaToko', () {
    test('opsional, tetapi bila diisi harus wajar', () {
      expect(Validators.namaToko(''), isNull);
      expect(Validators.namaToko('Shopee'), isNull);
      expect(Validators.namaToko('Toko Budi 88'), isNull);
      expect(Validators.namaToko('A'), 'Nama toko minimal 2 karakter');
      expect(Validators.namaToko('!!!'), 'Nama toko harus mengandung huruf');
      expect(Validators.namaToko('x' * 101), 'Nama toko maksimal 100 karakter');
    });
  });

  group('Validators akun', () {
    test('email & password punya batas panjang', () {
      expect(
          Validators.email('nama@gmail'), contains('contoh: nama@gmail.com'));
      expect(Validators.email('${'a' * 145}@x.com'),
          'Email maksimal 150 karakter');
      expect(Validators.password('a' * 73), 'Password maksimal 72 karakter');
      expect(Validators.password('rahasia'), isNull);
    });
  });

  group('Validators.nominal dengan batas', () {
    test('setoran tidak boleh melebihi sisa target', () {
      const pesan = 'Nominal melebihi sisa target (Rp 50.000)';
      expect(
          Validators.nominal('60.000', max: 50000, maxMessage: pesan), pesan);
      expect(
          Validators.nominal('50.000', max: 50000, maxMessage: pesan), isNull);
      expect(Validators.nominal('0'), 'Nominal harus lebih dari 0');
    });
  });

  group('Pesan error ramah pengguna', () {
    RequestOptions opsi() =>
        RequestOptions(path: 'http://10.0.2.2:8080/api/wishlists');

    test('tidak menampilkan istilah teknis', () {
      final koneksi = ApiException.fromDio(DioException(
          requestOptions: opsi(), type: DioExceptionType.connectionError));
      expect(koneksi.message,
          startsWith('Maaf, aplikasi tidak dapat terhubung ke server.'));

      final server = ApiException.fromDio(DioException(
        requestOptions: opsi(),
        type: DioExceptionType.badResponse,
        response: Response(
            requestOptions: opsi(),
            statusCode: 500,
            data: {'message': 'SQLSTATE[42S02]'}),
      ));
      expect(server.message,
          'Maaf, sistem sedang mengalami gangguan. Silakan coba beberapa saat lagi.');
      expect(server.message, isNot(contains('SQLSTATE')));

      final hilang = ApiException.fromDio(DioException(
        requestOptions: opsi(),
        type: DioExceptionType.badResponse,
        response: Response(
            requestOptions: opsi(),
            statusCode: 404,
            data: {'message': 'Route not found'}),
      ));
      expect(hilang.message,
          'Data yang Anda cari tidak ditemukan atau sudah dihapus.');
    });

    test('ramah() menyembunyikan error non-API', () {
      expect(
          ApiException.ramah(
              StateError('Null check operator used on a null value')),
          ApiException.pesanUmum);
      expect(ApiException.ramah(ApiException('Saldo tidak mencukupi')),
          'Saldo tidak mencukupi');
      expect(ApiException.ramah(Exception('x'), cadangan: 'Catatan gagal'),
          'Catatan gagal');
    });
  });
}
