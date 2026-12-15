import '../utils/savings_calculator.dart';

/// Satu angka nominal yang ditemukan pada teks OCR beserta konteks barisnya.
class KandidatNominal {
  const KandidatNominal({
    required this.nilai,
    required this.baris,
    required this.indexBaris,
    required this.adaMataUang,
    required this.skor,
  });

  final int nilai;
  final String baris;
  final int indexBaris;

  /// true jika angka diawali "Rp" / "IDR".
  final bool adaMataUang;
  final int skor;
}

/// Hasil olahan scan label harga / screenshot katalog.
class HasilScanLabel {
  const HasilScanLabel({
    required this.teks,
    this.namaBarang,
    this.harga,
    this.kandidatHarga = const [],
  });

  final String teks;
  final String? namaBarang;
  final int? harga;

  /// Nominal lain yang terbaca, ditawarkan sebagai pilihan koreksi.
  final List<int> kandidatHarga;

  bool get nominalDitemukan => harga != null;
}

/// Hasil olahan scan bukti transfer / struk setor tunai.
class HasilScanStruk {
  const HasilScanStruk({
    required this.teks,
    this.nominal,
    this.tanggal,
    this.kandidatNominal = const [],
  });

  final String teks;
  final int? nominal;
  final DateTime? tanggal;
  final List<int> kandidatNominal;

  bool get nominalDitemukan => nominal != null;
}

/// Engine pengolahan hasil Google ML Kit Text Recognition.
///
/// Mengekstrak nominal Rupiah (mis. "Rp 2.499.000" -> 2499000), nama barang,
/// dan tanggal transaksi dari teks mentah OCR. Semua fungsi murni (tanpa plugin)
/// sehingga dapat diuji dengan unit test.
class TextParserService {
  const TextParserService();

  /// Nominal minimum yang dianggap harga/setoran (menyaring "Rp 0", nomor kecil, dsb.).
  static const nominalMinimum = 100;

  // Angka setelah "Rp"/"IDR". Huruf O/o/I/l ikut ditangkap karena OCR sering
  // salah membaca 0 dan 1 (contoh: "Rp 1OO.OOO").
  static final _polaMataUang = RegExp(
    r'(?:rp|idr)\s*[.:]?\s*([0-9][0-9oil]*(?:[.,]\s?[0-9oil]{3})*(?:[.,][0-9oil]{1,2}(?![0-9]))?)',
    caseSensitive: false,
  );

  // Angka berpemisah ribuan tanpa "Rp" (contoh "50.000" atau "1,250,000.00").
  static final _polaRibuan = RegExp(r'(?<![\d.,])\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{2})?(?!\d)');

  static final _kataNegatifStruk = RegExp(
    r'biaya|admin|fee|saldo|balance|sisa|limit|cashback|diskon|potongan|ppn|pajak|poin|kembali',
    caseSensitive: false,
  );
  static final _kataNominalUtama = RegExp(r'nominal|jumlah|amount', caseSensitive: false);
  static final _kataTotal = RegExp(r'total|setor|transfer|dana|bayar|paid', caseSensitive: false);

  static final _kataNegatifLabel = RegExp(
    r'hemat|save|diskon|disc|potongan|cicilan|/\s*bl?n|/\s*bulan|per\s*bulan|ongkir|bunga|cashback|poin|voucher|%',
    caseSensitive: false,
  );
  static final _kataHargaAsli = RegExp(r'normal|sebelum|coret|was\b', caseSensitive: false);
  static final _kataHarga = RegExp(r'harga|price|promo|spesial|special|sale|now|total', caseSensitive: false);

  static final _kataBukanNama = RegExp(
    r'^(harga|price|promo|diskon|sale|spesial|special|hemat|normal|rp|idr|total|stok|stock|'
    r'kode|sku|plu|barcode|beli|keranjang|chat|ulasan|terjual|rating|voucher|gratis|lihat|share|'
    r'bagikan|wishlist|toko|kirim|official|store)\b',
    caseSensitive: false,
  );

  // ===================== NOMINAL =====================

  /// Mengubah teks angka menjadi int.
  /// "2.499.000" -> 2499000, "50.000,00" -> 50000, "1,250,000.00" -> 1250000, "75.000,-" -> 75000.
  static int? parseNominal(String raw) {
    var s = raw
        .replaceAll(RegExp('[oO]'), '0')
        .replaceAll(RegExp('[IlL]'), '1')
        .replaceAll(RegExp(r'\s'), '')
        .replaceAll(RegExp(r'[.,]-+$'), '');
    s = s.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (s.isEmpty) return null;

    // Pemisah terakhir yang diikuti 1–2 digit adalah desimal (",00" / ".00") -> dibuang.
    final desimal = RegExp(r'[.,]\d{1,2}$').firstMatch(s);
    if (desimal != null) s = s.substring(0, desimal.start);

    final digit = s.replaceAll(RegExp(r'[.,]'), '');
    if (digit.isEmpty || digit.length > 13) return null;
    return int.tryParse(digit);
  }

