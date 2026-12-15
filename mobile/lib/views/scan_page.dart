
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/scan_controller.dart';
import '../controllers/wishlist_controller.dart';
import '../models/wishlist_model.dart';
import '../routes/app_routes.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  late final ScanController scanController;
  late final WishlistController wishlistController;

  ScanMode? selectedMode;

  final namaController = TextEditingController();
  final hargaController = TextEditingController();
  final nominalController = TextEditingController();

  List<WishlistModel> activeWishlists = [];
  int? selectedWishlistId;
  bool loadingWishlists = false;

  @override
  void initState() {
    super.initState();

    scanController = Get.put(ScanController());
    wishlistController = Get.find<WishlistController>();
  }

  @override
  void dispose() {
    namaController.dispose();
    hargaController.dispose();
    nominalController.dispose();
    Get.delete<ScanController>();
    super.dispose();
  }

  Future<void> _pilihMode(ScanMode mode) async {
    setState(() {
      selectedMode = mode;
      activeWishlists = [];
      selectedWishlistId = null;
    });

    scanController.resetScan();

    namaController.clear();
    hargaController.clear();
    nominalController.clear();

    if (mode == ScanMode.strukTransfer) {
      await _muatWishlist();
    }
  }

  Future<void> _muatWishlist() async {
    setState(() => loadingWishlists = true);

    try {
      final result = await wishlistController.getActiveWishlists();

      if (!mounted) return;

      setState(() {
        activeWishlists = result;
        loadingWishlists = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loadingWishlists = false);

      Get.snackbar(
        'Gagal',
        'Tidak dapat memuat daftar wishlist: $e',
      );
    }
  }

  int? _ambilNominal(String teks) {
    final polaRupiah = RegExp(
      r'rp\.?\s*([0-9][0-9.,]*)',
      caseSensitive: false,
    );

    final hasilRupiah = polaRupiah.allMatches(teks).toList();

    String? angka;

    if (hasilRupiah.isNotEmpty) {
      angka = hasilRupiah.last.group(1);
    } else {
      final angkaLain = RegExp(r'\d[\d.,]*')
          .allMatches(teks)
          .map((e) => e.group(0)!)
          .where((e) => e.replaceAll(RegExp(r'\D'), '').length >= 4)
          .toList();

      if (angkaLain.isNotEmpty) {
        angka = angkaLain.last;
      }
    }

    if (angka == null) return null;

    final bersih = angka.replaceAll(RegExp(r'\D'), '');

    return int.tryParse(bersih);
  }

  void _gunakanHasilScan() {
    final teks = scanController.hasilTeks.value;

    if (selectedMode == ScanMode.labelHarga) {
      final baris = teks
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final nama = baris.firstWhere(
        (e) => !RegExp(
          r'rp\.?\s*[\d.,]+',
          caseSensitive: false,
        ).hasMatch(e),
        orElse: () => '',
      );

      final harga = _ambilNominal(teks);

      if (nama.isNotEmpty) {
        namaController.text = nama;
      }

      if (harga != null) {
        hargaController.text = harga.toString();
      }
    } else {
      final nominal = _ambilNominal(teks);

      if (nominal != null) {
        nominalController.text = nominal.toString();
      }
    }

    Get.snackbar(
      'Hasil Scan',
      'Periksa kembali data yang berhasil dibaca.',
    );
  }

  Future<void> _simpanWishlist() async {
    final nama = namaController.text.trim();
    final harga = int.tryParse(
      hargaController.text.replaceAll(RegExp(r'\D'), ''),
    );

    if (nama.isEmpty || harga == null || harga <= 0) {
      Get.snackbar(
        'Perhatian',
        'Nama barang dan harga harus diisi dengan benar.',
      );
      return;
    }

    final hasil = await wishlistController.createWishlistFromScan(
      namaBarang: nama,
      hargaTarget: harga,
      fotoPath: scanController.gambar.value?.path,
    );

    if (hasil != null) {
      Get.snackbar(
        'Berhasil',
        'Wishlist berhasil dibuat dari hasil Scan.',
      );

      scanController.resetScan();
      namaController.clear();
      hargaController.clear();
    }
  }

  Future<void> _simpanSetoran() async {
    final nominal = int.tryParse(
      nominalController.text.replaceAll(RegExp(r'\D'), ''),
    );

    if (selectedWishlistId == null ||
        nominal == null ||
        nominal <= 0) {
      Get.snackbar(
        'Perhatian',
        'Pilih wishlist dan masukkan nominal transfer yang benar.',
      );
      return;
    }

    final hasil = await wishlistController.addSavingFromScan(
      wishlistId: selectedWishlistId!,
      nominal: nominal,
    );

    if (hasil != null) {
      Get.snackbar(
        'Berhasil',
        'Setoran berhasil dicatat dari hasil Scan.',
      );

      scanController.resetScan();
      nominalController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan ML Kit'),
        centerTitle: true,
      ),
      body: selectedMode == null
          ? _buildPilihanMode()
          : _buildScanForm(),
    );
  }

  Widget _buildPilihanMode() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(
          Icons.document_scanner_outlined,
          size: 76,
          color: Colors.blue,
        ),
        const SizedBox(height: 16),
        const Text(
          'Pilih Jenis Scan',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Gunakan Google ML Kit untuk membaca teks dari gambar.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              child: Icon(Icons.sell_outlined),
            ),
            title: const Text(
              'Scan Label Harga',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              'Baca nama barang dan harga untuk membuat wishlist.',
            ),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _pilihMode(ScanMode.labelHarga),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              child: Icon(Icons.receipt_long_outlined),
            ),
            title: const Text(
              'Scan Struk Transfer',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              'Baca nominal transfer untuk mencatat setoran tabungan.',
            ),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _pilihMode(ScanMode.strukTransfer),
          ),
        ),
      ],
    );
  }

  Widget _buildScanForm() {
    return Obx(() {
      final gambar = scanController.gambar.value;
      final teks = scanController.hasilTeks.value;
      final loading = scanController.isLoading.value;
      final error = scanController.errorMessage.value;

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          OutlinedButton.icon(
            onPressed: () => setState(() => selectedMode = null),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Kembali ke Pilihan Scan'),
          ),
          const SizedBox(height: 16),
          Text(
            selectedMode == ScanMode.labelHarga
                ? 'Scan Label Harga'
                : 'Scan Struk Transfer',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: loading
                      ? null
                      : scanController.pilihKamera,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Kamera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: loading
                      ? null
                      : scanController.pilihGaleri,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galeri'),
                ),
              ),
            ],
          ),
          if (gambar != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Gambar dipilih'),
                subtitle: Text(gambar.name),
                trailing: IconButton(
                  onPressed: scanController.resetScan,
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ],
          if (loading) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            const Text(
              'Sedang membaca teks...',
              textAlign: TextAlign.center,
            ),
          ],
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          if (teks.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Hasil Pembacaan OCR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(teks),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _gunakanHasilScan,
              icon: const Icon(Icons.edit_note),
              label: const Text('Gunakan Hasil Scan'),
            ),
          ],
          if (gambar != null && !loading) ...[
            const Divider(height: 32),
            if (selectedMode == ScanMode.labelHarga)
              _buildFormWishlist()
            else
              _buildFormSetoran(),
          ],
        ],
      );
    });
  }

  Widget _buildFormWishlist() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Konfirmasi Data Wishlist',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: namaController,
          decoration: const InputDecoration(
            labelText: 'Nama Barang',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: hargaController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Harga Target (Rp)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _simpanWishlist,
          icon: const Icon(Icons.save),
          label: const Text('Simpan Wishlist'),
        ),
      ],
    );
  }

  Widget _buildFormSetoran() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Konfirmasi Data Setoran',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 12),
        if (loadingWishlists)
          const Center(child: CircularProgressIndicator())
        else if (activeWishlists.isEmpty)
          const Text('Belum ada wishlist yang berjalan.')
        else
          DropdownButtonFormField<int>(
            value: selectedWishlistId,
            decoration: const InputDecoration(
              labelText: 'Pilih Wishlist',
              border: OutlineInputBorder(),
            ),
            items: activeWishlists.map((item) {
              return DropdownMenuItem<int>(
                value: item.id,
                child: Text(item.namaBarang),
              );
            }).toList(),
            onChanged: (value) {
              setState(() => selectedWishlistId = value);
            },
          ),
        const SizedBox(height: 12),
        TextField(
          controller: nominalController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Nominal Transfer (Rp)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: loadingWishlists || activeWishlists.isEmpty
              ? null
              : _simpanSetoran,
          icon: const Icon(Icons.savings),
          label: const Text('Catat Setoran'),
        ),
      ],
    );
  }
}
