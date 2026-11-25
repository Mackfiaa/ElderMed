# ElderMed Backend

Fondasi FastAPI untuk ElderMed. Jalankan perintah dari direktori `Backend_ElderMed`. Gunakan Python 3.11 atau lebih baru. Runtime yang telah diuji memakai Python 3.12.

## Menjalankan rilis dari lingkungan bersih

Mulai dengan [panduan deployment dan QA](docs/deployment.md). Ikuti bagian persiapan paket, migrasi Supabase, konfigurasi, pemeriksaan prasyarat, lalu jalankan API dan worker. Panduan yang sama memuat perintah smoke test sesudah restart, suite Flutter dengan jaringan nyata, pengaturan staging, dan pemulihan bila rilis gagal. [Hasil verifikasi per fase](docs/development_progress.md)

## Menyiapkan lingkungan pengembangan

**Ubuntu / WSL**

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
```

**Windows PowerShell**

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
```

Jika aktivasi PowerShell dibatasi, gunakan `.\.venv\Scripts\python.exe` sebagai pengganti `python` untuk instalasi dan perintah berikut. Untuk menjalankan layanan saja, pasang `requirements.txt`.

## Menjalankan dan memeriksa layanan

```bash
python -m uvicorn app.main:create_app --factory --host 127.0.0.1 --port 8000 --no-access-log
```

