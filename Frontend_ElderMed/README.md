# ElderMed Flutter

Aplikasi pasien, keluarga, dokter dan admin menggunakan FastAPI untuk data ElderMed dan Supabase Auth untuk sesi. Jalankan Supabase, migrasi, FastAPI dan worker dosis mengikuti [panduan backend](../Backend_ElderMed/README.md). Fitur scan memerlukan model OCR pada server.

## Menjalankan aplikasi

Dari direktori frontend, contoh PowerShell berikut menggunakan emulator Android, FastAPI lokal pada port 8000 dan port Auth proyek pengembangan 55431. Isi variabel berikut dengan **publishable key** proyek dari Supabase. Kredensial database dan kunci admin hanya digunakan di server.

```powershell
$publicKey = Read-Host 'Supabase publishable key'
flutter pub get
flutter run --dart-define=ELDERMED_API_URL=http://10.0.2.2:8000/api/v1 --dart-define=ELDERMED_SUPABASE_URL=http://10.0.2.2:55431 --dart-define=ELDERMED_SUPABASE_PUBLISHABLE_KEY=$publicKey
```

Untuk target HTTPS, ganti kedua URL dengan alamat layanan yang dapat dijangkau perangkat. API URL berakhir di `/api/v1`, sedangkan Supabase URL berisi origin proyek. Pada Flutter Web, daftarkan origin browser dalam `ELDERMED_CORS_ORIGINS` milik backend. Untuk stack uji dengan port khusus, sesuaikan port Auth.

Login mengambil profil dan role dari FastAPI. Sesi diperbarui selama aplikasi terbuka. Setelah aplikasi dimulai ulang, pengguna masuk kembali. Registrasi email bergantung pada konfigurasi konfirmasi Supabase. Setelah konfirmasi, masuk kembali. Jika aplikasi ditutup sebelum konfirmasi, isi kembali formulir pendaftaran dengan akun terverifikasi untuk menyelesaikan profil.

## Pengujian

`flutter analyze` memeriksa kode. `flutter test test/widget_test.dart` menjalankan regresi UI lama dengan provider demo. Untuk menguji provider default dan login UI melalui koneksi jaringan nyata, jalankan [uji lintas aplikasi](../Backend_ElderMed/README.md#uji-integrasi-flutter-phase-11). Perintah `flutter run --dart-define=ELDERMED_OFFLINE_DEMO=true` memilih demo offline secara eksplisit.
