# Progres pengembangan ElderMed

## 23 November 2026 · Phase 0 — Codebase audit

**Status COMPLETED.** Seluruh 54 method dalam sembilan interface repository telah dipetakan. Keputusan yang belum dapat ditetapkan dari kode, dampak pada UI, dan usulan tindak lanjut tercatat di bagian akhir analisis. Status ini berlaku untuk audit kontrak.

| Berkas baru | Isi |
|---|---|
| [frontend_contract_analysis.md](frontend_contract_analysis.md) | Bukti dari UI, controller, provider, mock, 18 model berserializer, enum, artefak AI dan keputusan terbuka. |
| [api_contract.md](api_contract.md) | Satu pemetaan untuk tiap method, mencakup rute usulan, SDK, operasi internal dan demo lokal, request, respons, akses dan error. |
| [architecture.md](architecture.md) | Batas sistem, ketergantungan modul, penanggung jawab mutasi, transaksi, waktu dan uji kompatibilitas lanjutan. |
| [development_progress.md](development_progress.md) | Hasil verifikasi dan batas capaian fase ini. |

**Perubahan workspace.** Empat dokumen Markdown baru di Backend_ElderMed/docs. Tidak ada perubahan pada sumber Flutter, starter AI atau SQLite pengetahuan yang sudah ada. Jumlah database, migrasi dan endpoint bisnis yang dibuat pada fase ini masing-masing nol.

### Verifikasi yang dijalankan

| Perintah atau pemeriksaan | Hasil |
|---|---|
| `flutter --no-version-check test --no-pub --reporter expanded` pada salinan sementara source, test, assets dan konfigurasi paket frontend, menggunakan SDK dari android/local.properties | Exit 0, **9 lulus**. Satu test serialisasi dan delapan widget test mencakup registrasi, alur empat role, kode sekali pakai, skenario scan, dosis, resep, CRUD dan sinkronisasi mock. |
| Pemeriksaan statis Python atas deklarasi `Future<…>` di abstract repository dan `Provider<…Repository>` di repository_providers.dart, dibandingkan dengan baris method pada api_contract.md | 9/9 interface dan binding cocok. 54/54 method tercatat sekali, tanpa method tambahan. |
| Pemeriksaan statis Python atas kunci literal `toJson` per kelas dibandingkan dengan kamus model di frontend_contract_analysis.md | 18/18 serializer cocok, mencakup 176 entri field jika dijumlahkan per model. |
| Pemeriksaan tautan Markdown lokal relatif di seluruh dokumen | Target dokumen dan sumber diperiksa dari lokasi masing-masing berkas. |

**Batas verifikasi.** Suite Flutter memakai seed dan mock. Audit starter mencakup kode, data referensi, daftar artefak dan test yang tersedia. Inference gambar, kualitas pengenalan, pengiriman push, kredensial Supabase, RLS, migrasi dan integrasi HTTP belum diuji. Tidak ada layanan baru yang dijalankan.

**Milestone berikutnya.** Phase 1 adalah fondasi FastAPI. Keputusan yang memengaruhi modul bisnis mencakup siapa yang dapat memberi consent/delegasi, arti ID obat bebas dan produk OCR, bukti cakupan DDI, serta batas 15 menit menurut waktu server. Phase 1 belum dimulai.

## 23 November 2026 · Phase 1 — FastAPI Foundation

**Status COMPLETED.** Proses Uvicorn dapat dimulai dari virtual environment backend. Pemeriksaan HTTP nyata, suite dasar, dan pemeriksaan sumber memenuhi empat exit criteria fase ini.

| Hasil | Bukti verifikasi |
|---|---|
| Liveness tersedia | GET /health melalui TCP loopback menghasilkan 200 dengan `data.status="ok"`. ID pada body cocok dengan header X-Request-ID. |
| Dokumentasi tersedia | GET /docs menghasilkan 200 dan memuat referensi Swagger UI ke /openapi.json. GET /openapi.json menghasilkan 200, dengan GET /health sebagai satu-satunya operasi. |
| Test dasar lulus | `python -m pytest -q -o faulthandler_timeout=15` menghasilkan **8 passed in 0.41s**. Cakupan meliputi liveness, ID unik, dokumentasi/versi, 404, 405 beserta header Allow, 422, 500 dengan log teredaksi, preflight CORS dan konfigurasi environment. |
| Pemeriksaan kredensial | Review sumber dan pemindaian lokal terhadap 13 berkas baru untuk penugasan literal kredensial serta pola token, kunci privat dan URL berkredensial menghasilkan 0 temuan. Contoh konfigurasi berhasil dimuat. |

**Implementasi.** Factory FastAPI, router bisnis dengan prefix /api/v1 untuk fase berikutnya, konfigurasi Pydantic Settings, CORS pengembangan berbasis daftar origin, serta envelope untuk respons aplikasi. Log JSON mengaitkan setiap permintaan aplikasi dengan status, durasi dan ID. Operasi baru pada API adalah GET /health.

| Berkas baru | Tanggung jawab |
|---|---|
| [app/main.py](../app/main.py), [app/__init__.py](../app/__init__.py), [app/api/v1/router.py](../app/api/v1/router.py) | Factory, paket aplikasi, health dan versi API |
| [app/config.py](../app/config.py), [app/responses.py](../app/responses.py), [app/request_logging.py](../app/request_logging.py) | Konfigurasi, validasi origin, envelope, handler exception dan log terstruktur |
| [tests/test_foundation.py](../tests/test_foundation.py) | Pengujian melalui HTTPX ASGITransport dan test konfigurasi |
| [requirements.txt](../requirements.txt), [requirements-dev.txt](../requirements-dev.txt), [pyproject.toml](../pyproject.toml) | Dependensi runtime/pengembangan, pytest dan Ruff |
| [.env.example](../.env.example), [.gitignore](../.gitignore), [README.md](../README.md) | Contoh konfigurasi, pengecualian file lokal serta cara instalasi, startup dan verifikasi di WSL/PowerShell |

**Berkas yang diperbarui.** Hanya dokumen progres ini. Pengembangan frontend dan starter AI tetap berada pada snapshot fase sebelumnya.

**Lingkungan uji.** Windows dengan Python 3.12.14, FastAPI 0.165.0, Uvicorn 0.54.0, Pydantic 2.14.4, pydantic-settings 2.16.3, HTTPX 0.28.1, pytest 9.2.0 dan Ruff 0.17.6. Dependensi dipasang di `.venv` lokal dari requirements-dev.txt. `python -m pip check`, `python -m ruff check .` dan `python -m ruff format --check .` semuanya exit 0. Smoke test menjalankan `python -m uvicorn app.main:create_app --factory --host 127.0.0.1 --port <port-sementara> --no-access-log`, memeriksa tiga URL, lalu menutup prosesnya.

**Batas verifikasi.** Sandbox memblokir resolusi indeks paket dan koneksi TCP loopback. Instalasi, pytest dan smoke test selesai setelah dijalankan dengan izin yang diperlukan. Swagger diperiksa pada tingkat HTML dan skema, tanpa menjalankan JavaScript CDN di browser. Pengujian runtime dilakukan di Windows. Health hanya mengukur proses API. Database, modul bisnis, autentikasi dan integrasi Flutter berada pada milestone berikutnya.

**Langkah berikutnya.** Phase 2 — Supabase Database. Gunakan keputusan audit tentang identitas obat, consent, histori dan zona waktu untuk menetapkan skema, migrasi serta pengujian akses pada environment pengembangan. Phase 2 belum dimulai.

## 23 November 2026 · Phase 2 — Supabase Database

**Status COMPLETED.** Kedua migrasi diterapkan di database pengembangan Supabase lokal `eldermed-dev`. Seluruh 40 assertion pgTAP lulus pada PostgreSQL 17.12. Docker Engine 29.7.2 dan Supabase CLI 3.2.0 digunakan untuk pengujian. Backend Python tetap menggunakan dependensi Phase 1.

