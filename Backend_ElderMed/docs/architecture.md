# Arsitektur integrasi ElderMed

**Rancangan hasil Phase 0 · 23 November 2026.** Arsitektur berikut menjelaskan tempat aturan domain harus dijalankan saat mock Flutter diganti. Rujukan perilaku aktual tersedia di [audit frontend](frontend_contract_analysis.md) dan kontrak tiap operasi di [matriks API](api_contract.md).

## Batas sistem

| Komponen | Kondisi pada snapshot | Tanggung jawab dalam rancangan |
|---|---|---|
| Flutter dan Riverpod | GoRouter memilih shell per role. Sembilan provider membangun mock. Controller menggabungkan hasil beberapa repository. | Adapter per interface memakai satu klien HTTP dan sesi SDK. Proyeksikan DTO ke model Dart. Kamera, TTS, tampilan kalender dan countdown berada di perangkat. |
| Identitas | Profil, password demo dan currentUser berada di memori. | Supabase Auth mengelola kredensial, verifikasi dan sesi. FastAPI memvalidasi JWT, mencari profil dan memeriksa izin pada objek. Secret server hanya ada pada lingkungan layanan. |
| API domain | Starter AI mempunyai aplikasi FastAPI tersendiri dengan format respons prototipe. | Modular monolith dengan router berversi, validasi input/output, layanan domain dan akses data. Satu jalur otorisasi dan envelope untuk adapter Flutter. |
| Penyimpanan | Seed Flutter dan SQLite pengetahuan pada starter adalah dua sumber berbeda. | Supabase PostgreSQL untuk data aplikasi, Storage privat bila foto perlu disimpan. Kebijakan retensi foto/OCR, akses, penghapusan dan pemulihan perlu diputuskan. |
| OCR dan katalog | EasyOCR lazy-load, pencarian nama/alias dan produk didukung kode starter. | Adapter Python memanggil pipeline yang ada dan memetakan kandidat ke *produk* master. Periksa mutu, jumlah kemasan, provenance, tipe JSON native dan status konfirmasi sebelum publikasi hasil. |
| Worker dan notifikasi | Timer widget dan controller membuat kejadian serta notifikasi secara lokal. | Proses terjadwal persisten membentuk occurrence dan memfinalkan deadline walau app ditutup. Mutasi domain merekam kejadian untuk pengiriman yang dapat dicoba ulang. Inbox tetap dapat dibaca terpisah dari status push. |

## Modul dan ketergantungan

| Modul | Membaca | Bertanggung jawab atas |
|---|---|---|
| Auth, profil dan RS mitra | Identitas Auth, data RS publik untuk pendaftaran | Profil empat role, data STR/SIP, status verifikasi terkontrol admin, relasi pengguna dan kredensial. |
| Tautan dan consent | Profil pasien/aktor dan token yang masih berlaku | Penukaran token sekali pakai, permintaan tautan, transisi keputusan pasien. Status ACTIVE menjadi input otorisasi modul pasien lainnya. |
| Katalog dan aturan | Obat master, pasangan bahan/produk, sumber dan status peninjauan | Katalog terhidrasi untuk UI, pengelolaan versi dan pemeriksaan interaksi pada cakupan bukti yang tersedia. |
| Scan dan konfirmasi | Izin pasien, gambar tervalidasi, hasil OCR dan katalog | Event scan per aktor/pasien, kandidat, kualitas, satu paket, hasil konfirmasi. Pemeriksaan interaksi menjadi langkah tersendiri agar jalur manual bisa memakainya juga. |
| Resep, jadwal dan dosis | Hak pasien/delegasi, verifikasi dokter, obat, zona waktu pasien | Jadwal MANUAL/DOCTOR dan slot lokal, versi resep, proyeksi occurrence serta transisi DUE → ON_TIME/MISSED. |
| Kepatuhan | Occurrence pasien yang diizinkan | Riwayat berurutan dengan atribut tampilan dan agregat berdasarkan waktu pasien. Gunakan sumber occurrence yang sama untuk numerator dan denominator. |
| Notifikasi dan audit | Mutasi domain, identitas tervalidasi, relasi aktif | Pesan untuk penerima yang berhak, status baca individual, log append-only untuk admin. Pembacaan dashboard memakai kontrak daftar yang sudah ada. |

