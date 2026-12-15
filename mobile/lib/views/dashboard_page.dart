import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/wishlist_controller.dart';
import '../models/dashboard_model.dart';
import '../models/savings_model.dart';
import '../routes/app_routes.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/money_text.dart';
import '../widgets/savings_sheet.dart';
import '../widgets/state_views.dart';
import '../widgets/wishlist_card.dart';

/// Dashboard ringkasan finansial: KPI tabungan, menu cepat, wishlist prioritas, riwayat terbaru.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, this.onLihatSemua});

  final VoidCallback? onLihatSemua;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<WishlistController>();
    final auth = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Halo, ${auth.user.value?.name.split(' ').first ?? 'Penabung'} 👋'),
              Text('Ayo lanjutkan menabung!', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: auth.hideBalance.value ? 'Tampilkan saldo' : 'Sembunyikan saldo',
              icon: Icon(
                auth.hideBalance.value ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              ),
              onPressed: auth.toggleHideBalance,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.fetchDashboard,
        child: Obx(() {
          final data = controller.dashboard.value;

          // 1. Loading (hanya saat belum ada data sama sekali)
          if (controller.isDashboardLoading.value && data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          // 2. Error + tombol Coba Lagi
          if (controller.dashboardError.value != null && data == null) {
            return ScrollableFill(
              child: ErrorView(
                message: controller.dashboardError.value!,
                onRetry: controller.fetchDashboard,
              ),
            );
          }
          // 3 & 4. Kosong / data tersedia
          return _DashboardContent(
              data: data ?? const DashboardModel(), onLihatSemua: onLihatSemua);
        }),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data, this.onLihatSemua});

  final DashboardModel data;
  final VoidCallback? onLihatSemua;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = Get.find<WishlistController>();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (controller.dashboardError.value != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MaterialBanner(
              content: Text(controller.dashboardError.value!),
              leading: const Icon(Icons.wifi_off),
              actions: [
                TextButton(onPressed: controller.fetchDashboard, child: const Text('Coba Lagi')),
              ],
            ),
          ),
        _TotalCard(data: data),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                label: 'Total Target',
                icon: Icons.flag_outlined,
                child: MoneyText(data.totalTarget,
                    alwaysVisible: true, style: theme.textTheme.titleSmall),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiTile(
                label: 'Sisa Dibutuhkan',
                icon: Icons.hourglass_bottom,
                child: MoneyText(data.sisaDana,
                    alwaysVisible: true, style: theme.textTheme.titleSmall),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                label: 'Berjalan',
                icon: Icons.directions_run,
                child: Text('${data.jumlahBerjalan} barang', style: theme.textTheme.titleSmall),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiTile(
                label: 'Tercapai',
                icon: Icons.emoji_events_outlined,
                child: Text('${data.jumlahTercapai} barang', style: theme.textTheme.titleSmall),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Menu Cepat', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        const _QuickMenu(),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: Text('Wishlist Prioritas', style: theme.textTheme.titleMedium)),
            TextButton(onPressed: onLihatSemua, child: const Text('Lihat semua')),
          ],
        ),
        if (data.prioritas.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: EmptyView(
                message: data.jumlahWishlist == 0
                    ? 'Belum ada wishlist. Yuk tentukan barang incaranmu!'
                    : 'Semua wishlist sudah tercapai. Hebat!',
                icon: Icons.card_giftcard,
                actionLabel: 'Tambah Wishlist',
                onAction: () => Get.toNamed(AppRoutes.wishlistForm),
              ),
            ),
          )
        else
          for (final w in data.prioritas)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: WishlistCard(
                wishlist: w,
                onTap: () => Get.toNamed(AppRoutes.wishlistDetail, arguments: w.id),
              ),
            ),
        if (data.riwayatTerbaru.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Riwayat Terbaru', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final s in data.riwayatTerbaru) _RiwayatTile(saving: s),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.data});

  final DashboardModel data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      color: scheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Tabungan Terkumpul',
                style: text.bodyMedium?.copyWith(color: scheme.onPrimary)),
            const SizedBox(height: 6),
            MoneyText(
              data.totalTerkumpul,
              style: text.headlineMedium
                  ?.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Progres global', style: text.bodySmall?.copyWith(color: scheme.onPrimary)),
                const Spacer(),
                Text(
                  Fmt.persen(data.progressGlobal),
                  style: text.titleSmall
                      ?.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: data.progress,
                minHeight: 10,
                color: scheme.onPrimary,
                backgroundColor: scheme.onPrimary.withValues(alpha: 0.25),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.icon, required this.child});

  final String label;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(label, style: theme.textTheme.labelMedium)),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _QuickMenu extends StatelessWidget {
  const _QuickMenu();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, VoidCallback)>[
      (Icons.add_shopping_cart, 'Tambah\nWishlist', () => Get.toNamed(AppRoutes.wishlistForm)),
      (Icons.savings_outlined, 'Catat\nSetoran', showPilihWishlistLaluSetor),
      (
        Icons.qr_code_scanner,
        'Scan Label\nHarga',
        () => Get.toNamed(AppRoutes.scan, arguments: ScanMode.labelHarga)
      ),
      (
        Icons.receipt_long,
        'Scan Struk\nTransfer',
        () => Get.toNamed(AppRoutes.scan, arguments: ScanMode.strukTransfer)
      ),
      (Icons.sticky_note_2_outlined, 'Catatan\nLokal', () => Get.toNamed(AppRoutes.notes)),
      (
        Icons.notifications_active_outlined,
        'Pengingat\nMenabung',
        () => Get.toNamed(AppRoutes.reminders)
      ),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.15,
      children: [
        for (final (icon, label, onTap) in items)
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RiwayatTile extends StatelessWidget {
  const _RiwayatTile({required this.saving});

  final SavingsModel saving;

  @override
  Widget build(BuildContext context) {
    final color = saving.isSetor ? AppTheme.success : AppTheme.danger;
    return ListTile(
      dense: true,
      onTap: () => Get.toNamed(AppRoutes.wishlistDetail, arguments: saving.wishlistId),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(saving.isSetor ? Icons.south_west : Icons.north_east, color: color, size: 18),
      ),
      title: Text(saving.namaBarang ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(Fmt.tanggalJam(saving.tanggal)),
      trailing: SizedBox(
        width: 120,
        child: Align(
          alignment: Alignment.centerRight,
          child: MoneyText(
            saving.isSetor ? saving.nominal : -saving.nominal,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
