import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/note_model.dart';
import '../models/reminder_model.dart';

/// Database lokal SQLite (sqflite) untuk data yang tetap tersedia tanpa internet:
/// - `notes`     : catatan perbandingan harga antar toko
/// - `reminders` : jadwal pengingat menabung
class DBHelper {
  DBHelper._();

  static final DBHelper instance = DBHelper._();

  static const _namaDb = 'tabungan_wishlist.db';

  /// v1: notes(title, content). v2: + notes.toko, notes.harga, tabel reminders.
  static const _versi = 2;

  static Database? _database;

  Future<Database> get database async => _database ??= await _initDatabase();

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), _namaDb);
    return openDatabase(
      path,
      version: _versi,
      onCreate: (db, version) async {
        await _buatTabelNotes(db);
        await _buatTabelReminders(db);
      },
      // Migrasi agar data catatan dari versi sebelumnya tidak hilang.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE notes ADD COLUMN toko TEXT');
          await db.execute('ALTER TABLE notes ADD COLUMN harga INTEGER');
          await _buatTabelReminders(db);
        }
      },
    );
  }

  Future<void> _buatTabelNotes(Database db) => db.execute('''
        CREATE TABLE notes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          content TEXT NOT NULL DEFAULT '',
          toko TEXT,
          harga INTEGER,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

  Future<void> _buatTabelReminders(Database db) => db.execute('''
        CREATE TABLE reminders (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          judul TEXT NOT NULL,
          jam INTEGER NOT NULL,
          menit INTEGER NOT NULL,
          tanggal TEXT,
          aktif INTEGER NOT NULL DEFAULT 1
        )
      ''');

  // ===================== NOTES =====================

  Future<List<NoteModel>> getAllNotes() async {
    final db = await database;
    final result = await db.query('notes', orderBy: 'updated_at DESC');
    return result.map(NoteModel.fromMap).toList();
  }

  Future<int> insertNote(NoteModel note) async {
    final db = await database;
    return db.insert('notes', note.toMap()..remove('id'));
  }

  Future<int> updateNote(NoteModel note) async {
    final db = await database;
    return db.update('notes', note.toMap(), where: 'id = ?', whereArgs: [note.id]);
  }

  Future<int> deleteNote(int id) async {
    final db = await database;
    return db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  // ===================== REMINDERS =====================

  Future<List<ReminderModel>> getReminders() async {
    final db = await database;
    final result = await db.query('reminders', orderBy: 'jam, menit');
    return result.map(ReminderModel.fromMap).toList();
  }

  /// Mengembalikan pengingat lengkap dengan id dari SQLite.
  Future<ReminderModel> insertReminder(ReminderModel reminder) async {
    final db = await database;
    final id = await db.insert('reminders', reminder.toMap()..remove('id'));
    return reminder.copyWith(id: id);
  }

  Future<int> updateReminder(ReminderModel reminder) async {
    final db = await database;
    return db.update('reminders', reminder.toMap(), where: 'id = ?', whereArgs: [reminder.id]);
  }

  Future<int> deleteReminder(int id) async {
    final db = await database;
    return db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> closeDatabase() async {
    await _database?.close();
    _database = null;
  }
}
