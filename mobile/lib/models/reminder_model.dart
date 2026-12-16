/// Jadwal pengingat menabung yang disimpan di SQLite (tabel `reminders`).
///
/// [tanggal] null berarti pengingat harian (berulang setiap hari pada jam yang sama).
class ReminderModel {
  const ReminderModel({
    this.id,
    required this.judul,
    required this.jam,
    required this.menit,
    this.tanggal,
    this.aktif = true,
  });

  /// ID notifikasi = offset + id baris SQLite, agar tidak bentrok dengan notifikasi lain.
  static const offsetIdNotifikasi = 1000;

  final int? id;
  final String judul;
  final int jam;
  final int menit;
  final DateTime? tanggal;
  final bool aktif;

  bool get harian => tanggal == null;

  int get idNotifikasi => offsetIdNotifikasi + (id ?? 0);

  /// Waktu tayang berikutnya; null jika pengingat sekali-jalan sudah lewat.
  DateTime? jadwalBerikutnya([DateTime? sekarang]) {
    final now = sekarang ?? DateTime.now();
    if (harian) {
      var t = DateTime(now.year, now.month, now.day, jam, menit);
      if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
      return t;
    }
    final t = DateTime(tanggal!.year, tanggal!.month, tanggal!.day, jam, menit);
    return t.isAfter(now) ? t : null;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'judul': judul,
        'jam': jam,
        'menit': menit,
        'tanggal': tanggal?.toIso8601String(),
        'aktif': aktif ? 1 : 0,
      };

  factory ReminderModel.fromMap(Map<String, dynamic> map) => ReminderModel(
        id: map['id'] as int?,
        judul: map['judul'] as String,
        jam: map['jam'] as int,
        menit: map['menit'] as int,
        tanggal: map['tanggal'] == null ? null : DateTime.parse(map['tanggal'] as String),
        aktif: (map['aktif'] as int? ?? 1) == 1,
      );

  ReminderModel copyWith({int? id, String? judul, int? jam, int? menit, DateTime? tanggal, bool? aktif}) {
    return ReminderModel(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      jam: jam ?? this.jam,
      menit: menit ?? this.menit,
      tanggal: tanggal ?? this.tanggal,
      aktif: aktif ?? this.aktif,
    );
  }
}
