import 'json_utils.dart';

class UserModel {
  final int id;
  final String name;
  final String email;

  /// Path foto profil di server (mis. `uploads/users/xxx.jpg`), null jika belum ada.
  final String? foto;

  const UserModel({required this.id, required this.name, required this.email, this.foto});

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final foto = json['foto']?.toString();
    return UserModel(
      id: asInt(json['id']),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      foto: (foto == null || foto.isEmpty) ? null : foto,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email, 'foto': foto};
}
