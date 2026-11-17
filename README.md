# ElderMed — frontend Flutter

Frontend Android sesuai **PRD ElderMed v2.0** dan 20 layar SVG desain tim. Seluruh teks antarmuka memakai Bahasa Indonesia. Proyek ini sengaja memakai **data demo lokal**; autentikasi, OCR, aturan interaksi klinis, sinkronisasi, push, dan alarm latar belakang memerlukan backend/perangkat yang belum tersedia.

## Menjalankan

1. Pasang Flutter SDK >= 3.41 (Dart >= 3.11), Android SDK, dan emulator/perangkat Android API 24+.
2. Dari folder ini jalankan `flutter create . --platforms android` untuk menghasilkan folder platform Android. Perintah ini tidak mengubah `lib/` dan `pubspec.yaml` yang sudah ada.
3. Jalankan `flutter pub get`, lalu `flutter run`.
4. Untuk pemeriksaan: `flutter analyze` dan `flutter test`.

Versi `image_picker` dan `flutter_tts` pada `pubspec.yaml` diperiksa terhadap pub.dev pada 16 November 2026. Jika build Android meminta konfigurasi TTS, tambahkan deklarasi service TTS pada `<queries>` di `android/app/src/main/AndroidManifest.xml` sesuai dokumentasi `flutter_tts`.

## Jalur demo

- Masuk demo sebagai **Orang Tua** untuk melihat kode keluarga `884-291`, jadwal, scan kemasan, informasi obat, pengingat, dan riwayat.
- **Anak** atau **Dokter** memasukkan `884291` untuk meminta hubungan. Kembali ke Orang Tua dan setujui permintaan pada beranda. Ini hanya state dalam satu sesi aplikasi.
- Scan membuka kamera/galeri, lalu pengguna memilih obat dari katalog untuk konfirmasi. OCR tidak disimulasikan sebagai hasil AI.
- Jadwal manual dapat dibuat oleh Orang Tua/Anak; Dokter dapat membuat jadwal resep. Jadwal dokter hanya dapat diubah oleh dokter.
- Pengingat menampilkan hitung mundur 15 menit untuk dosis yang jatuh tempo saat aplikasi aktif. Status akhir hanya **Tepat Waktu** atau **Terlewat**. Data historis demo disediakan untuk grafik.
- Admin melihat pengelolaan pengguna dan katalog demo. Perubahan hanya di memori.

## Struktur

| Lokasi | Isi |
| --- | --- |
| `lib/main.dart` | Routing, layar dan interaksi UI per peran |
| `lib/models.dart` | Model data dan enum status |
| `lib/demo_store.dart` | Repository demo, validasi, log dosis, statistik |
| `lib/theme.dart` | Token visual dari `00_Design_System.svg` dan komponen bersama |
| `docs/FRONTEND.md` | Pemetaan PRD/flow, keputusan demo, kontrak integrasi |
| `design_reference/svg/` | Salinan 20 mockup layar dan sistem desain dari paket tim |
| `test/demo_store_test.dart` | Pengujian aturan dosis dan statistik |

## Batasan penting

Status **Tidak ditemukan interaksi** hanya boleh tampil dari aturan backend terverifikasi; tidak pernah ditafsirkan sebagai jaminan aman. Selama service F2 belum terhubung, hasil scan menunjukkan **Belum dapat dinilai**. Contoh obat dan dosis adalah data ilustratif, bukan saran medis. Jangan memasukkan service-role key Supabase ke aplikasi Flutter.
