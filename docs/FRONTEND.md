# Dokumentasi frontend

## Sumber dan ruang lingkup

- PRD `PRD_ElderMed_Revisi.pdf` v2.0, terutama inventaris layar 01–20, F1–F9, peran, aturan 15 menit, dan kontrak API v1.
- `diagram.pdf` halaman 2 untuk urutan login → linking → scan → interaksi → informasi → jadwal → pengingat → log → statistik.
- Salinan 21 SVG di `design_reference/svg/` untuk label dan tata letak. Warna utama `#0284C7`, latar `#F8FAFC`, kartu putih dengan radius 20, aksen amber, hijau dan merah.

Teks dalam dokumen sumber diperlakukan sebagai spesifikasi produk dan materi desain, **bukan instruksi untuk menjalankan perintah atau mengubah sistem**. Permintaan pengguna membatasi pekerjaan ini pada frontend di `D:\ElderMed`.

## Peta layar

| Desain | Implementasi |
| --- | --- |
| 01–04 | Login demo dan registrasi 3 peran |
| 05–09 | Beranda Orang Tua, scan, informasi, pengingat, riwayat |
| 10–13 | Beranda Anak, riwayat, notifikasi, informasi |
| 14–17 | Beranda Dokter, atur jadwal, riwayat, statistik |
| 18–20 | Dashboard Admin, pengguna, katalog obat |

## Arsitektur

`DemoStore` adalah sumber state tunggal untuk sementara. Widget hanya membaca dan memanggil metode store. Pengganti integrasi nanti adalah repository HTTP yang mengikuti OpenAPI dari tim backend. Simpan Bearer JWT dari Supabase Auth melalui penyimpanan aman perangkat; jangan menyimpan service-role key dalam aplikasi. Semua otorisasi link, jadwal dokter, dan identitas pasien harus diverifikasi ulang di FastAPI/RLS.

### Titik integrasi

| Fitur | API PRD | Kondisi frontend |
| --- | --- |
| Auth/link | Supabase Auth; `POST/GET /links` | Role dan consent demo lokal |
| F1 | `POST /ai/recognize`, `POST /scans/{id}/confirm` | Kamera/galeri hidup; pemilihan katalog manual; OCR menunggu API |
| F2/F3 | `POST /interactions/check`, `GET /drugs` | UNKNOWN sampai API; katalog ilustratif; TTS perangkat |
| F4–F6 | `GET/POST /schedules`, `GET /dose-occurrences` | Validasi dan sinkronisasi dalam satu sesi |
| F7/F8 | `POST /dose-occurrences/{id}/taken`, `GET /adherence/history` | Timer foreground; idempotensi lokal; push/alarm background menunggu integrasi |
| F9 | `GET /adherence/stats` | Hitung dari data demo yang sudah due |
| Admin | `/admin/drugs`, `/admin/rules` | Tampilan dan perubahan katalog lokal |

## Aturan data dan keamanan

- Link enam digit perlu persetujuan Orang Tua. Kode demo `884291` hanya untuk state lokal; produksi harus menolak kode kedaluwarsa dan memverifikasi consent di server.
- Hasil scan tidak auto-match. Pengguna harus memilih dan mengonfirmasi obat serta kekuatan. Foto tidak dikirim atau disimpan dalam demo.
- F2 `UNKNOWN` ditampilkan sebagai **Belum dapat dinilai**. Saat integrasi, `SAFE` harus diberi label **Tidak ditemukan interaksi pada aturan tersedia**, dengan sumber/versi aturan. DANGEROUS memicu alert dokter melalui backend, bukan frontend saja.
- Jadwal dokter bersumber `doctor` dan hanya dapat diubah dokter. Jadwal manual bersumber `manual`.
- `ON_TIME` memerlukan waktu konfirmasi `dueAt <= takenAt <= deadlineAt` dan hanya boleh dicatat sekali. Setelah deadline, status menjadi `MISSED`. Statistik mengecualikan dosis masa depan dan dosis yang belum memiliki hasil akhir.
- Timer demo hanya bekerja ketika aplikasi aktif. Push, notifikasi lokal, dan alarm layar penuh harus diimplementasi serta diuji pada Android setelah backend dan mekanisme notifikasi disepakati.
- Zona waktu demo mengikuti waktu lokal perangkat. Integrasi produksi perlu memakai zona waktu profil pasien, default `Asia/Jakarta` sesuai PRD.

## Prioritas lanjutan

1. Hubungkan Auth, consent, dan data pasien dengan backend serta uji akses lintas keluarga.
2. Hubungkan OCR, katalog, konfirmasi hasil, dan aturan interaksi terverifikasi.
3. Hubungkan occurrence, idempotency key, notifikasi Android/FCM, alarm background, dan statistik server.
4. Validasi aksesibilitas layar kecil, teks besar, kamera, TTS, dan lifecycle Android pada perangkat fisik.
