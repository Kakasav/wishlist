import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../utils/formatters.dart';

/// Menampilkan nominal Rupiah; otomatis menjadi "Rp ••••••" saat Sembunyikan Saldo aktif.
class MoneyText extends StatelessWidget {
  const MoneyText(this.value, {super.key, this.style, this.alwaysVisible = false});

  final num value;
  final TextStyle? style;

  /// Harga target barang tetap terlihat; yang disembunyikan hanya saldo.
  final bool alwaysVisible;

  @override
  Widget build(BuildContext context) {
    Text build(bool hidden) => Text(
          Fmt.rupiah(value, hidden: hidden),
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );

    // Obx hanya dipakai bila nominal mengikuti pengaturan Sembunyikan Saldo.
    if (alwaysVisible) return build(false);
    final auth = Get.find<AuthController>();
    return Obx(() => build(auth.hideBalance.value));
  }
}
