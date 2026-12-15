/// Rekomendasi setoran agar target tercapai tepat waktu.
/// Rumus sama dengan backend (WishlistModel::hitungRekomendasi) sehingga
/// pratinjau di form selalu konsisten dengan hasil dari server.
class Rekomendasi {
  final int harian;
  final int mingguan;
  final int bulanan;
  final int sisaHari;
  final int sisaDana;

  const Rekomendasi({
    required this.harian,
    required this.mingguan,
    required this.bulanan,
    required this.sisaHari,
    required this.sisaDana,
  });
}

class SavingsCalculator {
  SavingsCalculator._();

  static Rekomendasi hitung({
    required int hargaTarget,
    required DateTime tanggalTarget,
    int terkumpul = 0,
    DateTime? hariIni,
  }) {
    final now = hariIni ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(tanggalTarget.year, tanggalTarget.month, tanggalTarget.day);

    final sisaDana = (hargaTarget - terkumpul) < 0 ? 0 : hargaTarget - terkumpul;
    // Pakai UTC agar selisih hari tidak terganggu pergantian zona waktu / DST.
    final selisih = DateTime.utc(target.year, target.month, target.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
    final sisaHari = selisih < 0 ? 0 : selisih;

    if (sisaDana == 0) {
      return Rekomendasi(harian: 0, mingguan: 0, bulanan: 0, sisaHari: sisaHari, sisaDana: 0);
    }

    final hari = sisaHari < 1 ? 1 : sisaHari;
    final minggu = (hari / 7).ceil();
    final bulan = (hari / 30).ceil();

    return Rekomendasi(
      harian: (sisaDana / hari).ceil(),
      mingguan: (sisaDana / (minggu < 1 ? 1 : minggu)).ceil(),
      bulanan: (sisaDana / (bulan < 1 ? 1 : bulan)).ceil(),
      sisaHari: sisaHari,
      sisaDana: sisaDana,
    );
  }
}
