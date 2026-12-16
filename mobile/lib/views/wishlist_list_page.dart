
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';
import '../routes/app_routes.dart';
import '../widgets/state_views.dart';
import '../widgets/wishlist_card.dart';

/// Daftar Wishlist dengan filter status, pencarian, dan pull-to-refresh.
class WishlistListPage extends StatefulWidget {
  const WishlistListPage({super.key});

  @override
  State<WishlistListPage> createState() => _WishlistListPageState();
}

class _WishlistListPageState extends State<WishlistListPage> {
  final _controller = Get.find<WishlistController>();
  final _searchC = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  void _tutupPencarian() {
    _searchC.clear();
    _controller.searchQuery.value = '';
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchC,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Cari nama barang...',
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: (v) => _controller.searchQuery.value = v,
              )
            : const Text('Daftar Wishlist'),
        actions: [
          // Tombol Scan Google ML Kit.
          IconButton(
            tooltip: 'Scan Label Harga',
            icon: const Icon(Icons.document_scanner_outlined),
            onPressed: () => Get.toNamed(AppRoutes.scan, arguments: ScanMode.labelHarga),
          ),

          // Tombol pencarian.
          IconButton(
            tooltip: _searching ? 'Tutup pencarian' : 'Cari',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: _searching
                ? _tutupPencarian
                : () => setState(() => _searching = true),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: SizedBox(
            height: 52,
            child: Obx(
              () => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                children: [
                  for (final f in WishlistFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f.label),
                        selected: _controller.filter.value == f,
                        onSelected: (_) => _controller.changeFilter(f),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _controller.refreshAll,
        child: Obx(() {
          final items = _controller.wishlists;

          if (_controller.isLoading.value && items.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (_controller.errorMessage.value != null) {
            return ScrollableFill(
              child: ErrorView(
                message: _controller.errorMessage.value!,
                onRetry: _controller.fetchWishlists,
              ),
            );
          }

          if (items.isEmpty) {
            final adaFilter =
                _controller.filter.value != WishlistFilter.semua ||
                _controller.searchQuery.value.isNotEmpty;

            return ScrollableFill(
              child: EmptyView(
                message: adaFilter
                    ? 'Tidak ada wishlist yang cocok dengan filter.'
                    : 'Belum ada wishlist.\nTambahkan barang incaran pertamamu!',
                icon: Icons.card_giftcard,
                actionLabel: adaFilter ? null : 'Tambah Wishlist',
                onAction: adaFilter
                    ? null
                    : () => Get.toNamed(AppRoutes.wishlistForm),
              ),
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final w = items[index];

              return WishlistCard(
                wishlist: w,
                onTap: () => Get.toNamed(
                  AppRoutes.wishlistDetail,
                  arguments: w.id,
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
