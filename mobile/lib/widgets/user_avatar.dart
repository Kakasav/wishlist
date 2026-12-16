import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/user_model.dart';
import '../services/api_client.dart';
import '../utils/app_theme.dart';

/// Foto profil bulat bercincin emas; menampilkan inisial nama jika belum ada foto.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.ukuran = 72});

  final UserModel? user;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final nama = user?.name.trim() ?? '';
    final inisial = nama.isEmpty ? '?' : nama[0].toUpperCase();
    final url = Get.find<ApiClient>().fileUrl(user?.foto);

    final fallback = Center(
      child: Text(
        inisial,
        style: TextStyle(
          color: AppTheme.goldSoft,
          fontSize: ukuran * 0.4,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Container(
      width: ukuran,
      height: ukuran,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppTheme.gradienEmas),
      child: ClipOval(
        child: ColoredBox(
          color: AppTheme.emeraldDeep,
          child: url == null
              ? fallback
              : Image.network(
                  url,
                  // Di Chrome, gambar dari server XAMPP/CI4 tidak membawa header CORS; elemen <img>
                  // biasa tetap bisa menampilkannya (di Android tidak berpengaruh).
                  webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                  key: ValueKey(url),
                  fit: BoxFit.cover,
                  width: ukuran,
                  height: ukuran,
                  errorBuilder: (_, __, ___) => fallback,
                ),
        ),
      ),
    );
  }
}
