/// Catatan perbandingan harga yang disimpan offline di SQLite (tabel `notes`).
///
/// Beberapa catatan dengan [title] (nama barang) yang sama dibandingkan harganya
/// antar [toko] untuk menemukan toko termurah.
class NoteModel {
  final int? id;

  /// Nama barang / judul catatan.
  final String title;

  /// Catatan bebas, mis. alasan membeli atau spesifikasi.
  final String content;
  final String? toko;
  final int? harga;
  final DateTime createdAt;
  final DateTime updatedAt;

  NoteModel({
    this.id,
    required this.title,
    this.content = '',
    this.toko,
    this.harga,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Kunci pengelompokan: nama barang tanpa beda huruf besar/spasi.
  String get kunciBarang => title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  // Mengubah objek NoteModel menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'toko': toko,
      'harga': harga,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Mengubah data Map dari SQLite menjadi objek NoteModel.
  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: (map['content'] as String?) ?? '',
      toko: map['toko'] as String?,
      harga: map['harga'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Salinan dengan data baru. Toko/harga bisa dikosongkan lewat [hapusToko]/[hapusHarga].
  NoteModel copyWith({
    int? id,
    String? title,
    String? content,
    String? toko,
    int? harga,
    bool hapusToko = false,
    bool hapusHarga = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NoteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      toko: hapusToko ? null : (toko ?? this.toko),
      harga: hapusHarga ? null : (harga ?? this.harga),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
