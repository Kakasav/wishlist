import 'package:flutter/material.dart';

import '../models/wishlist_model.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import 'money_text.dart';
import 'premium.dart';
import 'wishlist_image.dart';

/// Kartu wishlist dengan progress bar per barang.
class WishlistCard extends StatelessWidget {
  const WishlistCard({super.key, required this.wishlist, this.onTap, this.trailing});

  final WishlistModel wishlist;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = wishlist;
    final redup = theme.colorScheme.onSurfaceVariant;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: w.isTercapai
              ? AppTheme.gold.withValues(alpha: 0.6)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: WishlistImage(foto: w.foto),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            w.namaBarang,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        StatusChip(wishlist: w),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: MoneyText(
                            w.danaTerkumpul,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        Text(' / ', style: theme.textTheme.bodySmall?.copyWith(color: redup)),
                        Flexible(
                          child: MoneyText(
                            w.hargaTarget,
                            alwaysVisible: true,
                            style: theme.textTheme.bodySmall?.copyWith(color: redup),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ProgressHalus(value: w.progress, emas: w.isTercapai),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          Fmt.persen(w.progressPersen),
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: w.isTercapai ? AppTheme.gold : theme.colorScheme.primary,
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.event_rounded, size: 14, color: redup),
                        const SizedBox(width: 4),
                        Text(
                          w.isTercapai ? Fmt.tanggal(w.tanggalTarget) : Fmt.sisaHari(w.sisaHari),
                          style: theme.textTheme.labelMedium?.copyWith(color: redup),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.wishlist});

  final WishlistModel wishlist;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (wishlist.isFromMlScan)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Tooltip(
              message: 'Dibuat dari scan',
              child: Icon(Icons.document_scanner_outlined, size: 16, color: AppTheme.mlScan),
            ),
          ),
        if (wishlist.isTercapai)
          const GoldBadge('Tercapai')
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Berjalan',
              style: TextStyle(color: scheme.primary, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}
