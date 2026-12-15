# Aturan R8 untuk build release (flutter build apk --release).
#
# google_mlkit_text_recognition mereferensikan pengenal aksara Cina/Devanagari/Jepang/Korea
# sebagai dependensi compileOnly. Aplikasi hanya memakai aksara Latin, jadi kelas-kelas
# tersebut memang tidak ikut dibundel; tanpa aturan ini R8 berhenti dengan "Missing classes".
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
