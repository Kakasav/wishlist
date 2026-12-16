import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import 'dashboard_page.dart';
import 'settings_page.dart';
import 'wishlist_list_page.dart';

/// Kerangka utama dengan navigasi bawah: Dashboard, Wishlist, Pengaturan.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardPage(onLihatSemua: () => _goTo(1)),
          const WishlistListPage(),
          const SettingsPage(),
        ],
      ),
      // Di Dashboard sudah ada "Tambah Wishlist" di Menu Cepat, jadi tombol ini hanya di tab Wishlist.
      floatingActionButton: _index != 1
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab-tambah',
              onPressed: () => Get.toNamed(AppRoutes.wishlistForm),
              icon: const Icon(Icons.add),
              label: const Text('Wishlist'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Wishlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
