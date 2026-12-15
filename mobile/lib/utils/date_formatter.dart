import 'package:intl/intl.dart';

/// Format tanggal & waktu untuk fitur Orang 2 (locale id_ID diinisialisasi di main.dart).
class DateFormatter {
  DateFormatter._();

  /// 15 Des 2026
  static String tanggal(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);

  /// Selasa, 15 Desember 2026
  static String tanggalPanjang(DateTime d) => DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);

  /// 15 Des 2026, 08.30
  static String tanggalJam(DateTime d) => DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(d);

  /// 08.30
  static String jam(int jam, int menit) =>
      '${jam.toString().padLeft(2, '0')}.${menit.toString().padLeft(2, '0')}';

  /// Hitung mundur: 04:59 atau 1:04:59.
  static String durasi(Duration d) {
    final detik = d.inSeconds < 0 ? 0 : d.inSeconds;
    final j = detik ~/ 3600;
    final m = (detik % 3600) ~/ 60;
    final s = detik % 60;
    final mmss = '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return j > 0 ? '$j:$mmss' : mmss;
  }

  /// "Bulan ke-3" -> "Mar 2027" dihitung dari [mulai].
  static String bulanKe(int bulan, {DateTime? mulai}) {
    final m = mulai ?? DateTime.now();
    return DateFormat('MMM yyyy', 'id_ID').format(DateTime(m.year, m.month + bulan));
  }

  static DateTime hariSaja(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool samaHari(DateTime a, DateTime b) => hariSaja(a) == hariSaja(b);

  /// Menggabungkan tanggal terpilih dengan jam saat ini (untuk tanggal transaksi setoran).
  static DateTime denganJamSekarang(DateTime tanggal) {
    final now = DateTime.now();
    return DateTime(tanggal.year, tanggal.month, tanggal.day, now.hour, now.minute, now.second);
  }
}