  /// Semua angka nominal pada teks, lengkap dengan baris asalnya.
  List<KandidatNominal> cariKandidat(String teks, {required int Function(String baris, String sebelumnya, bool adaMataUang) skor}) {
    final baris = _pecahBaris(teks);
    final hasil = <KandidatNominal>[];

    for (var i = 0; i < baris.length; i++) {
      final line = baris[i];
      // Baris sebelumnya dipakai sebagai label hanya jika baris itu tidak memuat angka nominal
      // (OCR sering memisahkan "Nominal" dan "Rp 50.000" ke dua baris).
      final sebelumnya = i > 0 && !_adaNominal(baris[i - 1]) ? baris[i - 1] : '';
      final terpakai = <(int, int)>[];

      for (final m in _polaMataUang.allMatches(line)) {
        final nilai = parseNominal(m.group(1)!);
        terpakai.add((m.start, m.end));
        if (nilai == null || nilai < nominalMinimum) continue;
        hasil.add(KandidatNominal(
          nilai: nilai,
          baris: line,
          indexBaris: i,
          adaMataUang: true,
          skor: skor(line, sebelumnya, true),
        ));
      }

      for (final m in _polaRibuan.allMatches(line)) {
        final tumpang = terpakai.any((r) => m.start < r.$2 && m.end > r.$1);
        if (tumpang) continue;
        final nilai = parseNominal(m.group(0)!);
        if (nilai == null || nilai < nominalMinimum) continue;
        hasil.add(KandidatNominal(
          nilai: nilai,
          baris: line,
          indexBaris: i,
          adaMataUang: false,
          skor: skor(line, sebelumnya, false),
        ));
      }
    }
    return hasil;
  }

  bool _adaNominal(String line) => _polaMataUang.hasMatch(line) || _polaRibuan.hasMatch(line);

  // ===================== SCAN LABEL HARGA =====================

  /// Mengolah teks label harga / screenshot e-commerce menjadi nama barang & harga.
  HasilScanLabel parseLabelHarga(String teks) {
    final kandidat = cariKandidat(teks, skor: _skorLabel)
        .where((k) => k.skor > -50)
        .toList()
      // Skor tertinggi dulu; jika seri, harga terkecil (harga promo biasanya lebih kecil dari harga coret).
      ..sort((a, b) {
        final s = b.skor.compareTo(a.skor);
        return s != 0 ? s : a.nilai.compareTo(b.nilai);
      });

    final terpilih = kandidat.isEmpty ? null : kandidat.first;
    return HasilScanLabel(
      teks: teks,
      harga: terpilih?.nilai,
      namaBarang: cariNamaBarang(teks, barisHarga: terpilih?.indexBaris),
      kandidatHarga: _unik(kandidat.map((k) => k.nilai)),
    );
  }

  int _skorLabel(String baris, String sebelumnya, bool adaMataUang) {
    if (_kataNegatifLabel.hasMatch(baris)) return -100;
    var skor = adaMataUang ? 2 : 0;
    if (_kataHarga.hasMatch(baris) || _kataHarga.hasMatch(sebelumnya)) skor += 2;
    if (_kataHargaAsli.hasMatch(baris) || _kataHargaAsli.hasMatch(sebelumnya)) skor -= 1;
    return skor;
  }

  /// Memilih baris yang paling mungkin merupakan nama barang.
  String? cariNamaBarang(String teks, {int? barisHarga}) {
    final baris = _pecahBaris(teks);
    String? terbaik;
    var skorTerbaik = 0;

    for (var i = 0; i < baris.length; i++) {
      final line = baris[i].replaceAll(RegExp(r'\s+'), ' ').trim();
      if (!_bisaJadiNama(line)) continue;

      final huruf = RegExp('[A-Za-z]').allMatches(line).length;
      var skor = huruf > 40 ? 40 : huruf;
      if (barisHarga != null && (i - barisHarga).abs() <= 2) skor += 8;
      if (i < 3) skor += 3;

      if (skor > skorTerbaik) {
        skorTerbaik = skor;
        terbaik = line;
      }
    }
    if (terbaik == null) return null;
    return terbaik.length > 150 ? terbaik.substring(0, 150).trim() : terbaik;
  }

  bool _bisaJadiNama(String line) {
    if (line.length < 3) return false;
    if (_adaNominal(line)) return false;
    if (_kataBukanNama.hasMatch(line)) return false;
    if (_kataNegatifLabel.hasMatch(line)) return false;
    if (RegExp(r'www\.|https?:|\.com', caseSensitive: false).hasMatch(line)) return false;
    if (cariTanggal(line) != null) return false;
    final huruf = RegExp('[A-Za-z]').allMatches(line).length;
    // Minimal 3 huruf dan sebagian besar karakter adalah huruf (bukan kode/angka).
    return huruf >= 3 && huruf >= line.replaceAll(' ', '').length * 0.5;
  }

  // ===================== SCAN STRUK / BUKTI TRANSFER =====================

