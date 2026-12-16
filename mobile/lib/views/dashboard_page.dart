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
import '../widgets/premium.dart';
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

    return Scaffold(
      body: RefreshIndicator(
        color: AppTheme.emerald,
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
    final controller = Get.find<WishlistController>();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        _Header(data: data),
        MaxWidth(
          maxWidth: 720,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (controller.dashboardError.value != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MaterialBanner(
                      content: Text(controller.dashboardError.value!),
                      leading: const Icon(Icons.wifi_off),
                      actions: [
                        TextButton(
                            onPressed: controller.fetchDashboard,
                            child: const Text('Coba Lagi')),
                      ],
                    ),
                  ),
                _KpiGrid(data: data),
                const SizedBox(height: 24),
                const SectionTitle('Menu Cepat'),
                const _QuickMenu(),
                const SizedBox(height: 20),
                SectionTitle('Wishlist Prioritas',
                    actionLabel: 'Lihat semua', onAction: onLihatSemua),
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
                      padding: const EdgeInsets.only(bottom: 10),
                      child: WishlistCard(
                        wishlist: w,
                        onTap: () => Get.toNamed(AppRoutes.wishlistDetail,
                            arguments: w.id),
                      ),
                    ),
                if (data.riwayatTerbaru.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const SectionTitle('Riwayat Terbaru'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          for (var i = 0;
                              i < data.riwayatTerbaru.length;
                              i++) ...[
                            if (i > 0) const Divider(height: 1, indent: 64),
                            _RiwayatTile(saving: data.riwayatTerbaru[i]),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Header gradasi zamrud: sapaan, tombol sembunyikan saldo, dan kartu saldo.
class _Header extends StatelessWidget {
  const _Header({required this.data});

  final DashboardModel data;

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final text = Theme.of(context).textTheme;
    final atas = MediaQuery.paddingOf(context).top;

    return PremiumHeader(
      padding: EdgeInsets.fromLTRB(20, atas + 16, 20, 24),
      child: MaxWidth(
        maxWidth: 720,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const LogoEmas(ukuran: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(
                    () => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${auth.user.value?.name.split(' ').first ?? 'Penabung'} 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleLarge?.copyWith(
                              color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Ayo lanjutkan menabung!',
                          style:
                              text.bodySmall?.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
                Obx(
                  () => IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      foregroundColor: AppTheme.goldSoft,
                    ),
                    tooltip: auth.hideBalance.value
                        ? 'Tampilkan saldo'
                        : 'Sembunyikan saldo',
                    icon: Icon(
                      auth.hideBalance.value
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: auth.toggleHideBalance,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _SaldoCard(data: data),
          ],
        ),
      ),
    );
  }
}

/// Kartu saldo bergaya kartu bank premium.
class _SaldoCard extends StatelessWidget {
  const _SaldoCard({required this.data});

  final DashboardModel data;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E3B31), AppTheme.emeraldDeep],
        ),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'TOTAL TABUNGAN',
                style: text.labelMedium?.copyWith(
                  color: AppTheme.goldSoft,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              const GoldBadge('Wishlist', icon: Icons.auto_awesome),
            ],
          ),
          const SizedBox(height: 10),
          MoneyText(
            data.totalTerkumpul,
            style: text.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('dari target ',
                  style: text.bodySmall?.copyWith(color: Colors.white60)),
              Flexible(
                child: MoneyText(
                  data.totalTarget,
                  alwaysVisible: true,
                  style: text.bodySmall?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text('Progres global',
                  style: text.bodySmall?.copyWith(color: Colors.white70)),
              const Spacer(),
              Text(
                Fmt.persen(data.progressGlobal),
                style: text.titleSmall?.copyWith(
                    color: AppTheme.goldSoft, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ProgressHalus(
            value: data.progress,
            tinggi: 10,
            emas: true,
            latar: Colors.white.withValues(alpha: 0.12),
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.data});

  final DashboardModel data;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context)
        .textTheme
        .titleSmall
        ?.copyWith(fontWeight: FontWeight.w800);
    final tiles = [
      _KpiTile(
        label: 'Total Target',
        icon: Icons.flag_rounded,
        warna: AppTheme.emerald,
        child: MoneyText(data.totalTarget, alwaysVisible: true, style: style),
      ),
      _KpiTile(
        label: 'Sisa Dibutuhkan',
        icon: Icons.hourglass_bottom_rounded,
        warna: const Color(0xFFB45309),
        child: MoneyText(data.sisaDana, alwaysVisible: true, style: style),
      ),
      _KpiTile(
        label: 'Berjalan',
        icon: Icons.trending_up_rounded,
        warna: const Color(0xFF2563EB),
        child: Text('${data.jumlahBerjalan} barang', style: style),
      ),
      _KpiTile(
        label: 'Tercapai',
        icon: Icons.emoji_events_rounded,
        warna: AppTheme.gold,
        child: Text('${data.jumlahTercapai} barang', style: style),
      ),
    ];

    // HP: 2 kolom; layar lebar: 4 kolom sejajar.
    return LayoutBuilder(builder: (context, c) {
      final kolom = c.maxWidth >= 600 ? 4 : 2;
      final lebar = (c.maxWidth - (kolom - 1) * 12) / kolom;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [for (final t in tiles) SizedBox(width: lebar, child: t)],
      );
    });
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.icon,
    required this.warna,
    required this.child,
  });

  final String label;
  final IconData icon;
  final Color warna;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: warna.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: warna),
            ),
            const SizedBox(height: 10),
            Text(label,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 2),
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
    final theme = Theme.of(context);
    final items = <(IconData, String, VoidCallback)>[
      (
        Icons.add_shopping_cart_rounded,
        'Tambah\nWishlist',
        () => Get.toNamed(AppRoutes.wishlistForm)
      ),
      (Icons.savings_rounded, 'Catat\nSetoran', showPilihWishlistLaluSetor),
      (
        Icons.qr_code_scanner_rounded,
        'Scan Label\nHarga',
        () => Get.toNamed(AppRoutes.scan, arguments: ScanMode.labelHarga)
      ),
      (
        Icons.receipt_long_rounded,
        'Scan Bukti\nTransfer',
        () => Get.toNamed(AppRoutes.scan, arguments: ScanMode.strukTransfer)
      ),
      (
        Icons.sticky_note_2_rounded,
        'Catatan\nHarga',
        () => Get.toNamed(AppRoutes.notes)
      ),
      (
        Icons.notifications_active_rounded,
        'Pengingat\nMenabung',
        () => Get.toNamed(AppRoutes.reminders)
      ),
    ];

    // Lebar kotak dibatasi agar tidak membesar di layar lebar (laptop/tablet):
    // HP tetap 3 kolom, layar lebar otomatis menjadi lebih banyak kolom.
    return GridView.extent(
      maxCrossAxisExtent: 160,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.0,
      children: [
        for (final (icon, label, onTap) in items)
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppTheme.gradienHeader,
                      border: Border.all(
                          color: AppTheme.gold.withValues(alpha: 0.6),
                          width: 1.5),
                    ),
                    child: Icon(icon, color: AppTheme.goldSoft, size: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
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
      onTap: () =>
          Get.toNamed(AppRoutes.wishlistDetail, arguments: saving.wishlistId),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
            saving.isSetor
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            color: color,
            size: 18),
      ),
      title: Text(saving.namaBarang ?? '-',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(Fmt.tanggalJam(saving.tanggal)),
      trailing: SizedBox(
        width: 120,
        child: Align(
          alignment: Alignment.centerRight,
          child: MoneyText(
            saving.isSetor ? saving.nominal : -saving.nominal,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
