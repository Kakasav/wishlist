/// Nama-nama route aplikasi (GetX).
abstract class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const wishlistForm = '/wishlist/form';
  static const wishlistDetail = '/wishlist/detail';

  // ---- Fitur Orang 2 (Google ML Kit, Catatan Lokal, Pengingat) ----
  /// Argumen: [ScanMode] (label harga / struk transfer).
  static const scan = '/scan';

  /// Argumen: [ScanConfirmArgs] (hasil olahan ML Kit atau input manual).
  static const scanConfirm = '/scan/confirm';
  static const notes = '/notes';
  static const reminders = '/reminders';
}

/// Mode halaman scan ML Kit yang dikirim sebagai `Get.toNamed(AppRoutes.scan, arguments: ...)`.
enum ScanMode { labelHarga, strukTransfer }