  /// Mengolah teks bukti transfer / struk setor menjadi nominal & tanggal transaksi.
  HasilScanStruk parseStrukTransfer(String teks) {
    final kandidat = cariKandidat(teks, skor: _skorStruk)
        .where((k) => k.skor > -50)
        .toList()
      // Skor tertinggi dulu; jika seri, yang muncul lebih awal.
      ..sort((a, b) {
        final s = b.skor.compareTo(a.skor);
        return s != 0 ? s : a.indexBaris.compareTo(b.indexBaris);
      });

    return HasilScanStruk(
      teks: teks,
      nominal: kandidat.isEmpty ? null : kandidat.first.nilai,
      tanggal: cariTanggal(teks),
      kandidatNominal: _unik(kandidat.map((k) => k.nilai)),
    );
  }

  int _skorStruk(String baris, String sebelumnya, bool adaMataUang) {
    // Label & nilai sering terpisah baris ("Biaya Admin" lalu "Rp 2.500").
    if (_kataNegatifStruk.hasMatch(baris)) return -100;
    if (_kataNegatifStruk.hasMatch(sebelumnya) && !_kataNominalUtama.hasMatch(baris)) return -100;

    var skor = adaMataUang ? 2 : 0;
    if (_kataNominalUtama.hasMatch(baris) || _kataNominalUtama.hasMatch(sebelumnya)) {
      skor += 3;
    } else if (_kataTotal.hasMatch(baris) || _kataTotal.hasMatch(sebelumnya)) {
      skor += 2;
    }
    return skor;
  }

  // ===================== TANGGAL =====================

  static const _bulan = {
    'jan': 1, 'feb': 2, 'peb': 2, 'mar': 3, 'apr': 4, 'mei': 5, 'may': 5, 'jun': 6, 'jul': 7,
    'agu': 8, 'agt': 8, 'ags': 8, 'aug': 8, 'sep': 9, 'okt': 10, 'oct': 10, 'nov': 11, 'nop': 11,
    'des': 12, 'dec': 12,
  };

  /// Mencari tanggal transaksi. Baris berlabel "Tanggal/Tgl/Date/Waktu" diutamakan.
  /// Format: 15/12/2026, 15-12-26, 2026-12-15, 15 Des 2026, 15 December 2026.
  DateTime? cariTanggal(String teks) {
    final baris = _pecahBaris(teks);
    final berlabel = RegExp(r'tanggal|tgl|date|waktu', caseSensitive: false);
    final urut = [
      ...baris.where(berlabel.hasMatch),
      ...baris.where((b) => !berlabel.hasMatch(b)),
    ];
    for (final line in urut) {
      final t = _tanggalDariBaris(line);
      if (t != null) return t;
    }
    return null;
  }

  DateTime? _tanggalDariBaris(String line) {
    for (final m in RegExp(r'\b(20\d{2})[-/.](\d{1,2})[-/.](\d{1,2})\b').allMatches(line)) {
      final t = _buatTanggal(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
      if (t != null) return t;
    }
    for (final m in RegExp(r'\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2})\b').allMatches(line)) {
      final t = _buatTanggal(_tahun(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
      if (t != null) return t;
    }
    final polaTeks = RegExp(r'\b(\d{1,2})\s*[-/ ]\s*([A-Za-z]{3,9})\.?\s*[-/ ]\s*(\d{4}|\d{2})\b');
    for (final m in polaTeks.allMatches(line)) {
      final bulan = _bulan[m[2]!.substring(0, 3).toLowerCase()];
      if (bulan == null) continue;
      final t = _buatTanggal(_tahun(m[3]!), bulan, int.parse(m[1]!));
      if (t != null) return t;
    }
    return null;
  }

  int _tahun(String s) => s.length == 2 ? 2000 + int.parse(s) : int.parse(s);

  DateTime? _buatTanggal(int tahun, int bulan, int hari) {
    if (tahun < 2000 || tahun > 2100 || bulan < 1 || bulan > 12 || hari < 1 || hari > 31) return null;
    final t = DateTime(tahun, bulan, hari);
    // Menolak tanggal tidak valid seperti 31/02 (DateTime otomatis menggeser ke bulan berikutnya).
    return t.month == bulan ? t : null;
  }

  // ===================== ESTIMASI =====================

  /// Estimasi setoran harian/mingguan/bulanan agar harga hasil scan tercapai tepat waktu
  /// (rumus sama dengan server, lihat [SavingsCalculator]).
  Rekomendasi estimasiSetoran({required int harga, required DateTime tanggalTarget, int terkumpul = 0}) {
    return SavingsCalculator.hitung(hargaTarget: harga, tanggalTarget: tanggalTarget, terkumpul: terkumpul);
  }

  // ===================== HELPER =====================

  List<String> _pecahBaris(String teks) =>
      teks.split(RegExp(r'\r?\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  List<int> _unik(Iterable<int> nilai) {
    final hasil = <int>[];
    for (final n in nilai) {
      if (!hasil.contains(n)) hasil.add(n);
    }
    return hasil;
  }
}