| Perintah / pemeriksaan aktual | Hasil |
|---|---|
| `supabase db start`, lalu `supabase migration up` | Database baru, skema Auth, migrasi pertama dan seed berhasil diinisialisasi. Migrasi kedua diterapkan oleh migration up. Pengulangan berikutnya melaporkan nol migrasi tertunda. |
| `supabase db query --read-only --file scripts/check_database.sql` | Koneksi ke database postgres berhasil. Objek auth.users dan auth.uid() tersedia. 14 dari 14 tabel aplikasi mengaktifkan RLS. |
| `supabase test db` | 1 file, **40 assertion lulus**, termasuk isolasi pasien, consent aktif/dicabut, verifikasi dokter, profil nonaktif, hak admin, digest token, integritas FK dan riwayat dosis. |
| Pengulangan seed lalu pemeriksaan jumlah baris | INSERT 0 0. Tersisa satu RS development dan nol profil setelah rollback fixture. |
| `python -m pytest -q -o faulthandler_timeout=15` | **8 lulus dalam 0,54 detik**. |
| `python -m pip check`, `python -m ruff check .`, `python -m ruff format --check .` | Exit 0 untuk ketiganya. |
| `supabase stop` | CLI melaporkan proyek lokal dihentikan dengan backup aktif. Docker tadinya menerbitkan port 55432 ke seluruh antarmuka host. |

**Berkas baru.** [Konfigurasi proyek lokal](../supabase/config.toml), [migrasi skema](../supabase/migrations/20261123000100_eldermed_schema.sql), [migrasi penjaga riwayat](../supabase/migrations/20261123000200_history_guards.sql), [seed pengembangan](../supabase/seed.sql), [fixture dan suite database](../supabase/tests/database/phase2.test.sql), [pemeriksaan koneksi](../scripts/check_database.sql) dan [panduan database](database.md).

**Berkas diperbarui.** [README backend](../README.md), [.gitignore backend](../.gitignore) untuk state lokal CLI, serta dokumen progres ini. Tidak ada perubahan frontend, aplikasi FastAPI ataupun starter AI.

**Batas capaian.** Verifikasi menggunakan database Supabase lokal khusus pengembangan. Proyek hosted, validasi JWT, transaksi linking end-to-end, koneksi dari aplikasi FastAPI serta otorisasi melalui HTTP belum diuji. Akses tulis klien ditutup, dan role layanan tetap memerlukan pemeriksaan otorisasi oleh backend pada fase implementasi. Tidak ada blocker untuk exit criteria Phase 2.

**Milestone berikutnya.** Phase 3 — Authentication. Kaitkan sesi Supabase dengan profil tepercaya, verifikasi JWT dan uji akses per role. Phase 3 belum dimulai.

## 23 November 2026 · Phase 3 — Authentication & Authorization

**Status COMPLETED.** Keempat role memperoleh profilnya melalui GET /api/v1/auth/me dengan access token dari GoTrue lokal. Uji integrasi memverifikasi respons 401 untuk token tidak sah, 403 untuk akses di luar izin, serta perubahan akses setelah verifikasi dokter, pencabutan tautan pasien atau penonaktifan akun.

| Operasi yang tersedia | Hasil |
|---|---|
| GET /api/v1/auth/me | Membaca profil sendiri, status aktif, dan kredensial dokter yang terhidrasi. Sesi tanpa profil dapat melanjutkan onboarding. |
| POST /api/v1/auth/register-profile | Membuat profil, kredensial PENDING untuk dokter, dan audit dalam satu transaksi. Perulangan identik mengembalikan 200; perubahan payload pada profil yang terdaftar mengembalikan 409. |
| PATCH /api/v1/admin/users/{id}/verification | Admin aktif dapat menyetujui/menolak dokter. Keputusan efektif pada permintaan berikutnya dan tercatat dalam audit. |

**Berkas baru**

- [Verifikasi identitas Supabase](../app/auth/identity.py), [model profil dan validasi request](../app/auth/models.py), [akses data dan dependency otorisasi](../app/auth/profiles.py), [router HTTP](../app/api/v1/auth.py).
- [Migrasi role database dan RLS](../supabase/migrations/20261123000300_auth_api.sql), [test kebijakan JWT dan registrasi](../tests/test_auth.py), [test integrasi GoTrue, FastAPI dan PostgreSQL](../tests/test_auth_local.py).

**Berkas diperbarui**

- [Registrasi router](../app/api/v1/router.py), [konfigurasi](../app/config.py), [factory dan CORS](../app/main.py), [scope OpenAPI dalam test fondasi](../tests/test_foundation.py).
- [Dependensi runtime](../requirements.txt), [dependensi pengembangan](../requirements-dev.txt), [contoh environment](../.env.example).
- [README](../README.md), [kontrak API](api_contract.md) dan catatan progres ini.

| Verifikasi aktual | Hasil akhir |
|---|---|
| Supabase CLI 3.2.0, `migration up` pada eldermed-dev | Migrasi 20261123000300 berhasil diterapkan pada database lokal dari Phase 2. |
| `python -m pytest -q --tb=short` dengan ELDERMED_TEST_LOCAL_AUTH=1 | **30 passed in 3.35s**, termasuk satu skenario integrasi multi-role. Empat akun sementara login melalui GoTrue. Test memeriksa signature tidak sah, batas role, registrasi admin ditolak, rollback saat RS tidak valid, retry profil/audit, akses pasien, dan penolakan dokter PENDING/REJECTED. |
| `supabase test db` | **40 assertion pgTAP lulus**. |
| Uvicorn melalui TCP loopback | /health, /docs dan /openapi.json menghasilkan 200. Skema memuat empat path. /api/v1/auth/me tanpa token menghasilkan 401 beserta WWW-Authenticate dan request_id. |
| `pip check`, `ruff check .`, `ruff format --check .` | Ketiganya exit 0. |
| Pemeriksaan pascauji dan `supabase stop` | Nol akun fixture Phase 3 tersisa di auth.users. Stack lokal dihentikan dengan backup aktif. |

**Keputusan dan keterbatasan.** Backend mengonfirmasi token ke Auth server per permintaan dan membatasi akses database ke role khusus. Pendaftaran profil menggunakan email yang telah dikonfirmasi Supabase, sesuai persyaratan email pada model Flutter. Login yang hanya mempunyai nomor telepon memerlukan email terverifikasi sebelum onboarding ini. Pemeriksaan dokter menyimpan keputusan admin atas STR/SIP, tanpa integrasi registri profesi eksternal. Layanan hosted, pengiriman OTP/email dan adapter Flutter belum diuji. Pemeriksaan akses klinis diuji melalui rute khusus pada instance test. Tidak ada endpoint klinis atau perubahan frontend pada fase ini.

**Langkah berikutnya.** Phase 4 — Drug Catalog. Gunakan profil aktif untuk pembacaan katalog dan guard admin untuk mutasi beserta audit. Phase 4 belum dimulai.

## 23 November 2026 · Phase 4 — Drug Catalog

**Status COMPLETED.** Exit criteria CRUD obat dan otorisasi per role terpenuhi pada Supabase lokal `eldermed-dev`. Pasien, anak, dokter dan admin dengan profil aktif berhasil mencari serta membaca detail obat. Hanya admin aktif berhasil membuat, memperbarui dan mengarsipkan obat. Setiap perubahan menyimpan satu entri audit dalam transaksi yang sama.

