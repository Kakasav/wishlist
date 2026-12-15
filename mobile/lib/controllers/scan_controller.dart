
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../services/scan_service.dart';

class ScanController extends GetxController {
  final ScanService _scanService = ScanService();

  final Rxn<XFile> gambar = Rxn<XFile>();
  final RxString hasilTeks = ''.obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  Future<void> pilihKamera() async {
    await _ambilGambar(dariKamera: true);
  }

  Future<void> pilihGaleri() async {
    await _ambilGambar(dariKamera: false);
  }

  Future<void> _ambilGambar({required bool dariKamera}) async {
    try {
      errorMessage.value = '';
      hasilTeks.value = '';

      final hasil = dariKamera
          ? await _scanService.ambilDariKamera()
          : await _scanService.ambilDariGaleri();

      if (hasil == null) return;

      gambar.value = hasil;
      await bacaGambar();
    } catch (e) {
      errorMessage.value = 'Gagal mengambil gambar: $e';
    }
  }

  Future<void> bacaGambar() async {
    final file = gambar.value;

    if (file == null) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';
      hasilTeks.value = await _scanService.bacaTeks(file);

      if (hasilTeks.value.trim().isEmpty) {
        errorMessage.value =
            'Teks tidak ditemukan. Coba gunakan gambar yang lebih jelas.';
      }
    } catch (e) {
      errorMessage.value = 'Gagal membaca teks gambar: $e';
    } finally {
      isLoading.value = false;
    }
  }

  void resetScan() {
    gambar.value = null;
    hasilTeks.value = '';
    errorMessage.value = '';
  }

  @override
  void onClose() {
    _scanService.dispose();
    super.onClose();
  }
}
