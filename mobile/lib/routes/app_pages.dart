
import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';
import '../views/home_page.dart';
import '../views/login_page.dart';
import '../views/notes_page.dart';
import '../views/reminders_page.dart';
import '../views/register_page.dart';
import '../views/scan_page.dart';
import '../views/wishlist_detail_page.dart';
import '../views/wishlist_form_page.dart';
import 'app_routes.dart';

/// Daftar halaman & binding controller.
class AppPages {
  AppPages._();

  static final routes = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterPage(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomePage(),
      binding: BindingsBuilder(
        () => Get.lazyPut(() => WishlistController()),
      ),
    ),
    GetPage(
      name: AppRoutes.wishlistForm,
      page: () => const WishlistFormPage(),
    ),
    GetPage(
      name: AppRoutes.wishlistDetail,
      page: () => const WishlistDetailPage(),
    ),

    // ---- Fitur Orang 2 ----

    // Scan Google ML Kit.
    GetPage(
      name: AppRoutes.scan,
      page: () => const ScanPage(),
    ),

    // Catatan Lokal SQLite.
    GetPage(
      name: AppRoutes.notes,
      page: () => const NotesPage(),
    ),

    // Pengingat Menabung.
    GetPage(
      name: AppRoutes.reminders,
      page: () => const RemindersPage(),
    ),
  ];
}