| Verifikasi aktual | Hasil |
|---|---|
| Migrasi Supabase | Migrasi katalog diterapkan setelah tiga migrasi sebelumnya. Pengulangan `migration up` melaporkan nol migrasi tertunda. |
| `python -m pytest -q --tb=short` dengan integrasi lokal aktif | **49 lulus dalam 5,85 detik**. Suite mencakup fondasi, autentikasi, validasi input katalog dan CRUD dengan token dari GoTrue. Dua PATCH serentak dengan versi sama menghasilkan satu 200 dan satu 409. DELETE dengan jadwal atau aturan aktif menghasilkan 409. Pengulangan arsip menghasilkan 204 tanpa entri audit tambahan. |
| `supabase test db` | **40 assertion pgTAP lulus** setelah migrasi. Suite Python juga menguji bahwa pasien tidak dapat mengubah baris melalui role database API dan bahwa role tersebut tidak dapat menghapus baris secara fisik. |
| Uvicorn melalui TCP loopback | Health, Swagger dan OpenAPI merespons 200. OpenAPI memuat lima operasi katalog. Permintaan katalog tanpa token menghasilkan 401 dengan request ID yang cocok. Preflight untuk DELETE dari origin yang diizinkan berhasil. |
| Dependensi dan kualitas kode | `pip check`, `ruff check .` dan `ruff format --check .` berhasil. Tidak diperlukan dependensi Python tambahan. |
| Pembersihan | Kueri pascauji menemukan nol akun dan nol obat fixture. Stack lokal dihentikan dengan backup aktif. |

**Berkas baru**

- [Router katalog](../app/api/v1/drugs.py), [model dan validasi](../app/catalog/models.py), [kueri katalog dan pencatatan audit](../app/catalog/drugs.py).
- [Migrasi katalog, kebijakan akses dan pemeriksaan referensi aktif](../supabase/migrations/20261123000400_drug_catalog.sql).
- [Fixture bersama untuk Supabase lokal](../tests/conftest.py), [test validasi](../tests/test_drug_catalog.py), [test integrasi CRUD dan role](../tests/test_drug_catalog_local.py).

**Berkas diperbarui**

