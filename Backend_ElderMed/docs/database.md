# Database pengembangan ElderMed

Phase 2 menyediakan 14 tabel PostgreSQL di schema `public`. Migrasi menggunakan `auth.users`, `auth.uid()` serta role bawaan Supabase. Dua migrasi diterapkan dan diuji dengan Supabase CLI 3.2.0 dan image Supabase PostgreSQL 17.12. [Kontrak Flutter](frontend_contract_analysis.md) · [Matriks API](api_contract.md)

## Menjalankan ulang

Jalankan dari `Backend_ElderMed` dengan Docker Engine aktif dan Supabase CLI. Jika CLI belum terpasang, setiap awalan `supabase` di bawah dapat diganti dengan `npx --yes supabase@3.2.0`. Test database memakai pgTAP melalui CLI. Python tidak memerlukan driver baru pada fase ini.

```shell
supabase db start
supabase migration up
supabase db query --read-only --file scripts/check_database.sql
supabase test db
supabase stop
```

Target default konfigurasi ini adalah proyek lokal `eldermed-dev` pada port `55432`. CLI menerapkan migrasi berurutan dan seed ketika membuat database baru. `migration up` hanya menerapkan versi yang belum tercatat. Pada database yang sudah ada, seed pengembangan dapat diulang dengan `supabase db query --file supabase/seed.sql`. `stop` biasa mempertahankan data untuk startup berikutnya. Di mesin pengujian, Docker menerbitkan port pada semua antarmuka host saat database hidup. Gunakan di lingkungan pengembangan yang akses jaringannya terkontrol. [Referensi Supabase CLI](https://supabase.com/docs/reference/cli/supabase-start)

Pemeriksaan koneksi berjalan read-only. Hasil yang diharapkan adalah database `postgres`, objek `auth.users` dan `auth.uid()`, serta `application_tables=14` dan `rls_tables=14`. Pemeriksaan SQL ini terpisah dari liveness FastAPI di `/health`. Kredensial deployment dan konfigurasi koneksi FastAPI belum dibutuhkan.

## Relasi dan keputusan penyimpanan

| Kelompok | Relasi dan jaminan database |
|---|---|
| Identitas dan direktori | `profiles.id` mereferensikan `auth.users.id`. Email unik tanpa membedakan kapital. `doctor_credentials` terikat ke profil dokter dengan FK komposit dan dapat menunjuk `partner_hospitals` atau nama RS manual. Profil dapat dinonaktifkan. |
| Tautan dan token | `patient_links` mengikat lansia dengan profil keluarga/dokter sesuai role. Satu pasangan memiliki paling banyak satu tautan PENDING/ACTIVE. `link_tokens` menyimpan digest hex 64 karakter, expiry maksimal 15 menit, waktu penggunaan/pembatalan, serta pengguna penukar. Kode tampilan dan QR asli tidak disimpan. Fase linking perlu memakai digest berkunci di server untuk kode berentropi rendah. Rotasi harus menandai token lama batal. Konsumsi token dan permintaan tautan perlu satu transaksi. |
| Katalog, aturan dan scan | `drugs` menyimpan produk, bahan aktif, kekuatan, sumber, verifikasi, versi dan arsip. Pasangan aktif di `drug_interaction_rules` unik dalam kedua urutan. `scan_events` menyimpan aktor/pasien, path objek privat, OCR, kandidat JSON dan hasil konfirmasi. CONFIRMED mensyaratkan satu kemasan, kualitas diterima, ID produk dan kekuatan. DTO memetakan id ke scan_id dan candidates_json ke candidate_drugs. Tidak ada seed resep, dosis atau fakta klinis. |
| Jadwal | `prescriptions` mengikat dokter dan pasien. `schedules` DOCTOR membutuhkan resep untuk pasien yang sama serta produk katalog. MANUAL dapat menyimpan drug_id NULL dan nama asli. ID identitas obat bebas di DTO Dart masih perlu diputuskan sebelum integrasi; ID tersebut tidak boleh digunakan untuk menyimpulkan interaksi. `schedule_times` menyimpan jam lokal dan pola hari ISO. Tanggal mulai/akhir adalah tanggal pasien. Zona default Asia/Jakarta. |
| Kepatuhan | `dose_occurrences` mengikat jadwal dan pasien lewat FK komposit. Identitas kejadian dan pasangan jadwal–instant unik. Nama obat, dosis, meal_rule dan sumber disalin sebagai snapshot oleh penulis. Deadline tepat 15 menit sesudah due_at. ON_TIME memerlukan taken_at di interval tertutup di awal dan terbuka di akhir. Hasil final dilindungi dari perubahan/penghapusan. Agregat kepatuhan serta pembuatan occurrence adalah pekerjaan fase layanan. |
| Notifikasi dan audit | `notifications` per penerima dapat menunjuk occurrence pada pasien yang sama. Kombinasi jenis, penerima dan occurrence mencegah duplikasi kejadian dosis. `audit_logs` menyimpan aktor, target polimorfik, tindakan, waktu dan detail yang sudah disaring. Role layanan hanya memiliki SELECT/INSERT pada audit. |

Kolom role turunan yang dipakai FK, digest, dan field arsip adalah detail database. Model tampilan nested dan nama hasil join dirakit oleh layanan. Semua instant memakai `timestamptz`. Indeks mencakup tautan per aktor, token terbaru pasien, aturan per pasangan, jadwal per pasien, riwayat per tanggal, deadline terbuka, inbox dan audit per entitas/waktu.

## Akses langsung dan RLS

| Pemanggil | Kebijakan baca |
|---|---|
| `anon` | Direktori rumah sakit terverifikasi. |
| Pasien aktif | Profil sendiri, metadata token sendiri, tautan yang melibatkan dirinya, serta data klinis pasien sendiri. |
| Keluarga aktif | Riwayat tautannya. Akses jadwal/resep/dosis pasien memerlukan tautan ACTIVE dan profil pasien aktif. |
| Dokter aktif | Profil/kredensial sendiri dan tautannya. Akses klinis membutuhkan tautan ACTIVE serta kredensial VERIFIED. |
| Admin aktif | Profil, kredensial, metadata token, tautan, katalog termasuk arsip, aturan, direktori dan audit. Hak admin sendiri tidak membuka jadwal/dosis pasien. |
| Semua pengguna terautentikasi | Katalog obat aktif untuk profil aktif. Scan hanya untuk pasien atau aktor scan yang masih berhak. Inbox terbatas pada penerima dan konteks pasien yang masih diizinkan. Untuk pengguna nonaktif, direktori publik tetap dapat dibaca. |

Client tidak memiliki hak mutasi langsung. Kolom `code_hash` juga tidak dapat dibaca oleh client. Helper akses berada di schema privat dengan search_path kosong. Role server `service_role` melewati RLS, sehingga API mendatang wajib memeriksa identitas, pasien, delegasi dan kepemilikan sebelum memakai role tersebut. Hasil join untuk nama pasien tertaut perlu proyeksi layanan yang terbatas. Daftar role/policy SQL tidak menyelesaikan verifikasi JWT maupun kebijakan pemberian hak tulis keluarga.

## Migrasi, seed dan pengujian

- [Migrasi skema dan RLS](../supabase/migrations/20261123000100_eldermed_schema.sql) diikuti [penjaga token dan riwayat dosis](../supabase/migrations/20261123000200_history_guards.sql). Perubahan berikutnya menggunakan file versi baru sehingga riwayat penerapan terjaga.
- [Seed pengembangan](../supabase/seed.sql) memuat satu RS fiktif belum terverifikasi dengan ID stabil. Pengulangan tidak menimpa data yang ada. [Pemeriksaan koneksi](../scripts/check_database.sql) membaca katalog PostgreSQL tanpa mengambil data pengguna.
- [Suite pgTAP](../supabase/tests/database/phase2.test.sql) membuat fixture sintetis di dalam transaksi, menguji constraint serta RLS sebagai anon/authenticated/service_role, lalu rollback. Identitas fixture merepresentasikan sesi pada tingkat SQL. Login melalui Auth dan pengujian HTTP akan berlangsung pada fase berikutnya. [Panduan pengujian database Supabase](https://supabase.com/docs/guides/database/testing)