Entitas logis yang disebut oleh komentar model adalah `profiles, doctor_credentials, drugs, drug_interaction_rules, scan_events, patient_links, link_tokens, prescriptions, schedules, schedule_times, dose_occurrences, notifications, audit_logs`. Direktori RS memakai model `PartnerHospital`. Satu profil dokter memuat satu proyeksi kredensial. Satu pasien bisa mempunyai beberapa tautan, satu jadwal beberapa slot dan banyak occurrence. Riwayat bergantung pada identitas dan label obat yang dapat dilacak sesudah perubahan katalog. Pemisahan penyimpanan dari DTO memungkinkan response memuat nama dokter, pasien dan obat tanpa menyalin semua kolom join dari klien.

## Urutan operasi yang harus konsisten

1. **Menautkan pasien.** Server mengambil aktor dari sesi, memeriksa kode/QR, expiry dan role, lalu mengonsumsi token dan membuat/mengambil tautan dalam satu transaksi. Usulan PENDING memerlukan UI baru untuk keputusan pasien. Kueri pasien memeriksa consent aktif setiap kali, termasuk setelah pencabutan. Notifikasi persetujuan dibuat setelah status benar-benar ACTIVE.
2. **Mengonfirmasi identitas obat.** Validasi satu berkas, ukuran nyata, format terdekode dan dimensi. Hasil kandidat disimpan bersama aktor dan pasien. Hubungkan CID bahan ke produk katalog tervalidasi. Konfirmasi pilihan menyimpan ID/kekuatan yang ditampilkan saat itu. Replay identik mengembalikan hasil yang sama. Ambiguitas masuk ke konfirmasi pengguna atau fallback katalog. Untuk pemeriksaan berikutnya, server memperoleh jadwal aktif pasien agar penghilangan ID di klien tidak menghasilkan penilaian menyesatkan.
3. **Menyimpan resep atau jadwal manual.** Periksa hak terhadap source yang tersimpan dan pasien, tulis header/slot, perbarui versi serta bentuk occurrence berdasarkan weekday, tanggal aktif dan zona pasien. Pertahankan occurrence final. Identitas kejadian berulang perlu unik per jadwal, hari lokal dan slot. Mutasi menghasilkan audit dan kejadian notifikasi dengan penerima dari relasi aktif.
4. **Menutup jendela dosis.** Konfirmasi dan worker bersaing pada occurrence yang sama. Operasi atomik memilih satu hasil final. Kunci idempoten terikat ke operasi dan occurrence. Replay tidak membuat pesan kedua. Server mengembalikan status sebenarnya sehingga UI dapat membedakan hasil ON_TIME dan MISSED setelah timeout atau retry.
5. **Menyampaikan perubahan.** Catat mutasi dan kejadian pengiriman bersama-sama. Kegagalan push dapat dicoba ulang tanpa mengulang mutasi. Nilai QUEUED/SENT/DELIVERED/FAILED mengikuti bukti pengiriman, sedangkan is_read hanya berubah oleh pemilik inbox. Log audit merekam aktor, waktu, objek dan tindakan server. Redaksi berlaku untuk token, password, data identitas dan isi sensitif yang tidak dibutuhkan.

## Kompatibilitas yang perlu diuji sebelum mengganti provider

| Pemeriksaan | Hasil yang harus bisa dilihat tim |
|---|---|
| Respons backend → parser Flutter | Fixture benar-benar melewati ApiResponse dan fromJson. Verifikasi enum, tipe, nullable, array nested, field join dan zona waktu dengan contoh nilai eksplisit. |
| Identitas dan delegasi | Empat role, akun nonaktif, dokter PENDING, tautan tertunda/dicabut dan pergantian akun menghasilkan daftar/aksi sesuai hak. Pemanggilan dari URL langsung tetap memakai guard server. |
| Token dan dosis bersamaan | Penukaran serentak membuat satu hasil sah. Pengulangan konfirmasi dan persaingan dengan worker memberi satu status final, satu audit/kejadian sesuai kebijakan. Uji tepat sebelum, saat, dan sesudah batas waktu. |
| Kalender | Pergantian tengah malam pada zona pasien, weekday 1 dan 7, start/end, edit jadwal, dan bulan di luar jendela awal menghasilkan tanggal serta histori yang benar di layar. |
| Pengenalan | Gambar nyata, gambar buruk, multi-kemasan, kandidat ambigu, katalog manual, obat tanpa referensi dan konfirmasi ulang. Empat status Flutter dapat ditampilkan tanpa memalsukan confidence atau provenance. |
| Peralihan dari demo | UUID/ID server mengalir sampai tujuan, UI memakai pasien terpilih, widget tidak menduplikasi notifikasi/audit, dan status gagal/kosong terlihat berbeda. |

Fase fondasi dapat direncanakan terpisah. Kebijakan consent, identitas obat bebas, batas waktu dosis, validasi artefak OCR dan sumber aturan tetap menjadi keputusan sebelum implementasi modul terkait.
