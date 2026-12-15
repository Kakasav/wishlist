
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class ScanService {
  final ImagePicker _imagePicker = ImagePicker();

  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  /// Mengambil gambar dari kamera.
  Future<XFile?> ambilDariKamera() async {
    return await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
  }

  /// Mengambil gambar dari galeri.
  Future<XFile?> ambilDariGaleri() async {
    return await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
  }

  /// Membaca teks dari gambar menggunakan Google ML Kit.
  Future<String> bacaTeks(XFile gambar) async {
    final inputImage = InputImage.fromFilePath(gambar.path);

    final recognizedText = await _textRecognizer.processImage(
      inputImage,
    );

    return recognizedText.text;
  }

  /// Menutup Text Recognizer ketika tidak digunakan.
  void dispose() {
    _textRecognizer.close();
  }
}