| URL lokal | Pemeriksaan |
|---|---|
| [GET /health](http://127.0.0.1:8000/health) | HTTP 200, `data.status` bernilai `ok`, dan `request_id` sama dengan header `X-Request-ID`. Pemeriksaan ini mengukur liveness proses API. |
| [Swagger UI](http://127.0.0.1:8000/docs) | Memuat dokumentasi interaktif dari skema OpenAPI. Aset bawaan Swagger UI dimuat dari CDN. |
| [OpenAPI JSON](http://127.0.0.1:8000/openapi.json) | Skema health, profil, katalog, scan, interaksi, aturan, tautan pasien, jadwal, dosis, kepatuhan, notifikasi, pengguna, RS mitra dan audit admin. |

Router di `app/api/v1/router.py` menetapkan prefix `/api/v1` untuk modul bisnis pada fase berikutnya. Endpoint operasional `/health` berada di root.

## Konfigurasi, CORS dan log

Aplikasi dapat dimulai dengan konfigurasi default tanpa kredensial. Untuk Flutter Web saat pengembangan, salin `.env.example` menjadi `.env` di direktori backend dan sesuaikan `ELDERMED_CORS_ORIGINS` dengan origin browser, termasuk port. Nilainya berupa array JSON origin HTTP(S) eksplisit. Environment proses mengungguli `.env`. Default daftar kosong. Origin yang terdaftar dapat memakai GET, POST, PATCH, DELETE dan header Authorization, serta membaca `X-Request-ID`.

Respons aplikasi memakai `code, message, data, request_id`. Error validasi memakai 422, dan kegagalan internal memberi pesan generik dengan ID untuk korelasi. Respons protokol CORS preflight ditangani middleware CORS. Logger aplikasi menulis JSON ke stderr berisi waktu UTC, ID permintaan, method, pola rute, status dan durasi hingga header respons siap. Kesalahan internal menambahkan nama tipe exception. Perintah Uvicorn di atas menonaktifkan duplikasi access log bawaan.

## Verifikasi

```bash
python -m pip check
python -m pytest -q
python -m ruff check .
python -m ruff format --check .
```

Hasil pengujian aktual dan riwayat milestone ada di [progres pengembangan](docs/development_progress.md). Rancangan endpoint bisnis tersedia di [kontrak API](docs/api_contract.md).

## Database Supabase lokal

Phase 2 memakai PostgreSQL Supabase di Docker untuk migrasi dan pengujian database. Dari direktori backend, jalankan `supabase db start`, lalu `supabase migration up` dan `supabase test db`. Perintah pemeriksaan koneksi, skema, hak akses, dan cara menghentikan database sambil menyimpan data ada di [panduan database](docs/database.md).

## Menggunakan autentikasi Phase 3

Untuk Auth, jalankan gateway, GoTrue dan database bersama-sama. Dari direktori backend dan virtual environment aktif, contoh berikut memakai Supabase CLI di PATH. Alternatif untuk perintah CLI adalah `npx --yes supabase@3.2.0`.

```shell
supabase start -x realtime,storage-api,imgproxy,mailpit,postgrest,postgres-meta,studio,edge-runtime,logflare,vector,supavisor
supabase migration up
python -m pip install -r requirements-dev.txt
```

Atur `ELDERMED_SUPABASE_URL` ke origin proyek yang sama dengan issuer JWT (lokal `http://127.0.0.1:55431`), `ELDERMED_SUPABASE_PUBLISHABLE_KEY` ke publishable key proyek, dan `ELDERMED_DATABASE_URL` ke DSN PostgreSQL backend. Untuk deployment, gunakan HTTPS, koneksi database dengan TLS terverifikasi, serta login database khusus beratribut NOINHERIT yang diberi keanggotaan role `eldermed_auth_api`. Login ini hanya perlu hak CONNECT dan kemampuan SET ROLE tersebut. Simpan DSN di environment server. Aplikasi menggunakan transaksi dengan role terbatas dan identitas sesi pada setiap akses profil.

Pendaftaran identitas, login, reset sandi, refresh dan logout berlangsung melalui Supabase Auth. Setelah login, kirim access token sebagai `Authorization: Bearer <access_token>`. API mencocokkan issuer, audience, waktu berlaku, algoritme dan subjek. GoTrue memverifikasi tanda tangan melalui GET /auth/v1/user sebelum backend menerima identitas. Role aplikasi serta status aktif/dokter dibaca kembali dari database. Setiap permintaan terlindungi membutuhkan koneksi ke Auth dan PostgreSQL. [Panduan JWT Supabase](https://supabase.com/docs/guides/auth/jwts) · [Kontrak endpoint](docs/api_contract.md)

**Uji integrasi lokal dengan PowerShell.** Suite membuat empat akun sintetis melalui Admin API lokal, memperoleh sesi dengan password grant, memakai API ElderMed, lalu membersihkan akun dan baris fixture. Variabel admin di bawah hanya diperlukan proses pengujian. Jalankan di shell pengembangan khusus dan tutup shell setelah pengujian.

```powershell
$localStack = supabase status -o json | ConvertFrom-Json
$env:ELDERMED_SUPABASE_URL = $localStack.API_URL
$env:ELDERMED_SUPABASE_PUBLISHABLE_KEY = $localStack.PUBLISHABLE_KEY
$env:ELDERMED_DATABASE_URL = $localStack.DB_URL
$env:ELDERMED_TEST_ADMIN_KEY = $localStack.SERVICE_ROLE_KEY
$env:ELDERMED_TEST_LOCAL_AUTH = '1'
python -m pytest -q
supabase test db
supabase stop
```

Secara default pytest melewati skenario yang memerlukan layanan lokal saat flag terkait belum diaktifkan. Suite memeriksa alamat loopback dan port proyek sebelum membuat fixture. Uji inferensi nyata juga memerlukan flag model pada petunjuk Phase 5. Untuk stack uji terisolasi bernama `eldermed-test-...`, `ELDERMED_TEST_STACK_CONFIG` dapat menunjuk konfigurasi lokal stack tersebut agar suite memeriksa port yang sesuai.

## Menggunakan katalog obat Phase 4

Jalankan stack Auth dan migrasi dengan perintah di atas. Kirim Bearer token profil aktif ke `GET /api/v1/drugs?query=...` untuk mencari dan `GET /api/v1/drugs/{id}` untuk membaca detail. Admin dapat membuat, memperbarui dan mengarsipkan obat melalui `/api/v1/admin/drugs`. Kontrak mencantumkan field wajib, cara mengosongkan field opsional, serta penanganan konflik versi dan referensi aktif. [Kontrak katalog](docs/api_contract.md#katalog-tersedia-sejak-phase-4)

## Menyiapkan pengenalan kemasan Phase 5

Dari direktori backend, gunakan virtual environment dan stack lokal yang sama dengan Phase 3. Pasang runtime OCR dan ambil kedua bobot resmi sebelum menjalankan API.

```shell
python -m pip install -r requirements-ocr.txt
python -m scripts.prepare_ocr
supabase migration up
```

Persiapan memakai EasyOCR 1.7.2 dengan detektor CRAFT dan pengenal bahasa Inggris pada CPU. Unduhan awal memerlukan internet. Bobot berada di `.ocr-models/` atau direktori `ELDERMED_OCR_MODEL_DIR`. Server menggunakan berkas lokal dan memuat model saat inferensi pertama. Satu proses melayani satu inferensi pada satu waktu. [Dokumentasi Reader EasyOCR](https://www.jaided.ai/easyocr/documentation/)

Untuk mengulangi pengujian, aktifkan variabel koneksi dan `ELDERMED_TEST_LOCAL_AUTH` seperti pada petunjuk autentikasi, lalu jalankan perintah ini sebelum menghentikan Supabase. Test membuat gambar label dan produk sintetis, memanggil kedua endpoint melalui FastAPI, dan memeriksa hasil konfirmasi di PostgreSQL.

```powershell
$env:ELDERMED_TEST_REAL_OCR = '1'
$env:OMP_NUM_THREADS = '2'
python -m pytest -q --tb=short
```

Hasil scan menyimpan teks OCR, snapshot kandidat dan pilihan yang dikonfirmasi. Aplikasi menampilkan kandidat untuk pemeriksaan manusia. Saat katalog aktif kosong atau teks terbaca tanpa kecocokan, API mengembalikan `FALLBACK_CATALOG`. [Kontrak scan](docs/api_contract.md#operasi-tersedia-sejak-phase-5)

## Menjalankan pemeriksaan interaksi Phase 6

Gunakan stack Supabase lokal dan jalankan `supabase migration up`. Phase 6 memakai dependensi backend yang sudah terpasang. Endpoint `POST /api/v1/interactions/check` membandingkan pasangan dari daftar obat yang dikirim. Pada database tanpa aturan yang telah ditinjau, respons berhasil mengembalikan `UNKNOWN`. CSV starter hanya berisi header. Aturan sintetis dengan penanda `TEST ONLY` hanya dibuat oleh test dan dibersihkan setelahnya.

Untuk menjalankan suite khusus, gunakan environment pengujian Supabase Phase 3, aktifkan `ELDERMED_TEST_LOCAL_AUTH=1`, lalu jalankan `python -m pytest -q tests/test_interactions.py tests/test_interactions_local.py`. Field peninjauan admin, prioritas severity dan batas cakupan dijelaskan di [kontrak interaksi](docs/api_contract.md#operasi-interaksi-tersedia-sejak-phase-6).

## Menggunakan tautan pasien Phase 7

Jalankan Auth, gateway, PostgreSQL, dan `supabase migration up` seperti pada Phase 3. Untuk penerbitan dan penukaran kode, sediakan secret acak `ELDERMED_LINK_TOKEN_KEY` dengan minimal 32 karakter. Semua worker pada satu environment harus menggunakan nilai yang sama. Simpan nilai tersebut di pengelola secret server agar kode yang masih berlaku dapat ditukar sesudah restart. Untuk satu sesi pengembangan PowerShell, jalankan perintah berikut sebelum memulai Uvicorn.

```powershell
$env:ELDERMED_LINK_TOKEN_KEY = python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Pasien membuat undangan melalui `POST /api/v1/link-tokens`. Anak atau dokter menukar kode atau QR melalui `POST /api/v1/links`. Pasien membaca permintaan melalui `GET /api/v1/links` dan memberi keputusan melalui `PATCH /api/v1/links/{id}/consent`. Akses untuk keluarga dan dokter mengikuti status tautan pada permintaan berikutnya.

Uji khusus menggunakan `python -m pytest -q tests/test_linking.py tests/test_linking_local.py` dengan variabel koneksi lokal Phase 3. Fixture membuat secret sementara sendiri. [Kontrak token, QR dan persetujuan](docs/api_contract.md#operasi-tersedia-sejak-phase-7)

## Menjalankan jadwal dan dosis Phase 8

Terapkan migrasi dengan `supabase migration up`. Jalankan API dan worker sebagai dua proses. Worker memproyeksikan dosis untuk tujuh hari ke depan, mengejar slot yang terlewat sejak siklus terakhir, lalu menunggu 60 detik sebelum siklus berikutnya. Riwayat dan posisi terakhir disimpan di PostgreSQL.

```shell
python -m app.schedules.worker
```

Untuk satu siklus saja, gunakan `python -m app.schedules.worker --once`. Di server, atur `ELDERMED_DOSE_WORKER_DATABASE_URL` ke DSN login khusus dengan hak CONNECT dan keanggotaan role `eldermed_dose_worker`. Jalankan worker di bawah pengelola proses agar dimulai kembali setelah restart. Untuk Supabase lokal, worker juga dapat memakai `ELDERMED_DATABASE_URL` apabila login tersebut dapat menjalankan `SET ROLE eldermed_dose_worker`.

Uji HTTP dan worker menggunakan `python -m pytest -q tests/test_schedules.py tests/test_schedules_local.py` dengan konfigurasi pengujian lokal Phase 3. Jalankan `supabase test db` untuk memeriksa batas 15 menit dan perhitungan kalender. [Kontrak jadwal dan dosis](docs/api_contract.md#operasi-jadwal-dan-dosis-phase-8)

## Menjalankan kepatuhan dan notifikasi Phase 9

Terapkan `supabase migration up` dan jalankan worker Phase 8 dengan `python -m app.schedules.worker`. Worker yang sama memicu reminder dan alert dosis terlewat. Konfirmasi pasien menghasilkan notifikasi dalam transaksi pencatatan dosis. Kotak masuk tersedia melalui API. Pengiriman push ke perangkat belum dikonfigurasi.

Untuk memeriksa satu siklus, jalankan `python -m app.schedules.worker --once`. Dengan environment uji lokal Phase 3 aktif, jalankan `python -m pytest -q tests/test_monitoring_local.py` dan `supabase test db`. Suite mencakup pemulihan setelah jeda worker, dua worker serentak, dan akses keluarga setelah pencabutan persetujuan. [Kontrak kepatuhan](docs/api_contract.md#kepatuhan-phase-9) · [Kontrak kotak masuk](docs/api_contract.md#kotak-masuk-dan-kejadian-dosis-phase-9)

## Menggunakan modul admin Phase 10

Terapkan `supabase migration up` dan gunakan sesi milik profil admin aktif. `GET /api/v1/admin/users` membaca profil. `GET /api/v1/admin/audit-logs?entity=profiles` membaca jejak perubahan. Direktori pendaftaran dokter tersedia sebelum login melalui `GET /api/v1/partner-hospitals`.

Untuk membuat identitas GoTrue baru, sediakan `ELDERMED_SUPABASE_ADMIN_KEY` di environment server (uji lokal menggunakan service-role key). Pembuatan profil untuk identitas Auth terverifikasi yang sudah ada cukup menggunakan koneksi backend biasa. Untuk akun baru, GoTrue menyimpan identitas dengan password acak dan pemilik dapat memakai OTP email lewat Supabase Auth. Konfigurasikan kanal email Auth pada environment target. Backend tidak mengirim password atau tautan akses ke aplikasi admin.

Uji integrasi khusus memakai environment uji lokal Phase 3. Jalankan `python -m pytest -q tests/test_admin_local.py` dan `supabase test db`. Test provisioning memakai key admin milik stack uji dan akun sintetis. [Kontrak operasi admin](docs/api_contract.md#operasi-admin-phase-10)

## Uji integrasi Flutter Phase 11

Gunakan stack Supabase lokal dengan migrasi Phase 10, environment uji lokal Phase 3, model Phase 5, Flutter di PATH, dan kedua direktori proyek berdampingan. Dari frontend jalankan `flutter pub get`. Dari backend dengan virtual environment aktif, jalankan perintah berikut.

```powershell
$env:ELDERMED_TEST_FLUTTER = '1'
$env:ELDERMED_TEST_REAL_OCR = '1'
$env:OMP_NUM_THREADS = '2'
python -m pytest -q tests/test_flutter_local.py
```

Jika Flutter berada di luar PATH, arahkan `FLUTTER_BIN` ke executable SDK. Harness memakai akun uji sementara, membuat foto label sintetis dan menjalankan Uvicorn pada port loopback yang tersedia. Flutter hanya menerima konfigurasi klien dan kredensial akun sintetis. Setelah skenario selesai, pytest memeriksa hasil scan dan jumlah audit dosis di PostgreSQL. [Konfigurasi dan peluncuran Flutter](../Frontend_ElderMed/README.md)
