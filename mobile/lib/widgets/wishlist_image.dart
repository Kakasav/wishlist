import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';

/// Foto barang dari server, dengan placeholder saat kosong / gagal dimuat.
class WishlistImage extends StatelessWidget {
  const WishlistImage({
    super.key,
    required this.foto,
    this.size = 56,
    this.height,
    this.borderRadius = 12,
  });

  final String? foto;
  final double size;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final url = Get.find<WishlistController>().fotoUrl(foto);
    final placeholder = Container(
      width: size,
      height: height ?? size,
      color: scheme.primaryContainer,
      child: Icon(Icons.card_giftcard_rounded, color: scheme.onPrimaryContainer, size: 28),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: url == null
          ? placeholder
          : Image.network(
              url,
              // Di Chrome, gambar dari server XAMPP/CI4 tidak membawa header CORS; elemen <img>
              // biasa tetap bisa menampilkannya (di Android tidak berpengaruh).
              webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
              width: size,
              height: height ?? size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => placeholder,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : SizedBox(
                      width: size,
                      height: height ?? size,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
            ),
    );
  }
}