- [Registrasi router](../app/api/v1/router.py), [konfigurasi CORS](../app/main.py), [test rute OpenAPI](../tests/test_foundation.py), [test autentikasi yang menggunakan fixture bersama](../tests/test_auth_local.py).
- [README backend](../README.md), [kontrak API](api_contract.md#katalog-tersedia-sejak-phase-4) dan dokumen progres ini.

**Keputusan dan batas pengujian.** DELETE mengarsipkan obat agar referensi historis tetap dapat ditelusuri. Admin mengirim boolean `is_verified` dan server menetapkan waktu verifikasi. Pengujian memakai data sintetis, Supabase lokal dan backend FastAPI. Deployment hosted, data obat produksi dan integrasi Flutter berada di luar verifikasi ini. Seluruh perubahan berada di backend.

**Langkah berikutnya.** Phase 5 — AI Recognition. Periksa ketersediaan artefak model pengenalan sebelum mengintegrasikan pemindaian dan pencocokan obat ke katalog.

## 23 November 2026 · Phase 5 — AI Medicine Recognition

**Status COMPLETED pada lingkungan pengembangan lokal.** Satu permintaan multipart berisi PNG label sintetis bertuliskan DEMOTEST dan 25 mg diproses dengan bobot EasyOCR nyata. Respons memuat teks DEMOTEST, UUID produk uji dari katalog Phase 4, dan status PENDING_CONFIRMATION. Permintaan konfirmasi menyimpan UUID dan kekuatan terpilih di PostgreSQL. Dua konfirmasi identik serentak menghasilkan dua respons sukses dan satu entri audit.

**Artefak dan dependensi.** Starter menyediakan pipeline OCR bahasa Inggris. Pemeriksaan awal tidak menemukan checkpoint di workspace atau cache standar EasyOCR. Kedua bobot resmi EasyOCR 1.7.2 diambil ke cache lokal backend dan berhasil dimuat di CPU. SHA-256 berkas yang dipakai untuk inferensi tercantum di bawah. Bobot dapat disiapkan kembali melalui `python -m scripts.prepare_ocr`.

| Berkas model lokal | SHA-256 |
|---|---|
| `.ocr-models/craft_mlt_25k.pth` | `4a5efbfb48b4081100544e75e1e2b57f8de3d84f213004b14b85fd4b3748db17` |
| `.ocr-models/english_g2.pth` | `e2272681d9d67a04e2dff396b6e95077bc19001f8f6d3593c307b9852e1c29e8` |

| Pemeriksaan aktual | Hasil |
|---|---|
| `python -m pytest -q --tb=short` dengan flag Supabase lokal dan OCR nyata | **55 lulus dalam 14,40 detik**, tanpa skip. Enam peringatan berasal dari jalur kuantisasi EasyOCR/PyTorch dan pengaturan memori saat inferensi CPU. |
| Validasi dan kontrak | Uji meliputi normalisasi NumPy bersarang, orientasi EXIF, berkas rusak, MIME, batas byte/piksel, beberapa file/frame, penanganan kualitas, hasil ambigu, beberapa merek, serta kekuatan desimal dan konsentrasi. Uji inferensi memeriksa field JSON yang dibutuhkan oleh Flutter. |
| Otorisasi dan persistensi | GoTrue dan PostgreSQL lokal digunakan pada kedua skenario integrasi scan. Uji mencakup keluarga dengan atau tanpa delegasi, pencabutan consent sebelum konfirmasi, aktor berbeda, kandidat di luar daftar, kekuatan salah, pengarsipan produk, dan bobot tidak tersedia. Cabang yang memerlukan keluaran OCR tertentu menggunakan pengganti di test terpisah dari uji model nyata. |
| Migrasi dan regresi | Migrasi izin scan berhasil diterapkan. Pengulangan menemukan nol migrasi tertunda. **40 assertion pgTAP lulus**. |
| Pemeriksaan lingkungan | `pip check`, `ruff check .`, `ruff format --check .` dan pemuatan ulang lewat `python -m scripts.prepare_ocr` berhasil. Setelah pengujian, nol akun fixture, obat fixture Phase 5 dan scan label DEMOTEST tersisa. Stack dihentikan dengan backup aktif. |

**Berkas baru**

- [Router scan dan konfirmasi](../app/api/v1/scans.py), [parser unggahan dengan batas byte](../app/scans/upload.py), [prapemrosesan dan adapter EasyOCR](../app/scans/ocr.py), [pencocokan kandidat](../app/scans/matching.py), [model respons dan input](../app/scans/models.py), [persistensi dan konfirmasi](../app/scans/events.py).
- [Migrasi RLS dan delegasi scan](../supabase/migrations/20261123000500_scan_api.sql), [dependensi OCR](../requirements-ocr.txt), [persiapan model](../scripts/prepare_ocr.py), [test pemrosesan dan serialisasi](../tests/test_scans.py), [test integrasi](../tests/test_scans_local.py).

**Berkas diperbarui**

- [Router v1](../app/api/v1/router.py), [pengaturan model](../app/config.py), [dependensi dasar](../requirements.txt), [contoh konfigurasi](../.env.example), [pengecualian cache model](../.gitignore), [ekspektasi OpenAPI](../tests/test_foundation.py).
- [README](../README.md), [kontrak API](api_contract.md#operasi-tersedia-sejak-phase-5), dan dokumen progres ini.

**Keputusan dan keterbatasan.** Server menyimpan teks OCR dan kandidat di event privat. Foto asli hanya diproses selama permintaan. Keputusan akses keluarga memakai izin scan eksplisit pada tautan aktif, dengan nilai awal mati. Pemberian izin melalui aplikasi termasuk pekerjaan linking pada fase berikutnya. Skor kandidat mengukur pembacaan teks nama, dan pengguna memeriksa identitas serta kekuatan sebelum konfirmasi. Perkiraan jumlah kemasan memakai merek yang terbaca. Pemisahan dua kemasan bermerek sama belum teruji. Pengujian memakai label sintetis, tanpa evaluasi akurasi pada foto kamera, data pasien, deployment hosted atau integrasi Flutter.

**Langkah berikutnya.** Phase 6 — Interaction Engine. Periksa cakupan dan asal data aturan sebelum mengimplementasikan keluaran severity. Hasil OCR yang masih menunggu konfirmasi belum layak menjadi masukan obat teridentifikasi.

## 23 November 2026 · Phase 6 — Drug Interaction Engine

**Status COMPLETED pada lingkungan pengembangan lokal.** Keempat severity teruji melalui endpoint dengan GoTrue dan PostgreSQL. Untuk tiga produk sintetis, satu aturan SAFE menghasilkan UNKNOWN karena dua pasangan belum dinilai. Setelah ketiga pasangan mempunyai aturan SAFE yang ditinjau, respons menghasilkan SAFE. Dengan cakupan parsial, temuan CAUTION atau DANGEROUS tetap ditampilkan bersama jumlah pasangan tanpa kesimpulan.

**Data dan batas bukti.** CSV interaksi starter hanya berisi header. Pemeriksaan database lokal sebelum pengembangan menemukan nol aturan aktif. Seluruh aturan yang dipakai untuk pembuktian dibuat sementara dengan sumber berlabel TEST ONLY. Integrasi ini memverifikasi perilaku mesin terhadap bukti yang dimasukkan. Akurasi klinis dan cakupan pada obat nyata belum dievaluasi.

| Operasi | Hasil yang diverifikasi |
|---|---|
| POST /api/v1/interactions/check | Identitas katalog dinormalisasi, duplikat dibuang, urutan pasangan dapat dibalik, dan obat manual atau UUID asing tetap mengurangi cakupan. Respons berisi status, ringkasan, aturan, referensi unik, status alert dan waktu pemeriksaan. |
| GET dan POST /api/v1/admin/rules | Admin dapat mendaftar dan membuat aturan. Sumber, alasan dan dua produk aktif yang berbeda wajib tersedia. Draf tidak digunakan untuk menilai pasangan. Duplikat terbalik menghasilkan 409. |
| PATCH dan DELETE /api/v1/admin/rules/{id} | Perubahan tanpa peninjauan eksplisit menjadi draf. Pembaruan versi produk membatalkan keberlakuan tinjauan lama. Pengarsipan mengeluarkan aturan dari perhitungan. Dua DELETE serentak menghasilkan 204 dengan satu audit pengarsipan. |
| Izin dan riwayat | Pasien hanya memeriksa dirinya. Keluarga memerlukan delegasi scan aktif. Dokter harus terverifikasi dan tertaut aktif. Pencabutan tautan menolak pemeriksaan berikutnya. Mutasi menyimpan aktor serta isi aturan sebelum dan sesudah dalam transaksi yang sama. |

| Verifikasi aktual | Hasil |
|---|---|
| Suite khusus Phase 6 dengan Supabase lokal | **8 lulus dalam 4,24 detik**, termasuk kontrak HTTP untuk keempat severity dan manajemen aturan. |
| Seluruh suite backend, termasuk inferensi EasyOCR nyata | **63 lulus dalam 18,67 detik**, tanpa skip. Enam peringatan berasal dari kuantisasi dan penggunaan memori CPU pada dependensi OCR Phase 5. |
| Migrasi dan pgTAP | Migrasi 20261123000600 berhasil diterapkan. Pengulangan melaporkan nol migrasi tertunda. **40 assertion pgTAP lulus**. |
| Dependensi dan kualitas kode | `pip check`, `ruff check .` dan `ruff format --check .` berhasil. Tidak ada dependensi baru. |
| Pemeriksaan fixture | Setelah suite penuh, kueri menemukan nol akun fixture, obat Phase 6, aturan TEST ONLY dan aturan aktif. Stack lokal dihentikan dengan backup setelah pengulangan suite khusus. |

**Berkas baru**

- [Router pemeriksaan dan admin](../app/api/v1/interactions.py), [model kontrak](../app/interactions/models.py), [perhitungan severity dan ringkasan](../app/interactions/engine.py), [pencocokan pasangan, mutasi dan audit](../app/interactions/rules.py).
- [Migrasi provenance dan RLS](../supabase/migrations/20261123000600_interaction_rules.sql), [test cakupan](../tests/test_interactions.py), [test integrasi kontrak dan akses](../tests/test_interactions_local.py).

**Berkas diperbarui**

- [Registrasi router](../app/api/v1/router.py), [ekspektasi OpenAPI](../tests/test_foundation.py), [README backend](../README.md), [kontrak API](api_contract.md#operasi-interaksi-tersedia-sejak-phase-6) dan dokumen progres ini.

**Keputusan implementasi.** Bukti berlaku untuk pasangan UUID serta versi produk yang ditinjau. Penandaan admin merekam peninjau, waktu dan sumber. Pemeriksaan menilai himpunan obat yang dikirim dan tidak menebak identitas dari nama obat bebas. Alert dokter tidak diterbitkan pada fase ini dan `doctor_alert_triggered` selalu bernilai false. Pengujian dilakukan di Supabase lokal. Frontend, data klinis produksi dan layanan hosted tidak diubah.

**Langkah berikutnya.** Phase 7 — Patient Linking. Gunakan identitas dan kebijakan consent yang sudah tersedia untuk implementasi kode sekali pakai, persetujuan pasien dan pencabutan tautan.

## 23 November 2026 · Phase 7 — Patient Linking

**Status COMPLETED pada Supabase lokal terisolasi.** Dua sesi GoTrue milik keluarga dan dokter mengirim kode dan QR dari undangan yang sama. Test menahan lock token sampai PostgreSQL melaporkan kedua transaksi menunggu. Setelah lock dilepas, tepat satu permintaan menghasilkan 201 dan tautan PENDING. Permintaan lain dan percobaan ulang menerima 409. Endpoint interaksi menolak akses sebelum persetujuan dan sesudah pencabutan.

| Deliverable | Hasil verifikasi |
|---|---|
| Penerbitan, rotasi dan kedaluwarsa | Kode enam digit mempertahankan nol di depan. Penukaran memeriksa jam database setelah mendapat lock. Masa berlaku tepat 900 detik. Dua penerbitan serentak menyisakan satu token aktif. Token lama, kedaluwarsa, terpakai dan QR dengan UUID yang salah ditolak. |
| Penyimpanan dan pembatasan percobaan | Hanya HMAC-SHA-256 disimpan. Kode dan QR tersedia pada respons penerbitan dengan Cache-Control no-store. Metadata pasien dan admin tidak memuat digest atau rahasia yang bisa ditukar. Percobaan keenam dalam 15 menit menghasilkan 429 dan Retry-After. Setelah jendela berakhir, kode yang masih aktif dapat ditukar. |
| Persetujuan dan delegasi | Pasien pemilik dapat menyetujui, menolak atau mencabut. Keluarga memerlukan izin scan tersendiri untuk pemeriksaan interaksi. Dokter PENDING dapat meminta tautan, dan persetujuan menjadi tersedia setelah verifikasi. Menukar token untuk pasangan yang sudah terhubung tidak menghabiskan undangan. |
| Visibilitas dan audit | Peserta dapat membaca daftar tautannya. Pasien lain gagal membaca atau memutuskan tautan tersebut. Pemohon tidak menerima nama pasien sebelum persetujuan atau sesudah pencabutan. Admin mendapat metadata. Retry keputusan identik tidak menggandakan audit. |

| Verifikasi aktual | Hasil |
|---|---|
| Suite khusus linking dengan GoTrue dan PostgreSQL | **10 lulus dalam 9,06 detik**, termasuk tiga skenario integrasi. |
| Suite penuh backend, termasuk OCR nyata | **73 lulus dalam 40,20 detik**, tanpa skip. Enam peringatan berasal dari dependensi EasyOCR/PyTorch saat inferensi CPU. |
| Migrasi dan regresi database | Ketujuh migrasi diterapkan berurutan. Salinan migrasi Phase 7 memiliki SHA-256 yang sama dengan sumber. Pengulangan melaporkan nol migrasi tertunda. **40 assertion pgTAP lulus**. |
| Lingkungan Python | `pip check`, `ruff check .` dan `ruff format --check .` lulus. Tidak ada dependensi paket baru. |
| Pembersihan | Database uji berisi nol akun fixture, token, tautan, dan counter penukaran setelah suite. Stack terisolasi serta salinan konfigurasi dan migrasinya dibersihkan. |

**Berkas baru**

- [Router linking](../app/api/v1/links.py), [model kontrak](../app/linking/models.py), [layanan kode, QR dan persetujuan](../app/linking/service.py), [transaksi, metadata dan pembatasan percobaan](../supabase/migrations/20261123000700_patient_linking.sql).
- [Test kode dan QR](../tests/test_linking.py), [test integrasi akses, consent dan konkurensi](../tests/test_linking_local.py).

**Berkas diperbarui**

- [Registrasi router](../app/api/v1/router.py), [konfigurasi secret](../app/config.py), [contoh environment](../.env.example), [fixture stack lokal](../tests/conftest.py), [pemeriksaan OpenAPI](../tests/test_foundation.py).
- [README backend](../README.md), [kontrak API](api_contract.md#operasi-tersedia-sejak-phase-7), serta dokumen progres ini.

**Keputusan dan batas verifikasi.** Windows menolak bind pada port proyek 55431/55432. Verifikasi memakai stack Supabase baru dengan GoTrue di 15431 dan PostgreSQL di 15432. Migrasi belum diterapkan ke database persisten eldermed-dev atau layanan hosted. Untuk memakai fitur di environment target, sediakan `ELDERMED_LINK_TOKEN_KEY` acak yang sama untuk semua worker. Batas penukaran dihitung per akun. Frontend masih memakai mock yang langsung mengaktifkan tautan dan belum menyediakan layar keputusan pasien. Pengujian backend mencakup payload QR melalui HTTP, tanpa pemindaian kamera fisik.

**Langkah berikutnya.** Phase 8 — Schedule dan Dose. Gunakan status tautan, consent dan verifikasi dokter saat mengimplementasikan akses jadwal serta pencatatan dosis.

## 24 November 2026 · Phase 8 — Schedule & Dose

**Status COMPLETED pada Supabase lokal terisolasi.** Keenam operasi HTTP jadwal dan dosis tersedia. Worker PostgreSQL dapat dipanggil dari proses Python tersendiri. Ketiga exit criteria diuji melalui kalender pasien, otorisasi per sumber jadwal, serta konfirmasi dosis serentak.

| Exit criterion | Bukti |
|---|---|
| Jadwal dan dosis konsisten di zona pasien | Slot Senin 00.05 Asia/Jakarta jatuh pada Minggu 17.05 UTC. Dua Senin dalam rentang inklusif menghasilkan tepat dua dosis setelah proyeksi diulang. Dua kasus DST mencakup jam yang hilang dan jam berulang. Worker mengejar dua dosis lama tanpa aktivitas HTTP dan pengulangan mempertahankan jumlah baris. |
| Hak akses MANUAL dan DOCTOR sesuai sumber | Pasien dan keluarga dengan delegasi eksplisit dapat mengelola MANUAL. Tautan aktif dengan izin scan saja gagal membuat jadwal. Pasien dan keluarga gagal mengubah atau mengarsipkan resep. Dokter penulis dapat merevisinya, sedangkan dokter terverifikasi lain yang tertaut hanya dapat membaca. Pencabutan tautan menghentikan akses keluarga. |
| Konfirmasi tidak dapat digandakan | Dua transaksi HTTP ditahan pada lock baris yang sama. Keduanya mengembalikan ON_TIME dengan timestamp identik dan tepat satu audit. Permintaan awal, terlambat atau berkunci salah menghasilkan 409. Tepat pada menit ke-15, dosis yang belum dikonfirmasi menjadi MISSED. Percobaan ulang setelah arsip mengembalikan hasil final yang sama. |

| Verifikasi aktual | Hasil |
|---|---|
| Suite khusus Phase 8 | **16 lulus dalam 6,69 detik**, mencakup validasi input dan dua skenario integrasi FastAPI, GoTrue serta PostgreSQL. |
| Suite backend penuh dengan OCR nyata | **89 lulus dalam 47,70 detik**, tanpa skip. Enam peringatan berasal dari EasyOCR/PyTorch pada CPU. |
| Migrasi dan pengujian database | Delapan migrasi terpasang, salinan migrasi Phase 8 identik menurut SHA-256, dan pengulangan migrasi menghasilkan nol perubahan. **48 assertion pgTAP lulus**, delapan di antaranya khusus Phase 8. |
| Runtime dan pemeriksaan kode | Entry point `python -m app.schedules.worker --once` keluar dengan kode 0. `pip check`, `ruff check .` dan `ruff format --check .` lulus. Dependensi paket fase sebelumnya mencukupi. |
| Fixture | Setelah seluruh suite, jumlah akun Auth, resep, jadwal dan dosis pada stack uji masing-masing nol. |

**Berkas baru (7)**

- [Endpoint jadwal dan dosis](../app/api/v1/schedules.py), [model masukan dan keluaran](../app/schedules/models.py), [worker dosis](../app/schedules/worker.py).
- [Migrasi proyeksi, delegasi, transaksi dan role worker](../supabase/migrations/20261124000800_schedule_dose.sql), [uji batas waktu dan kalender pgTAP](../supabase/tests/database/phase8.test.sql), [uji validasi](../tests/test_schedules.py), [uji integrasi dan konkurensi](../tests/test_schedules_local.py).

**Berkas diperbarui (9)**

- [Registrasi router](../app/api/v1/router.py), [konfigurasi worker](../app/config.py), [contoh environment](../.env.example), [model persetujuan](../app/linking/models.py), [layanan delegasi](../app/linking/service.py), [test daftar rute OpenAPI](../tests/test_foundation.py).
- [README dan cara menjalankan worker](../README.md#menjalankan-jadwal-dan-dosis-phase-8), [kontrak jadwal dan dosis](api_contract.md#operasi-jadwal-dan-dosis-phase-8), serta dokumen progres ini.

**Keputusan dan batas verifikasi.** Jadwal baru mulai menghasilkan dosis sejak disimpan. Revisi mempertahankan dosis yang sudah memasuki jendela konfirmasi dan mengganti kunci dosis mendatang yang terpengaruh. Verifikasi memakai stack lokal di port 15431/15432. Deployment persisten serta pengujian end-to-end Flutter masih tertunda. Frontend tidak diubah.

**Langkah berikutnya.** Phase 9 — Adherence & Notification menggunakan occurrence aktual untuk riwayat, statistik kepatuhan, pengingat dan notifikasi dosis terlewat. Untuk mengoperasikan Phase 8 di environment target, terapkan migrasi dan jalankan worker sebagai proses terkelola.

## 24 November 2026 · Phase 9 — Adherence & Notifications

**Status COMPLETED pada Supabase lokal terisolasi.** Riwayat, statistik dan notifikasi memakai occurrence tersimpan dari Phase 8. Pengujian memulai worker dengan jadwal kemarin yang belum memiliki occurrence. Setelah dua siklus, ada satu dosis MISSED, satu pesan per penerima yang berhak, dan statistik 0 dari 1. Riwayat tetap tersedia sesudah jadwal diarsipkan.

| Deliverable | Hasil verifikasi |
|---|---|
| Riwayat dan statistik | Rentang 1, 7, dan 28 hari mengikuti kalender pasien. Hasil HTTP dibandingkan dengan ID occurrence di PostgreSQL. Dua ON_TIME dari tiga dosis final menghasilkan 66,7%. Slot batal dan tengah malam esok dikecualikan. Dosis mendatang hari ini muncul di riwayat. pgTAP memeriksa batas Jakarta serta hari DST sepanjang 23 dan 25 jam. |
| Reminder, alert dan pemantauan keluarga | Dua worker serentak mencatat satu reminder untuk pasien saat DUE dan satu alert MISSED per penerima. Retry konfirmasi ON_TIME mempertahankan satu pesan DOSE_TAKEN per penerima. Worker yang menyusul dosis kedaluwarsa langsung mencatat MISSED. |
| Kotak masuk dan status baca | Penerima melihat pesan terbaru dahulu. Membaca satu atau semua pesan dapat diulang. Kotak masuk pasien tetap belum dibaca ketika keluarga menandai pesannya. Setelah tautan dicabut atau verifikasi dokter menjadi PENDING, pesan klinis lama tersembunyi dan kejadian baru hanya mencapai penerima yang masih berhak. |

| Verifikasi aktual | Hasil |
|---|---|
| Tiga skenario integrasi Phase 9 | **3 lulus dalam 7,79 detik**, memakai sesi GoTrue, FastAPI, worker dan PostgreSQL lokal. |
| Suite backend penuh | **92 lulus dalam 51,71 detik**, tanpa skip. Enam peringatan berasal dari dependensi EasyOCR/PyTorch pada uji OCR nyata. |
| Database | Migrasi Phase 9 berhasil diterapkan di atas delapan migrasi sebelumnya. SHA-256 salinan uji cocok dengan migrasi sumber. Pengulangan melaporkan nol migrasi tertunda. **54 assertion pgTAP lulus**, termasuk enam assertion baru. |
| Dependensi dan runtime | `pip check`, `ruff check .` dan `ruff format --check .` lulus. Entry point `python -m app.schedules.worker --once` keluar dengan kode 0. Dependensi Phase 8 mencukupi. |
| Pembersihan | Setelah pengujian, masing-masing terdapat nol akun Auth, jadwal, occurrence dan notifikasi pada database uji. Stack sementara dihentikan dan salinan fixture dibersihkan. |

**Berkas baru (6)**

- [Endpoint riwayat dan statistik](../app/api/v1/adherence.py), [endpoint kotak masuk](../app/api/v1/notifications.py), [pembacaan occurrence bersama](../app/schedules/occurrences.py).
- [Migrasi kalender, notifikasi dan kebijakan akses](../supabase/migrations/20261124000900_adherence_notifications.sql), [test database Phase 9](../supabase/tests/database/phase9.test.sql), [test integrasi HTTP dan worker](../tests/test_monitoring_local.py).

**Berkas diperbarui (8)**

- [Registrasi router](../app/api/v1/router.py), [pembacaan dosis Phase 8](../app/api/v1/schedules.py), [fixture bersama](../tests/conftest.py), [test jadwal](../tests/test_schedules_local.py), [pemeriksaan OpenAPI](../tests/test_foundation.py).
- [README backend](../README.md#menjalankan-kepatuhan-dan-notifikasi-phase-9), [kontrak API](api_contract.md#kepatuhan-phase-9), serta dokumen progres ini.

**Batas verifikasi.** Pesan tersimpan di kotak masuk dengan `delivery_status=QUEUED`. Integrasi FCM/push ke perangkat, deployment persisten dan pengujian end-to-end Flutter belum dilakukan. Saat migrasi, reminder diaktifkan untuk jendela DUE yang masih terbuka. Riwayat dosis yang telah final sebelum migrasi dipertahankan tanpa mengirim alert lama. Frontend tidak diubah.

**Langkah berikutnya.** Phase 10 — Admin Module, mencakup pengelolaan pengguna, verifikasi dokter, aturan obat, rumah sakit mitra dan pembacaan audit sesuai hak admin.

## 24 November 2026 · Phase 10 — Admin Module

**Status COMPLETED pada Supabase lokal terisolasi.** Sembilan operasi admin baru menyediakan pengelolaan pengguna dan RS serta pembacaan audit. Dua operasi publik menyediakan direktori RS bagi pengguna sebelum login. Verifikasi dokter Phase 3, katalog Phase 4 dan aturan obat Phase 6 digunakan kembali.

| Deliverable | Bukti verifikasi |
|---|---|
| Otorisasi admin | Test menelusuri setiap method HTTP pada path OpenAPI `/api/v1/admin/...`. Sesi tanpa token mendapat 401. Pasien, keluarga, dan dokter VERIFIED mendapat 403. Admin yang dinonaktifkan kehilangan akses audit. |
| Manajemen pengguna | GoTrue membuat identitas baru dan backend memasangkan profil dengan UUID Auth. Setelah kegagalan STR duplikat, tidak ada profil parsial. Percobaan yang dikoreksi memakai UUID yang sama dan menghasilkan satu audit pembuatan. Nonaktif, aktif kembali, dan perubahan role diuji dengan sesi yang sudah ada. Dua admin yang serentak saling menonaktifkan menyisakan satu admin aktif. Penonaktifan admin terakhir ditolak. |
| Verifikasi dan referensi klinis | Hanya endpoint verifikasi menerima keputusan VERIFIED atau REJECTED. Perubahan SIP mengembalikan status ke PENDING dan mencatat alasannya pada audit. Perubahan role yang konflik dengan tautan lama menghasilkan 409. Kredensial dan audit tetap konsisten sesudah rollback. |
| RS mitra | RS nonmitra hanya terlihat di daftar admin. Setelah diaktifkan, RS muncul pada pencarian publik berdasarkan spesialisasi. Penghapusan RS dengan referensi dokter ditolak. Setelah referensi dilepas, penghapusan berhasil dan detail publik mengembalikan 404. |
| Audit mutasi | Test memeriksa aktor, role saat kejadian, target, urutan waktu dan filter entitas. Percobaan ulang verifikasi, perubahan RS identik, dan pengulangan nonaktif tidak menggandakan audit. Regresi katalog serta aturan memeriksa audit create/update/delete. Role database backend tidak memiliki hak UPDATE atau DELETE pada log. |

| Verifikasi aktual | Hasil |
|---|---|
| Suite integrasi Phase 10 | **4 lulus dalam 13,29 detik**, termasuk pembuatan akun lewat GoTrue Admin API lokal dan pengujian serentak. |
| Suite backend penuh | **96 lulus dalam 65,03 detik**, tanpa skip, termasuk OCR nyata. Enam peringatan berasal dari EasyOCR/PyTorch pada CPU. |
| Database | Sepuluh migrasi terpasang dari awal di stack uji. SHA-256 migrasi uji cocok dengan sumber dan pengulangan melaporkan nol migrasi tertunda. **60 assertion pgTAP lulus**, termasuk enam pemeriksaan Phase 10. |
| Lingkungan | `pip check`, `ruff check .` dan `ruff format --check .` lulus. Dependensi Python Phase 9 mencukupi. |
| Pembersihan | Kueri akhir menemukan nol akun Auth, profil, entri audit, dan RS tambahan di luar seed pengembangan. Stack uji sementara dihentikan. |

**Berkas baru (6)**

- [Router admin dan direktori publik](../app/api/v1/admin.py), [model kontrak](../app/admin/models.py), [layanan provisioning dan mutasi](../app/admin/service.py).
- [Migrasi admin dan audit](../supabase/migrations/20261124001000_admin_module.sql), [assertion hak akses database](../supabase/tests/database/phase10.test.sql), [test integrasi admin](../tests/test_admin_local.py).

**Berkas diperbarui (8)**

- [Registrasi router](../app/api/v1/router.py), [koneksi direktori dan consent pemilik](../app/auth/profiles.py), [konfigurasi kunci Auth](../app/config.py), [contoh environment](../.env.example), [pemeriksaan OpenAPI](../tests/test_foundation.py).
- [Panduan backend](../README.md#menggunakan-modul-admin-phase-10), [kontrak API](api_contract.md#operasi-admin-phase-10), serta dokumen progres ini.

**Keputusan dan batas verifikasi.** DELETE pengguna menonaktifkan akses ElderMed dan mempertahankan riwayat. Akun baru memakai password acak internal. Consent tetap kosong sampai diisi oleh pemilik profil. Integrasi menggunakan GoTrue, FastAPI dan PostgreSQL lokal. Pengiriman OTP email ke perangkat, deployment persisten dan pengujian Flutter end-to-end belum diverifikasi. Label aktor historis yang tidak tersedia sebelum migrasi tetap null.

**Langkah berikutnya.** Phase 11 — Flutter Integration, dimulai dengan HTTP client bersama, sesi Auth dan adapter repository terhadap kontrak API yang telah diuji.

## 24 November 2026 · Phase 11 — Flutter Integration

**Status COMPLETED pada stack lokal terisolasi.** Sembilan provider menghubungkan Flutter dengan FastAPI dan Supabase Auth. Mock tersedia melalui mode demo eksplisit. Tidak ada migrasi maupun endpoint bisnis baru pada fase ini.

| Deliverable | Verifikasi melalui Flutter |
|---|---|
| HTTP, sesi dan UI | Formulir login menerima kredensial pengguna sintetis, membuka beranda sesuai role pasien, kemudian memuat jadwal tersimpan. Keempat role memperoleh profil masing-masing dari API. Dua pembacaan profil serentak juga berhasil saat sesi perlu diperbarui menggunakan refresh token GoTrue. |
| Katalog, OCR dan interaksi | Admin membuat dan memperbarui produk. Pasien menemukan produk, memperoleh CAUTION untuk pasangan yang ditinjau, mengunggah PNG sintetis ke OCR dan mengonfirmasi kandidat. PostgreSQL berisi satu scan terkonfirmasi. |
| Tautan, resep dan jadwal | Pasien menerbitkan token, keluarga menukarkannya dan menerima 403 saat PENDING. Setelah pasien mengaktifkan delegasi, keluarga membuat dan mengubah jadwal manual. Dokter membuat resep. Sesudah pencabutan, keluarga kembali menerima 403. |
| Dosis, kepatuhan dan notifikasi | Dua konfirmasi dengan kunci yang sama menghasilkan satu waktu minum dan satu audit. Riwayat dan statistik harian dapat dibaca. Anggota keluarga menandai notifikasi dosis terbaca pada kotak masuk miliknya. |
| Admin dan direktori | Admin mengelola data katalog dan aturan, membuat serta menghapus RS mitra, membaca profil dan audit. Pasien membaca detail RS melalui rute direktori publik. |

### Berkas Phase 11

Berkas baru frontend berjumlah 8. [local_network_security.xml](../../Frontend_ElderMed/android/app/src/debug/res/xml/local_network_security.xml), [admin.dart](../../Frontend_ElderMed/lib/data/remote/admin.dart), [api_client.dart](../../Frontend_ElderMed/lib/data/remote/api_client.dart), [auth.dart](../../Frontend_ElderMed/lib/data/remote/auth.dart), [catalog.dart](../../Frontend_ElderMed/lib/data/remote/catalog.dart), [monitoring.dart](../../Frontend_ElderMed/lib/data/remote/monitoring.dart), [link_consent_panel.dart](../../Frontend_ElderMed/lib/features/elderly/presentation/widgets/link_consent_panel.dart), [live_api_test.dart](../../Frontend_ElderMed/test/live_api_test.dart).

Berkas backend yang ditambahkan adalah [test_flutter_local.py](../tests/test_flutter_local.py). Berkas backend yang diperbarui meliputi [README](../README.md), [kontrak API](api_contract.md) dan dokumen progres ini.

Berkas frontend yang diperbarui tercantum menurut direktori.

| Direktori frontend | Berkas |
|---|---|
| `.` | [pubspec.lock](../../Frontend_ElderMed/pubspec.lock), [pubspec.yaml](../../Frontend_ElderMed/pubspec.yaml), [README.md](../../Frontend_ElderMed/README.md) |
| `android/app/src/debug` | [AndroidManifest.xml](../../Frontend_ElderMed/android/app/src/debug/AndroidManifest.xml) |
| `android/app/src/main` | [AndroidManifest.xml](../../Frontend_ElderMed/android/app/src/main/AndroidManifest.xml) |
| `lib/core/router` | [app_router.dart](../../Frontend_ElderMed/lib/core/router/app_router.dart) |
| `lib/data/mock` | [mock_auth_repository.dart](../../Frontend_ElderMed/lib/data/mock/mock_auth_repository.dart), [mock_patient_link_repository.dart](../../Frontend_ElderMed/lib/data/mock/mock_patient_link_repository.dart), [mock_schedule_repository.dart](../../Frontend_ElderMed/lib/data/mock/mock_schedule_repository.dart) |
| `lib/data/providers` | [repository_providers.dart](../../Frontend_ElderMed/lib/data/providers/repository_providers.dart) |
| `lib/domain/models` | [dose_occurrence.dart](../../Frontend_ElderMed/lib/domain/models/dose_occurrence.dart), [link_token.dart](../../Frontend_ElderMed/lib/domain/models/link_token.dart), [patient_link.dart](../../Frontend_ElderMed/lib/domain/models/patient_link.dart) |
| `lib/domain/repositories` | [auth_repository.dart](../../Frontend_ElderMed/lib/domain/repositories/auth_repository.dart), [patient_link_repository.dart](../../Frontend_ElderMed/lib/domain/repositories/patient_link_repository.dart) |
| `lib/features/admin/presentation/providers` | [admin_controller.dart](../../Frontend_ElderMed/lib/features/admin/presentation/providers/admin_controller.dart) |
| `lib/features/admin/presentation/screens` | [admin_drug_form_screen.dart](../../Frontend_ElderMed/lib/features/admin/presentation/screens/admin_drug_form_screen.dart), [admin_rule_form_screen.dart](../../Frontend_ElderMed/lib/features/admin/presentation/screens/admin_rule_form_screen.dart), [admin_shell_screen.dart](../../Frontend_ElderMed/lib/features/admin/presentation/screens/admin_shell_screen.dart) |
| `lib/features/auth/presentation/providers` | [auth_controller.dart](../../Frontend_ElderMed/lib/features/auth/presentation/providers/auth_controller.dart) |
| `lib/features/auth/presentation/screens` | [login_screen.dart](../../Frontend_ElderMed/lib/features/auth/presentation/screens/login_screen.dart) |
| `lib/features/doctor/presentation/providers` | [doctor_controller.dart](../../Frontend_ElderMed/lib/features/doctor/presentation/providers/doctor_controller.dart) |
| `lib/features/doctor/presentation/screens` | [doctor_home_screen.dart](../../Frontend_ElderMed/lib/features/doctor/presentation/screens/doctor_home_screen.dart), [doctor_shell_screen.dart](../../Frontend_ElderMed/lib/features/doctor/presentation/screens/doctor_shell_screen.dart), [doctor_stats_screen.dart](../../Frontend_ElderMed/lib/features/doctor/presentation/screens/doctor_stats_screen.dart) |
| `lib/features/elderly/presentation/providers` | [elderly_controller.dart](../../Frontend_ElderMed/lib/features/elderly/presentation/providers/elderly_controller.dart) |
| `lib/features/elderly/presentation/screens` | [elderly_home_screen.dart](../../Frontend_ElderMed/lib/features/elderly/presentation/screens/elderly_home_screen.dart), [elderly_reminder_screen.dart](../../Frontend_ElderMed/lib/features/elderly/presentation/screens/elderly_reminder_screen.dart), [elderly_shell_screen.dart](../../Frontend_ElderMed/lib/features/elderly/presentation/screens/elderly_shell_screen.dart) |
| `lib/features/elderly/presentation/widgets` | [single_use_link_card.dart](../../Frontend_ElderMed/lib/features/elderly/presentation/widgets/single_use_link_card.dart) |
| `lib/features/family/presentation/providers` | [family_controller.dart](../../Frontend_ElderMed/lib/features/family/presentation/providers/family_controller.dart) |
| `lib/features/family/presentation/screens` | [family_home_screen.dart](../../Frontend_ElderMed/lib/features/family/presentation/screens/family_home_screen.dart), [family_scan_tab.dart](../../Frontend_ElderMed/lib/features/family/presentation/screens/family_scan_tab.dart), [family_shell_screen.dart](../../Frontend_ElderMed/lib/features/family/presentation/screens/family_shell_screen.dart) |
| `lib/features/linking/presentation/screens` | [qr_link_scanner_screen.dart](../../Frontend_ElderMed/lib/features/linking/presentation/screens/qr_link_scanner_screen.dart) |
| `lib/features/notifications/presentation/providers` | [notification_controller.dart](../../Frontend_ElderMed/lib/features/notifications/presentation/providers/notification_controller.dart) |
| `lib/features/notifications/presentation/screens` | [notifications_screen.dart](../../Frontend_ElderMed/lib/features/notifications/presentation/screens/notifications_screen.dart) |
| `lib/features/scan/presentation/providers` | [scan_controller.dart](../../Frontend_ElderMed/lib/features/scan/presentation/providers/scan_controller.dart) |
| `lib/features/scan/presentation/screens` | [drug_result_screen.dart](../../Frontend_ElderMed/lib/features/scan/presentation/screens/drug_result_screen.dart), [scan_medicine_screen.dart](../../Frontend_ElderMed/lib/features/scan/presentation/screens/scan_medicine_screen.dart) |
| `test` | [widget_test.dart](../../Frontend_ElderMed/test/widget_test.dart) |


### Hasil pengujian

| Pemeriksaan | Hasil aktual |
|---|---|
| `pytest -q` dengan Supabase, OCR dan Flutter aktif | **97 lulus dalam 95,70 detik**, tanpa skip. Tujuh peringatan berasal dari EasyOCR/PyTorch pada CPU. Angka ini mencakup satu harness Python yang menjalankan dua skenario Flutter. |
| Pengulangan `tests/test_flutter_local.py` setelah penambahan kasus refresh sesi | **1 harness lulus dalam 44,18 detik**. Kedua skenario Dart memakai jaringan nyata dan provider default tanpa override. Enam peringatan dependensi OCR. |
| `flutter test --no-pub --reporter expanded test/widget_test.dart` | **9 lulus** pada mode demo, mencakup serialisasi model dan delapan uji widget. |
| `flutter analyze --no-pub` | **No issues found**. Resolusi paket Flutter berhasil melalui cache lokal. |
| `supabase test db` | **60 assertion lulus** dari empat berkas pgTAP. |
| `pip check`, `ruff check .`, `ruff format --check .` | Ketiganya lulus. Virtual environment dihubungkan kembali dengan interpreter Python 3.12.14 setelah runtime desktop berganti lokasi. |

Setelah pengulangan terakhir, database uji berisi nol akun Auth, scan, occurrence dan audit. Stack sementara dihentikan dan salinan konfigurasi pengujian dibersihkan.

**Batas verifikasi.** Uji menggunakan Flutter test runner, FastAPI, GoTrue, PostgreSQL dan OCR lokal. Beranda pasien diuji dari formulir login. Alur lintas peran lainnya diuji melalui controller login dan repository produksi. Kamera dan pemindaian QR fisik, alur konfirmasi email dan pemulihan melalui kotak surat, build rilis Android/iOS, dan push perangkat belum diuji. Notifikasi saat ini masuk ke kotak masuk aplikasi. Jam yang ditampilkan menggunakan zona waktu perangkat, sedangkan rentang harian API mengikuti zona pasien. Sesi disimpan di memori, sehingga aplikasi yang dimulai ulang meminta login kembali.

**Langkah berikutnya.** Phase 12 — Final QA dan Deployment. Ulangi smoke test pada perangkat dan environment target menggunakan dua URL layanan dan publishable key, termasuk kamera, pemindaian QR, email dan worker dosis. [Cara menjalankan Flutter](../../Frontend_ElderMed/README.md)

## 25 November 2026 · Phase 12 — Final QA & Deployment

**Status COMPLETED untuk demonstrasi end-to-end pada stack lokal terisolasi.** Backend dapat dipasang dari sumber bersih mengikuti README. Setelah API dimulai ulang, token GoTrue tetap dapat membaca profil dan UUID RS yang sama tetap tersedia. Suite akhir pada 25 November mencakup seluruh uji backend, termasuk harness Flutter dan OCR nyata.

| Pemeriksaan | Bukti |
|---|---|
| Instalasi | Salinan sumber baru, virtualenv CPython 3.12.14 pada Windows x64 dengan system site-packages dinonaktifkan, serta proyek Supabase terisolasi. Dependency QA dan OCR dipasang. Kedua bobot resmi EasyOCR diunduh ke direktori kosong. Preflight kemudian memuatnya secara offline. |
| Migrasi dan otorisasi database | Sepuluh migrasi terpasang dari nol dan pengulangan melaporkan nol migrasi tertunda. Pemeriksaan katalog PostgreSQL 17.12 menemukan **14 dari 14 tabel aplikasi dengan RLS aktif**. **60 assertion pgTAP lulus** pada empat berkas uji. API dan worker juga diuji dengan dua login NOINHERIT yang diberi keanggotaan role masing-masing. |
| Validasi kontrak dan keamanan | OpenAPI memuat **46 operasi pada 36 path**. Tiga operasi publik dan 43 operasi yang memerlukan Bearer diperiksa terhadap kontrak. Dokumentasi respons 422 diselaraskan dengan envelope layanan. Pengujian memastikan nilai secret yang salah tidak muncul di teks exception konfigurasi. Pemeriksaan pola private key, JWT, secret Supabase dan DSN berkredensial pada 161 berkas sumber menghasilkan nol kecocokan. |
| Smoke dan restart | Preflight berhasil dengan konfigurasi server dan gagal dengan exit 1 ketika konfigurasi wajib kosong. Worker `--once` berhasil memakai login khusus. Pada dua proses Uvicorn yang dijalankan bergantian, health dan direktori publik merespons 200, profil tanpa token merespons 401 dengan Bearer challenge. Sesi GoTrue yang sama membaca profil dengan 200 dan UUID RS sintetis tetap dapat diambil setelah restart. |
| Flutter | `flutter analyze --no-pub` melaporkan nol masalah. **9 uji kontrak dan widget lulus**. Harness lintas aplikasi di dalam pytest menjalankan dua skenario tambahan dengan provider nyata, mencakup login UI, operasi empat role, OCR, pencabutan persetujuan dan idempotensi dosis. |
| Regresi akhir | `python -m pytest -q --tb=short` dengan Supabase, OCR dan Flutter aktif menghasilkan **98 lulus dalam 102,48 detik**, tanpa skip atau gagal. Tujuh peringatan berasal dari EasyOCR/PyTorch pada CPU. Sebelum pengujian, 69 berkas Python dan SQL aplikasi, skrip, migrasi, dan tes di salinan QA cocok dengan sumber proyek. |
| Dependency dan kualitas kode | `pip check` dan `ruff check app scripts tests` lulus. `ruff format --check app scripts tests` menyatakan 54 berkas sesuai format. Instalasi ulang dengan constraints dan indeks dinonaktifkan menerima dependency yang sudah terpasang. |

**Berkas baru (3).** [Panduan deployment, staging dan pemulihan](deployment.md), [pemeriksaan preflight dan smoke](../scripts/check_deployment.py), serta [constraints dependency QA Windows/Python 3.12](../constraints-qa-win312.txt).

**Berkas diperbarui (7).** [README](../README.md), [contoh environment](../.env.example), [pengaturan redaksi error](../app/config.py), [skema error router](../app/api/v1/router.py), [uji kontrak dan redaksi](../tests/test_foundation.py), [kontrak API](api_contract.md), dan dokumen progres ini. Perubahan sumber fase ini berada di backend.

**Batas verifikasi.** Demo diuji di Windows lokal, dengan GoTrue, PostgreSQL, OCR CPU dan data sintetis. Staging/produksi hosted, uji beban, pemulihan backup target, perangkat fisik dan build rilis Android/iOS, pengiriman email dan push belum diverifikasi. Cakupan obat, akurasi OCR klinis dan aturan interaksi untuk penggunaan pasien memerlukan peninjauan klinis. [Panduan rilis](deployment.md)

**Penutupan.** Setelah regresi akhir, kueri baca-saja menemukan nol akun Auth, profil, scan, dosis, audit, dan login PostgreSQL sementara pada kategori fixture yang diperiksa. Stack Supabase uji dihentikan. Langkah setelah Phase 12 adalah menjalankan panduan rilis pada target staging yang dipilih, lalu menguji perangkat fisik, pengiriman email dan pemulihan backup dengan konfigurasi target.
