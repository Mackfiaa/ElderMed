# Menjalankan rilis ElderMed

## 1. Siapkan paket dan model

Gunakan Python 3.12, Docker yang sedang berjalan, dan Supabase CLI. Jalankan perintah dari direktori `Backend_ElderMed`. Pengujian lokal menggunakan Windows x64, PowerShell dan Supabase CLI 3.2.0. Perintah `supabase` juga dapat dijalankan dengan `npx --yes supabase@3.2.0`. Untuk pengujian aplikasi, letakkan `Frontend_ElderMed` di samping direktori backend dan sediakan Flutter yang mendukung versi Dart pada pubspec.

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -c constraints-qa-win312.txt -r requirements-dev.txt -r requirements-ocr.txt
python -m pip check
python -m scripts.prepare_ocr
```

Pada Ubuntu/WSL, buat venv dengan `python3 -m venv .venv`, aktifkan dengan `source .venv/bin/activate`, lalu pasang kedua requirements tanpa constraints khusus Windows. Untuk server yang hanya menjalankan API dan worker, `requirements-ocr.txt` sudah menyertakan paket runtime utama. Pengunduhan bobot resmi dilakukan saat persiapan. Untuk instalasi offline, salin bobot resmi yang sudah diverifikasi dari penyimpanan rilis ke `ELDERMED_OCR_MODEL_DIR`. Batasi izin tulis direktori model pada operator deployment. Preflight memuat model CPU dengan unduhan dinonaktifkan.

## 2. Mulai database dan Auth

Pada proyek lokal baru, jalankan perintah berikut. Proyek memerlukan PostgreSQL Supabase dengan schema Auth. Seed lokal berisi satu RS fiktif tersembunyi. Untuk staging, terapkan hanya migrasi berversi.

```shell
supabase start -x realtime,storage-api,imgproxy,mailpit,postgrest,postgres-meta,studio,edge-runtime,logflare,vector,supavisor
supabase migration up --local
supabase db query --read-only --file scripts/check_database.sql
supabase test db
```

Pemeriksaan mengharapkan 14 tabel aplikasi dengan RLS aktif. Untuk proyek QA terpisah, gunakan salinan direktori Supabase dengan `project_id` baru berawalan `eldermed-test-` dan port yang tersedia pada config. API/DB proyek pengembangan menggunakan 55431/55432. Jika Windows mencadangkan port tersebut, tentukan port lain di salinan uji dan ambil URL aktual melalui `supabase status -o json`. Pengujian Phase 12 menggunakan 15431/15432.

Saat Docker Desktop baru menyala, CLI dapat melaporkan `StatusDbNotReadyError` sementara PostgreSQL memulihkan volume. Periksa kolom STATUS melalui `docker ps`. Setelah database, Auth dan gateway berstatus healthy, ulangi `supabase status` dan lanjutkan dengan volume yang sama.

## 3. Isi konfigurasi dan mulai dua proses

Untuk pengembangan lokal, salin `.env.example` ke `.env` di backend. Isi nilai menggunakan konfigurasi proyek sendiri. Alternatif PowerShell berikut membentuk file lokal untuk instalasi baru. Gunakan akun OS pengembang pribadi. Password dan key berada di file yang diabaikan Git.

```powershell
if (Test-Path .env) { throw 'Gunakan konfigurasi .env yang sudah ada.' }
$stack = supabase status -o json | ConvertFrom-Json
if (-not $stack.API_URL -or -not $stack.DB_URL -or -not $stack.PUBLISHABLE_KEY -or -not $stack.SERVICE_ROLE_KEY) { throw 'Konfigurasi Supabase lokal belum lengkap.' }
$linkSecret = python -c "import secrets; print(secrets.token_urlsafe(48))"
@(
  "ELDERMED_SUPABASE_URL=$($stack.API_URL)"
  "ELDERMED_SUPABASE_PUBLISHABLE_KEY=$($stack.PUBLISHABLE_KEY)"
  "ELDERMED_SUPABASE_ADMIN_KEY=$($stack.SERVICE_ROLE_KEY)"
  "ELDERMED_DATABASE_URL=$($stack.DB_URL)"
  "ELDERMED_DOSE_WORKER_DATABASE_URL=$($stack.DB_URL)"
  "ELDERMED_LINK_TOKEN_KEY=$linkSecret"
) | Set-Content -Encoding ascii .env
python -m scripts.check_deployment preflight
python -m uvicorn app.main:create_app --factory --host 127.0.0.1 --port 8000 --no-access-log
```

Di terminal kedua, gunakan venv dan direktori backend yang sama, lalu jalankan `python -m app.schedules.worker`. Untuk satu siklus terukur gunakan `python -m app.schedules.worker --once`. Worker memproses jadwal tersimpan setiap 60 detik. API dan worker membaca konfigurasi saat proses dimulai.

Di terminal ketiga, jalankan `python -m scripts.check_deployment smoke --base-url http://127.0.0.1:8000`. Exit 0 memerlukan health dengan status OK, direktori publik yang dibaca melalui database, dan respons 401 dengan Bearer challenge untuk akses profil tanpa login. Script memeriksa envelope serta request ID tanpa mencetak isi direktori. Hentikan API dengan Ctrl+C, jalankan ulang dengan konfigurasi sama dan ulangi smoke test. Saat layanan lokal selesai dipakai, `supabase stop` mempertahankan volume.

## 4. Jalankan seluruh QA lokal

