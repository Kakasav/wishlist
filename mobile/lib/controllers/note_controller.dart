import 'package:get/get.dart';

import '../databases/db_helper.dart';
import '../models/note_model.dart';
import '../services/api_exception.dart';

/// Kumpulan catatan untuk satu barang, diurutkan dari harga termurah.
class KelompokCatatan {
  const KelompokCatatan({required this.judul, required this.catatan});

  final String judul;
  final List<NoteModel> catatan;

  List<NoteModel> get berharga =>
      catatan.where((n) => n.harga != null).toList();

  /// Catatan termurah; hanya ada jika minimal dua toko punya harga (ada yang dibandingkan).
  NoteModel? get termurah => berharga.length >= 2 ? berharga.first : null;

  /// Selisih harga termahal dan termurah (penghematan jika membeli di toko termurah).
  int get selisih =>
      berharga.length >= 2 ? berharga.last.harga! - berharga.first.harga! : 0;

  DateTime get terakhirDiubah =>
      catatan.map((n) => n.updatedAt).reduce((a, b) => a.isAfter(b) ? a : b);
}

/// CRUD catatan perbandingan harga di SQLite (offline).
class NoteController extends GetxController {
  NoteController({DBHelper? db}) : _db = db ?? DBHelper.instance;

  final DBHelper _db;

  final RxList<NoteModel> notes = <NoteModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString query = ''.obs;

  /// Catatan dikelompokkan per nama barang & difilter sesuai pencarian.
  List<KelompokCatatan> get kelompok {
    final q = query.value.trim().toLowerCase();
    final terfilter = q.isEmpty
        ? notes
        : notes.where((n) =>
            n.title.toLowerCase().contains(q) ||
            (n.toko?.toLowerCase().contains(q) ?? false) ||
            n.content.toLowerCase().contains(q));
    return kelompokkan(terfilter);
  }

  /// Daftar nama barang yang sudah ada (saran saat menambah catatan toko lain).
  List<String> get daftarBarang {
    final hasil = <String, String>{};
    for (final n in notes) {
      hasil.putIfAbsent(n.kunciBarang, () => n.title.trim());
    }
    return hasil.values.toList();
  }

  /// Fungsi murni pengelompokan (dapat diuji tanpa database).
  static List<KelompokCatatan> kelompokkan(Iterable<NoteModel> data) {
    final map = <String, List<NoteModel>>{};
    for (final n in data) {
      map.putIfAbsent(n.kunciBarang, () => []).add(n);
    }
    final hasil = map.values.map((list) {
      list.sort((a, b) {
        if (a.harga == null && b.harga == null)
          return b.updatedAt.compareTo(a.updatedAt);
        if (a.harga == null) return 1;
        if (b.harga == null) return -1;
        return a.harga!.compareTo(b.harga!);
      });
      // Judul kelompok mengikuti penulisan catatan pertama yang dibuat.
      final pertama =
          list.reduce((a, b) => b.createdAt.isBefore(a.createdAt) ? b : a);
      return KelompokCatatan(judul: pertama.title.trim(), catatan: list);
    }).toList()
      ..sort((a, b) => b.terakhirDiubah.compareTo(a.terakhirDiubah));
    return hasil;
  }

  @override
  void onInit() {
    super.onInit();
    loadNotes();
  }

  Future<void> loadNotes() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      notes.assignAll(await _db.getAllNotes());
    } catch (e) {
      errorMessage.value = ApiException.ramah(e,
          cadangan: 'Maaf, catatan belum bisa dimuat. Silakan coba lagi.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> addNote({
    required String title,
    String content = '',
    String? toko,
    int? harga,
  }) async {
    try {
      final now = DateTime.now();
      await _db.insertNote(NoteModel(
        title: title.trim(),
        content: content.trim(),
        toko: _kosongJadiNull(toko),
        harga: harga,
        createdAt: now,
        updatedAt: now,
      ));
      await loadNotes();
      return true;
    } catch (e) {
      errorMessage.value = ApiException.ramah(e,
          cadangan: 'Maaf, catatan belum bisa disimpan. Silakan coba lagi.');
      return false;
    }
  }

  Future<bool> editNote({
    required NoteModel note,
    required String title,
    String content = '',
    String? toko,
    int? harga,
  }) async {
    try {
      final tokoBaru = _kosongJadiNull(toko);
      await _db.updateNote(note.copyWith(
        title: title.trim(),
        content: content.trim(),
        toko: tokoBaru,
        hapusToko: tokoBaru == null,
        harga: harga,
        hapusHarga: harga == null,
        updatedAt: DateTime.now(),
      ));
      await loadNotes();
      return true;
    } catch (e) {
      errorMessage.value = ApiException.ramah(e,
          cadangan:
              'Maaf, perubahan catatan belum bisa disimpan. Silakan coba lagi.');
      return false;
    }
  }

  Future<bool> removeNote(int id) async {
    try {
      await _db.deleteNote(id);
      await loadNotes();
      return true;
    } catch (e) {
      errorMessage.value = ApiException.ramah(e,
          cadangan: 'Maaf, catatan belum bisa dihapus. Silakan coba lagi.');
      return false;
    }
  }

  String? _kosongJadiNull(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
}
