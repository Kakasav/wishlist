import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabungan_wishlist/databases/db_helper.dart';
import 'package:tabungan_wishlist/models/note_model.dart';
import 'package:tabungan_wishlist/models/reminder_model.dart';

/// Versi browser (Chrome) memakai penyimpanan SharedPreferences karena sqflite tidak ada di web.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DBHelper.paksaWeb = true;
  });
  tearDown(() => DBHelper.paksaWeb = null);

  test('CRUD catatan di mode web, urut terbaru dulu', () async {
    final db = DBHelper.instance;
    final lama = DateTime(2026, 1, 1);
    final baru = DateTime(2026, 2, 1);
    final id1 = await db.insertNote(NoteModel(title: 'Sepatu', toko: 'A', harga: 500000, createdAt: lama, updatedAt: lama));
    final id2 = await db.insertNote(NoteModel(title: 'Sepatu', toko: 'B', harga: 450000, createdAt: baru, updatedAt: baru));
    expect(id2, id1 + 1);

    var semua = await db.getAllNotes();
    expect(semua.map((n) => n.toko), ['B', 'A']);

    await db.updateNote(semua.last.copyWith(harga: 400000));
    semua = await db.getAllNotes();
    expect(semua.firstWhere((n) => n.id == id1).harga, 400000);

    expect(await db.deleteNote(id2), 1);
    expect((await db.getAllNotes()).single.id, id1);
  });

  test('CRUD pengingat di mode web, urut berdasarkan jam', () async {
    final db = DBHelper.instance;
    final malam = await db.insertReminder(const ReminderModel(judul: 'Malam', jam: 20, menit: 0));
    final pagi = await db.insertReminder(const ReminderModel(judul: 'Pagi', jam: 7, menit: 30));
    expect(malam.id, isNotNull);

    expect((await db.getReminders()).map((r) => r.judul), ['Pagi', 'Malam']);

    await db.updateReminder(pagi.copyWith(aktif: false));
    expect((await db.getReminders()).first.aktif, isFalse);

    await db.deleteReminder(malam.id!);
    expect((await db.getReminders()).single.judul, 'Pagi');
  });
}
