import 'package:flutter/material.dart';

import '../models/wishlist_model.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import 'money_text.dart';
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
    final warna = w.isTercapai ? AppTheme.success : theme.colorScheme.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WishlistImage(foto: w.foto),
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
                            style:
                                theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusChip(wishlist: w),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: MoneyText(w.danaTerkumpul, style: theme.textTheme.bodyMedium),
                        ),
                        Text(' / ', style: theme.textTheme.bodySmall),
                        Flexible(
                          child: MoneyText(
                            w.hargaTarget,
                            alwaysVisible: true,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: w.progress,
                        minHeight: 8,
                        color: warna,
                        backgroundColor: warna.withValues(alpha: 0.15),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(Fmt.persen(w.progressPersen), style: theme.textTheme.labelMedium),
                        const Spacer(),
                        Icon(Icons.event, size: 14, color: theme.colorScheme.outline),
                        const SizedBox(width: 4),
                        Text(
                          w.isTercapai ? Fmt.tanggal(w.tanggalTarget) : Fmt.sisaHari(w.sisaHari),
                          style: theme.textTheme.labelMedium,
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
    final (label, color) =
        wishlist.isTercapai ? ('Tercapai', AppTheme.success) : ('Berjalan', scheme.primary);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (wishlist.isFromMlScan)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Tooltip(
              message: 'Dibuat dari scan ML Kit',
              child: Icon(Icons.document_scanner_outlined, size: 16, color: AppTheme.mlScan),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
