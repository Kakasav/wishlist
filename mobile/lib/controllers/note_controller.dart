
import 'package:get/get.dart';

import '../models/note_model.dart';
import '../services/database_service.dart';

class NoteController extends GetxController {
  final DatabaseService _databaseService = DatabaseService.instance;

  // Daftar catatan yang ditampilkan di halaman.
  final RxList<NoteModel> notes = <NoteModel>[].obs;

  // Status loading.
  final RxBool isLoading = false.obs;

  // Status ketika terjadi kesalahan.
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadNotes();
  }

  // Mengambil seluruh catatan dari SQLite.
  Future<void> loadNotes() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final result = await _databaseService.getAllNotes();
      notes.assignAll(result);
    } catch (e) {
      errorMessage.value = 'Gagal memuat catatan: $e';
    } finally {
      isLoading.value = false;
    }
  }

  // Menambahkan catatan baru.
  Future<bool> addNote({
    required String title,
    required String content,
  }) async {
    try {
      final now = DateTime.now();

      final note = NoteModel(
        title: title.trim(),
        content: content.trim(),
        createdAt: now,
        updatedAt: now,
      );

      await _databaseService.insertNote(note);
      await loadNotes();

      return true;
    } catch (e) {
      errorMessage.value = 'Gagal menambahkan catatan: $e';
      return false;
    }
  }

  // Memperbarui catatan.
  Future<bool> editNote({
    required NoteModel note,
    required String title,
    required String content,
  }) async {
    try {
      final updatedNote = note.copyWith(
        title: title.trim(),
        content: content.trim(),
        updatedAt: DateTime.now(),
      );

      await _databaseService.updateNote(updatedNote);
      await loadNotes();

      return true;
    } catch (e) {
      errorMessage.value = 'Gagal mengubah catatan: $e';
      return false;
    }
  }

  // Menghapus catatan.
  Future<bool> removeNote(int id) async {
    try {
      await _databaseService.deleteNote(id);
      await loadNotes();

      return true;
    } catch (e) {
      errorMessage.value = 'Gagal menghapus catatan: $e';
      return false;
    }
  }
}
