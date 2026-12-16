import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

/// Membatasi lebar konten agar tetap rapi di layar lebar (Chrome/laptop/tablet).
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, this.maxWidth = 640, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Latar gradasi zamrud dengan ornamen lingkaran emas transparan.
class PremiumHeader extends StatelessWidget {
  const PremiumHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
    this.radiusBawah = 32,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radiusBawah;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(radiusBawah)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppTheme.gradienHeader),
        child: Stack(
          children: [
            const Positioned(right: -60, top: -50, child: _Ornamen(ukuran: 200)),
            const Positioned(left: -40, bottom: -70, child: _Ornamen(ukuran: 160)),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class _Ornamen extends StatelessWidget {
  const _Ornamen({required this.ukuran});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.18), width: 1.5),
        gradient: RadialGradient(
          colors: [AppTheme.goldSoft.withValues(alpha: 0.10), Colors.transparent],
        ),
      ),
    );
  }
}

/// Logo celengan di dalam cincin emas.
class LogoEmas extends StatelessWidget {
  const LogoEmas({super.key, this.ukuran = 84});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppTheme.gradienEmas),
      child: Container(
        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppTheme.emeraldDeep),
        child: Icon(Icons.savings_rounded, color: AppTheme.goldSoft, size: ukuran * 0.5),
      ),
    );
  }
}

/// Badge kecil berwarna emas, mis. "Tercapai".
class GoldBadge extends StatelessWidget {
  const GoldBadge(this.label, {super.key, this.icon = Icons.workspace_premium});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: AppTheme.gradienEmas,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.emeraldDeep),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.emeraldDeep,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul bagian dengan garis aksen emas dan aksi opsional di kanan.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.goldSoft, AppTheme.gold],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.titleMedium)),
          if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// Progress bar membulat; emas bila [emas] true.
class ProgressHalus extends StatelessWidget {
  const ProgressHalus({
    super.key,
    required this.value,
    this.tinggi = 8,
    this.emas = false,
    this.warna,
    this.latar,
  });

  final double value;
  final double tinggi;
  final bool emas;
  final Color? warna;
  final Color? latar;

  @override
  Widget build(BuildContext context) {
    final w = warna ?? Theme.of(context).colorScheme.primary;
    final v = value.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, c) => Container(
        height: tinggi,
        decoration: BoxDecoration(
          color: latar ?? (emas ? AppTheme.gold : w).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(tinggi),
        ),
        alignment: Alignment.centerLeft,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          width: c.maxWidth * v,
          decoration: BoxDecoration(
            gradient: emas ? AppTheme.gradienEmas : null,
            color: emas ? null : w,
            borderRadius: BorderRadius.circular(tinggi),
          ),
        ),
      ),
    );
  }
}

/// Kartu form ber-bayangan dengan bingkai emas tipis (Login & Daftar).
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.bayangan(context),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.25)),
      ),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 12),
      child: child,
    );
  }
}
