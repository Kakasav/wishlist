
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/note_model.dart';

class DatabaseService {
  DatabaseService._privateConstructor();

  static final DatabaseService instance =
      DatabaseService._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  // Membuat dan membuka database SQLite.
  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final pathDatabase = join(databasePath, 'tabungan_wishlist.db');

    return await openDatabase(
      pathDatabase,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // Mengambil semua catatan.
  Future<List<NoteModel>> getAllNotes() async {
    final db = await database;

    final result = await db.query(
      'notes',
      orderBy: 'updated_at DESC',
    );

    return result.map((map) => NoteModel.fromMap(map)).toList();
  }

  // Menambahkan catatan baru.
  Future<int> insertNote(NoteModel note) async {
    final db = await database;

    return await db.insert(
      'notes',
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Mengubah catatan.
  Future<int> updateNote(NoteModel note) async {
    final db = await database;

    return await db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  // Menghapus catatan.
  Future<int> deleteNote(int id) async {
    final db = await database;

    return await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Menutup koneksi database.
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
