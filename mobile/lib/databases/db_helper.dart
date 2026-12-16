import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/note_model.dart';
import '../models/reminder_model.dart';

/// Database lokal SQLite (sqflite) untuk data yang tetap tersedia tanpa internet:
/// - `notes`     : catatan perbandingan harga antar toko
/// - `reminders` : jadwal pengingat menabung
///
/// sqflite tidak tersedia di browser, jadi saat aplikasi dijalankan di Chrome (web)
/// data disimpan di penyimpanan browser lewat [_WebStore]. Di Android tetap SQLite.
class DBHelper {
  DBHelper._();

  static final DBHelper instance = DBHelper._();

  static const _namaDb = 'tabungan_wishlist.db';

  /// v1: notes(title, content). v2: + notes.toko, notes.harga, tabel reminders.
  static const _versi = 2;

  static Database? _database;

  /// true saat berjalan di browser (bisa dipaksa di unit test).
  static bool get pakaiWeb => paksaWeb ?? kIsWeb;

  @visibleForTesting
  static bool? paksaWeb;

  final _notesWeb = _WebStore('web_notes');
  final _remindersWeb = _WebStore('web_reminders');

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
    if (pakaiWeb) {
      final list = (await _notesWeb.semua()).map(NoteModel.fromMap).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    }
    final db = await database;
    final result = await db.query('notes', orderBy: 'updated_at DESC');
    return result.map(NoteModel.fromMap).toList();
  }

  Future<int> insertNote(NoteModel note) async {
    if (pakaiWeb) return _notesWeb.tambah(note.toMap());
    final db = await database;
    return db.insert('notes', note.toMap()..remove('id'));
  }

  Future<int> updateNote(NoteModel note) async {
    if (pakaiWeb) return _notesWeb.ubah(note.toMap());
    final db = await database;
    return db.update('notes', note.toMap(), where: 'id = ?', whereArgs: [note.id]);
  }

  Future<int> deleteNote(int id) async {
    if (pakaiWeb) return _notesWeb.hapus(id);
    final db = await database;
    return db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  // ===================== REMINDERS =====================

  Future<List<ReminderModel>> getReminders() async {
    if (pakaiWeb) {
      final list = (await _remindersWeb.semua()).map(ReminderModel.fromMap).toList()
        ..sort((a, b) => (a.jam * 60 + a.menit).compareTo(b.jam * 60 + b.menit));
      return list;
    }
    final db = await database;
    final result = await db.query('reminders', orderBy: 'jam, menit');
    return result.map(ReminderModel.fromMap).toList();
  }

  /// Mengembalikan pengingat lengkap dengan id dari SQLite.
  Future<ReminderModel> insertReminder(ReminderModel reminder) async {
    if (pakaiWeb) return reminder.copyWith(id: await _remindersWeb.tambah(reminder.toMap()));
    final db = await database;
    final id = await db.insert('reminders', reminder.toMap()..remove('id'));
    return reminder.copyWith(id: id);
  }

  Future<int> updateReminder(ReminderModel reminder) async {
    if (pakaiWeb) return _remindersWeb.ubah(reminder.toMap());
    final db = await database;
    return db.update('reminders', reminder.toMap(), where: 'id = ?', whereArgs: [reminder.id]);
  }

  Future<int> deleteReminder(int id) async {
    if (pakaiWeb) return _remindersWeb.hapus(id);
    final db = await database;
    return db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> closeDatabase() async {
    await _database?.close();
    _database = null;
  }
}

/// Penyimpanan sederhana untuk versi web: satu "tabel" disimpan sebagai daftar JSON
/// di SharedPreferences (localStorage browser), dengan id auto-increment seperti SQLite.
class _WebStore {
  _WebStore(this._key);

  final String _key;

  String get _keyId => '${_key}_next_id';

  Future<List<Map<String, dynamic>>> semua() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _simpan(List<Map<String, dynamic>> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(data));
  }

  Future<int> tambah(Map<String, dynamic> baris) async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_keyId) ?? 1;
    await prefs.setInt(_keyId, id + 1);
    final data = await semua()..add({...baris, 'id': id});
    await _simpan(data);
    return id;
  }

  Future<int> ubah(Map<String, dynamic> baris) async {
    final data = await semua();
    final i = data.indexWhere((e) => e['id'] == baris['id']);
    if (i < 0) return 0;
    data[i] = {...baris};
    await _simpan(data);
    return 1;
  }

  Future<int> hapus(int id) async {
    final data = await semua();
    final sebelum = data.length;
    data.removeWhere((e) => e['id'] == id);
    await _simpan(data);
    return sebelum - data.length;
  }
}
