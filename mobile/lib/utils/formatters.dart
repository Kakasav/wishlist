import 'package:intl/intl.dart';

/// Format Rupiah & tanggal Indonesia (butuh initializeDateFormatting('id_ID') di main.dart).
class Fmt {
  Fmt._();

  static final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  static final _angka = NumberFormat.decimalPattern('id_ID');

  static const hiddenBalance = 'Rp ••••••';

  static String rupiah(num value, {bool hidden = false}) =>
      hidden ? hiddenBalance : _rupiah.format(value);

  static String angka(num value) => _angka.format(value);

  /// 14 Desember 2026
  static String tanggal(DateTime date) => DateFormat('d MMMM yyyy', 'id_ID').format(date);

  /// 14 Des 2026, 10.30
  static String tanggalJam(DateTime date) =>
      DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(date.toLocal());

  static String persen(double value) =>
      '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1).replaceAll('.', ',')}%';

  static String sisaHari(int hari) {
    if (hari <= 0) return 'Jatuh tempo';
    if (hari == 1) return 'Besok';
    return '$hari hari lagi';
  }
}