Dari `Frontend_ElderMed`, jalankan `flutter pub get`, `flutter analyze --no-pub` dan `flutter test --no-pub test/widget_test.dart`. Dari backend gunakan PowerShell berikut pada stack **khusus pengujian**. Fixture memerlukan DSN lokal untuk membuat dan membersihkan data sintetis. Simpan kredensial ini di proses pengujian. Flutter hanya memerlukan URL API, URL Auth dan publishable key untuk berjalan.

```powershell
$stack = supabase status -o json | ConvertFrom-Json
$env:ELDERMED_SUPABASE_URL = $stack.API_URL
$env:ELDERMED_DATABASE_URL = $stack.DB_URL
$env:ELDERMED_SUPABASE_PUBLISHABLE_KEY = $stack.PUBLISHABLE_KEY
$env:ELDERMED_TEST_ADMIN_KEY = $stack.SERVICE_ROLE_KEY
$env:ELDERMED_TEST_LOCAL_AUTH = '1'
$env:ELDERMED_TEST_REAL_OCR = '1'
$env:ELDERMED_TEST_FLUTTER = '1'
$env:OMP_NUM_THREADS = '2'
python -m pytest -q --tb=short
python -m ruff check app scripts tests
python -m ruff format --check app scripts tests
```

Jika SDK di luar PATH, atur `FLUTTER_BIN` ke executable Flutter. Bila config stack pengujian berada di luar `supabase/config.toml`, tetapkan `ELDERMED_TEST_STACK_CONFIG` ke file config tersebut. Skenario jaringan nyata membuat akun untuk empat role, menjalankan EasyOCR pada foto kemasan sintetis, mencatat dosis, menguji pencabutan akses keluarga dan memuat beranda pasien melalui login UI. [Panduan klien](../../Frontend_ElderMed/README.md)

## 5. Rilis ke environment target

1. Siapkan Supabase target, endpoint HTTPS untuk API, dan dua proses terkelola untuk API serta worker. Ambil backup database dan catat versi aplikasi, migrasi terakhir serta versi model sebelum perubahan. Verifikasi backup dapat dipulihkan pada database terpisah.
2. Tinjau target proyek dan jalankan `supabase db push --linked --dry-run` dari checkout rilis yang sudah ditautkan ke proyek tersebut. Setelah daftar versi sesuai, operator menerapkan `supabase db push --linked` dan memeriksa `supabase migration list --linked`. Pertahankan seed fiktif pada environment pengembangan.
3. Provision dua login database dengan password terpisah, `NOINHERIT`, hak CONNECT, tanpa superuser atau BYPASSRLS. Berikan keanggotaan `eldermed_auth_api` hanya ke login API dan `eldermed_dose_worker` hanya ke login worker. Misalnya, untuk login yang sudah dibuat, operator database menggunakan `GRANT eldermed_auth_api TO eldermed_api_login` dan `GRANT eldermed_dose_worker TO eldermed_worker_login`. Gunakan DSN dengan TLS terverifikasi. Login worker memerlukan koneksi langsung atau session pooler karena memakai `SET ROLE` selama sesi.
4. Pasang secret server melalui pengelola secret. Simpan link key yang sama selama pergantian proses. Rotasi key memerlukan penerbitan ulang undangan aktif. Arahkan URL Auth ke issuer proyek yang benar, gunakan publishable key proyek, dan sediakan key admin hanya di proses server yang melakukan provisioning. Atur `ELDERMED_CORS_ORIGINS` ke array JSON berisi origin web yang diizinkan. Untuk autentikasi email, konfigurasikan SMTP dan redirect pemulihan pada Supabase.
5. Untuk admin pertama, operator menyiapkan identitas Auth terverifikasi dan profil admin dengan UUID yang sama lewat kanal provisioning administratif. Pendaftaran publik mendukung pasien, keluarga dan dokter. Tinjau sumber katalog dan aturan interaksi sebelum digunakan dengan pasien.
6. Jalankan preflight pada host rilis dengan akses ke kedua DSN. Jalankan Uvicorn di belakang terminasi TLS, serta worker sebagai proses terpisah yang dimulai ulang oleh supervisor. Simpan log proses dan request ID. Pantau error 5xx, worker yang gagal memproses jadwal dan antrean notifikasi. Uji smoke terhadap origin HTTPS, lalu lakukan login, scan dan konfirmasi dosis dengan akun staging. [Kontrak API](api_contract.md)
7. Jika preflight atau smoke gagal, hentikan perpindahan trafik. Kembalikan aplikasi dan worker ke rilis sebelumnya jika skema kompatibel. Untuk ketidakcocokan skema, siapkan perbaikan migrasi maju atau pulihkan backup di lingkungan terpisah dan rekonsiliasi penulisan sejak backup sebelum memindahkan trafik.

### Batas verifikasi

Suite lokal menggunakan data sintetis dan model OCR bahasa Inggris pada CPU. Cakupan klinis, kapasitas pada beban produksi, pengiriman push ke perangkat, pengiriman dan redirect email, kamera/QR fisik, build rilis mobile, deployment hosted, dan pemulihan backup target perlu dibuktikan pada environment yang sesuai. Notifikasi yang berhasil dicatat bisa tetap berstatus QUEUED. Sesi Flutter berada di memori, dan jam tampilan mengikuti zona perangkat sementara statistik harian mengikuti zona pasien. [Hasil dan lingkup pengujian](development_progress.md)
