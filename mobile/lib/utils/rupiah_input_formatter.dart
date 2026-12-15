import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Memformat input angka menjadi pemisah ribuan saat diketik: 1500000 -> 1.500.000
class RupiahInputFormatter extends TextInputFormatter {
  RupiahInputFormatter({this.maxDigits = 12});

  final int maxDigits;
  static final _format = NumberFormat.decimalPattern('id_ID');

  /// Mengambil nilai angka dari teks berformat (1.500.000 -> 1500000).
  static int? parse(String? text) {
    final digits = (text ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  static String format(int value) => _format.format(value);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);

    final formatted = _format.format(int.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
