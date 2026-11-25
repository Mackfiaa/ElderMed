# Kontrak API ElderMed

**Kontrak rilis Phase 12.** Skema runtime tersedia di `GET /openapi.json`. Pengujian memeriksa 46 operasi pada 36 path, termasuk health. Tiga operasi publik adalah health serta daftar dan detail RS mitra. Seluruh 43 operasi lainnya mendeklarasikan HTTP Bearer. FastAPI mengembalikan dan mendokumentasikan error validasi 422 dengan field `code`, `message`, `data: null`, dan `request_id`. Gunakan bagian “tersedia sejak Phase …” dan integrasi Phase 11 untuk implementasi saat ini. Paragraf draf berikut menyimpan konteks audit awal. [Verifikasi rilis](deployment.md)

**Draf untuk integrasi Flutter · 23 November 2026.** Setiap baris memetakan satu method Dart. Kolom HTTP adalah rancangan, termasuk pilihan verb, nama query dan status. Bukti yang sudah ada adalah signature repository, serializer, konstanta path dan pemanggil UI. [Analisis dan kamus model](frontend_contract_analysis.md) · [Arsitektur dan batas otoritas](architecture.md)

## Cara membaca kontrak

- Semua path relatif terhadap usulan `/api/v1`. Flutter menyimpan URL placeholder berakhiran `/v1`. Konfigurasi adapter harus memilih satu base dan menambahkan path tepat sekali. Untuk RS gunakan `/partner-hospitals`, sesuai konstanta Dart. Belum ada kebutuhan alias yang terbukti.
- **Publik** berarti dapat dipanggil sebelum login. Semua baris HTTP lainnya memerlukan Bearer JWT Supabase tervalidasi, profil aktif dan izin pada objek. **Pasien** berarti `orang_tua` untuk dirinya sendiri. **Pemantau** berarti `anak` atau `dokter` dengan tautan `ACTIVE` ke pasien. **Delegasi** berarti keluarga aktif dengan izin operasi terkait yang masih perlu disepakati. **Penulis resep** berarti dokter `VERIFIED`, tertaut aktif, dan pemilik resep untuk mutasi resep yang sudah ada. Admin tidak memperoleh akses klinis lintas pasien melalui endpoint umum.
- JSON sukses memakai `ApiResponse<T>` dengan `code` numerik selaras dengan HTTP, `message`, `data` dan `request_id` untuk penelusuran. Tipe sesudah kode sukses di tabel adalah isi `data`. `T[]` berarti array langsung, `T?` dapat bernilai null, `204` tanpa body dipetakan ke Dart `void`. Adaptor Supabase memiliki format transport sendiri. ID adalah string opak. Field wire, tipe, nullability dan enum persisnya ada di kamus model.
- Untuk **setiap** route, error mengikuti envelope yang sama, misalnya `{"code":403,"message":"Anda tidak memiliki akses ke pasien ini.","data":null,"request_id":"req-example"}`. Berlaku sesuai operasi: 401 sesi hilang/kedaluwarsa, 403 role/consent/akun, 404 resource tidak terlihat atau tidak ada, 422 input/rentang/enum tidak valid, 409 konflik versi, duplikasi atau transisi, 429 pembatasan percobaan, 5xx kegagalan layanan. Adapter mengubah 404 menjadi null hanya untuk pencarian detail yang nullable. Respons daftar kosong adalah 200 dengan `[]`. Pesan kepada pengguna tidak memuat detail internal.
- Query ditandai `?` pada path. Kolom masukan lain berarti body JSON kecuali disebutkan berbeda. Identitas aktor/penerima implisit berasal dari sesi. Daftar mutasi di bawah memakai proyeksi input yang dijabarkan setelah tabel. Field tampilan dan otoritas pada model baca tidak otomatis dapat ditulis.

## AuthRepository · sesi, registrasi dan admin

### Operasi tersedia sejak Phase 3

Ketiga path di bawah memerlukan Bearer access token Supabase. Data respons sukses adalah UserProfile dengan field snake_case dan objek doctor_credential untuk dokter. Setiap respons aplikasi memuat request_id.

| HTTP | Perilaku yang diimplementasikan |
|---|---|
| GET /api/v1/auth/me | 200 untuk profil aktif berdasarkan subjek sesi. Sesi valid tanpa profil menerima 404 untuk melanjutkan onboarding. Profil nonaktif menerima 403. |
| POST /api/v1/auth/register-profile | 201 pada pembuatan, 200 untuk payload ter-normalisasi yang identik, 409 bila profil berbeda atau email/STR bentrok. Identitas memerlukan email terverifikasi di Supabase. Registrasi dibatasi ke orang_tua, anak, dan dokter. Field asing, role admin, atau input dokter yang kurang lengkap menerima 422. |
| PATCH /api/v1/admin/users/{id}/verification | Hanya admin aktif dapat mengirim `{"verification_status":"VERIFIED"}` atau REJECTED. Target harus memiliki profil dan kredensial dokter (404 jika tidak ditemukan). Hasil 200 memuat profil dokter. Perubahan status dan audit tersimpan satu transaksi; pengulangan hasil yang sama tidak menggandakan audit. |

Contoh body registrasi anak:

```json
{"role":"anak","name":"Pengguna Contoh","phone":"081234567890","family_relation":"Anak","timezone":"Asia/Jakarta","consent_accepted_at":"2026-11-23T09:00:00+07:00"}
```

Timestamp consent harus menyertakan offset dan sudah terjadi. Adapter Dart perlu menyerialkan instant UTC atau offset eksplisit. Telepon profil adalah kontak; verifikasi kepemilikan nomor untuk login mengikuti Supabase Auth. Untuk dokter, kirim str_number, sip_number dan hospital. partner_hospital_id opsional harus menunjuk mitra terverifikasi. Status dokter baru PENDING. Klien mengirim email/password ke Supabase Auth, bukan ke operasi profil. Kredensial Bearer hilang atau tidak sah menghasilkan 401. Gangguan layanan identitas/database dapat menghasilkan 503.

### Pemetaan repository dari audit

| Method Flutter | Transport | Akses | Masukan | Hasil |
|---|---|---|---|---|
| `getCurrentUser` | GET /auth/me | Pemilik sesi | Sesi lokal kosong → null tanpa HTTP | 200 UserProfile |
| `login` | Supabase Auth lalu GET /auth/me | Publik → pemilik sesi | identifier email/HP, password | Sesi SDK → UserProfile |
| `demoLogin` | Lokal, build demo | Fixture empat role | role | UserProfile fixture |
| `register` | Supabase signup lalu POST /auth/register-profile | Publik → identitas tervalidasi | RegistrationRequest dibagi antara Auth dan profil | 201 UserProfile, pengulangan identik 200 |
| `requestPasswordReset` | Supabase Auth | Publik | identifier email/HP, kanal pemulihan perlu keputusan | void, hasil generik |
| `logout` | Supabase sign-out | Pemilik sesi | sesi saat ini | void |
| `listAllUsers` | GET /admin/users?role= | Admin | filter role opsional | 200 UserProfile[] |
| `createUserAsAdmin` | POST /admin/users | Admin | field profil dan email untuk provisioning GoTrue | 201 UserProfile |
| `updateUserProfile` | PATCH /admin/users/{id} | Admin | field profil yang berubah | 200 UserProfile |
| `updateDoctorVerification` | PATCH /admin/users/{id}/verification | Admin | verification_status, target dokter | 200 UserProfile dengan doctor_credential |
| `deleteUser` | DELETE /admin/users/{id} | Admin | id target | 204 |

**RegistrationRequest.** Dart mewajibkan `role, name, email, phone, password, consentAcceptedAt`. Default `timezone=Asia/Jakarta`. Opsional `familyRelation, strNumber, sipNumber, hospital, partnerHospitalId, specialization`. DTO ini tidak memiliki serializer HTTP. Usulan body profil menggunakan `role, name, phone, consent_accepted_at, timezone, family_relation, str_number, sip_number, hospital, partner_hospital_id, specialization` sesuai role. Email dan password diproses oleh SDK identitas. Email profil berasal dari identitas tervalidasi. Nomor kontak tambahan perlu status verifikasi sebelum dipakai sebagai identifier login. Dokter wajib STR, SIP, nama RS dan mulai PENDING. Pembuatan profil harus bisa dilanjutkan setelah verifikasi email/HP atau kegagalan sementara. Sesi yang sah tanpa profil memerlukan jalur penyelesaian onboarding terpisah dari 401.

### Operasi admin Phase 10

Semua path `/admin/...` memerlukan Bearer token dan profil admin aktif. Sesi hilang menghasilkan 401. Profil nonadmin atau nonaktif menghasilkan 403. Router memakai format respons API biasa, kecuali DELETE berhasil yang mengembalikan 204 tanpa body.

| Operasi | Kontrak yang diterapkan |
|---|---|
| `GET /admin/users?role=` | Filter role opsional. Hasil mencakup akun nonaktif dan kredensial dokter jika ada, terurut menurut nama lalu ID. |
| `POST /admin/users` | Field wajib `name, email, phone, role`. Opsional `timezone, is_active, family_relation`. Khusus dokter, kirim `str_number, sip_number, hospital`, serta `partner_hospital_id, specialization` bila tersedia. Role mengikuti empat nilai Flutter. Hasil 201 UserProfile. Duplikasi profil atau STR menghasilkan 409. |
| `PATCH /admin/users/{id}` | Kirim hanya field yang berubah. Perubahan email harus cocok dengan identitas Auth yang sama. Perubahan role yang bertentangan dengan referensi riwayat menghasilkan 409 dan di-rollback. Perubahan kredensial mengembalikan dokter ke PENDING. |
| `DELETE /admin/users/{id}` | Menonaktifkan profil ElderMed. Sesi berikutnya ditolak dan riwayat tetap dapat diaudit. Pengulangan mengembalikan 204. PATCH dapat mengaktifkan kembali akun. Penonaktifan atau penurunan role admin aktif terakhir menghasilkan 409. |
| Verifikasi, katalog dan aturan | Gunakan endpoint verifikasi dokter Phase 3, mutasi katalog Phase 4 dan aturan interaksi Phase 6. Verifikasi dokter menerima VERIFIED atau REJECTED. Perubahan status, katalog, dan aturan dapat diperiksa lewat endpoint audit. |
| `GET /admin/partner-hospitals`, `POST /admin/partner-hospitals`, `PATCH/DELETE /admin/partner-hospitals/{id}` | Admin melihat semua RS dan dapat mengubah status kemitraan. POST mengembalikan 201 dan PATCH 200 dengan PartnerHospital. DELETE menghapus RS yang tidak dirujuk (204). Referensi kredensial dokter menghasilkan 409. UUID tidak dikenal menghasilkan 404. |
| `GET /partner-hospitals`, `GET /partner-hospitals/{id}` | Direktori publik menampilkan RS dengan `is_verified_partner=true`. Detail tersembunyi menghasilkan 404. Daftar publik dan admin menerima `query` opsional, cocok substring nama, kota atau spesialisasi tanpa membedakan kapitalisasi. |
| `GET /admin/audit-logs?entity=` | Filter nama entitas dengan kecocokan persis, misalnya `profiles`, `doctor_credentials`, `drugs`, `drug_interaction_rules`, atau `partner_hospitals`. Hasil terurut menurut timestamp lalu ID, terbaru dahulu. Nama dan role aktor dicatat saat kejadian. Pada baris sebelum migrasi, kedua label dapat bernilai null. |

**Provisioning dan consent.** Backend memetakan email ke identitas GoTrue terverifikasi atau identitas yang sebelumnya dibuat oleh provisioning server. Untuk email baru, backend membuat identitas dengan password acak melalui Admin API. Proses Auth dan transaksi profil terpisah. Jika penyimpanan profil gagal, kiriman yang telah dikoreksi dapat melanjutkan dengan UUID Auth yang sama. Kegagalan layanan atau konfigurasi Auth yang belum tersedia menghasilkan 503. Endpoint tidak menerima password, status verifikasi dokter, ID buatan klien, atau persetujuan yang diisikan admin. Untuk profil pasien, keluarga dan dokter yang diprovisikan, pemilik dapat mencatat persetujuan pertama melalui `POST /auth/register-profile` dengan detail profil yang sesuai dan waktu consent aktual.

## DrugRepository dan InteractionRepository · katalog, pemeriksaan dan aturan

### Katalog tersedia sejak Phase 4

Kelima operasi katalog pada tabel berikut memakai base `/api/v1`. Semua profil aktif dapat membaca katalog. Mutasi memerlukan profil admin aktif.

- `GET /drugs` mengembalikan seluruh obat aktif. Parameter opsional `query` mencari potongan teks pada merek, nama generik atau kekuatan tanpa membedakan kapital. Spasi tepi diabaikan. Karakter `%` dan `_` diperlakukan sebagai teks biasa. Hasil diurutkan menurut merek, nama generik, kekuatan, lalu ID. Pencarian tanpa hasil mengembalikan `200` dengan `data: []`.
- `GET /drugs/{id}` mengembalikan satu objek `Drug`. ID yang valid tetapi tidak ada atau sudah diarsipkan menghasilkan `404`, termasuk bagi admin.
- `POST /admin/drugs` memerlukan `generic_name`, `brand`, `strength`, `form`, `active_ingredients`, `description` dan `source`. Teks wajib berisi karakter setelah spasi tepi dibuang. Bahan aktif harus berisi sedikitnya satu elemen. Field opsional adalah `variant`, `benefits`, `side_effects`, `usage_notes`, `tts_script` dan boolean `is_verified` (default `false`). Server mengembalikan `201` dengan UUID baru, `version: 1` dan `verified_at` sesuai penandaan admin.
- `PATCH /admin/drugs/{id}` menerima versi yang terakhir dibaca dan sedikitnya satu field perubahan, misalnya `{"version":2,"variant":null}`. Field yang tidak dikirim mempertahankan nilainya. Kirim `null` untuk menghapus varian, catatan penggunaan atau skrip TTS, dan `[]` untuk mengosongkan manfaat atau efek samping. Penandaan `is_verified: true` mencatat waktu server, dan `false` mengosongkannya. Update berhasil mengembalikan objek lengkap dan menaikkan versi satu tingkat. Versi usang menghasilkan `409`. Body tidak valid atau berisi field asing menghasilkan `422`.
- `DELETE /admin/drugs/{id}` mengarsipkan obat dan mengembalikan `204` tanpa body. Jadwal aktif atau aturan interaksi aktif yang merujuk obat menghasilkan `409`. Referensi historis dipertahankan. Pengulangan arsip menghasilkan `204`, dan UUID yang tidak dikenal menghasilkan `404`. Setiap mutasi berhasil yang mengubah data mencatat aktor dari sesi, aksi, ID obat dan versi di transaksi yang sama.

### Operasi interaksi tersedia sejak Phase 6

`POST /api/v1/interactions/check` menerima `patient_id` dan array string `medicine_ids`. Pasien aktif dapat memeriksa dirinya. Untuk keluarga, pasien harus memberikan tautan aktif dengan `can_scan=true`. Dokter harus berstatus `VERIFIED` dan memiliki tautan aktif ke pasien. Sesi hilang menghasilkan 401, akses lintas pasien tanpa izin menghasilkan 403.

Kirim semua identitas obat yang ingin dibandingkan. Flutter membentuk himpunan tersebut dari obat pilihan dan jadwal pasien. Backend merapikan UUID dan membuang duplikat sambil mempertahankan urutan pertama. ID manual yang belum terpetakan, UUID tidak dikenal, dan obat arsip tetap diperhitungkan sebagai kekurangan cakupan. Backend memeriksa pasangan produk tanpa membedakan urutan. Daftar kosong atau satu obat unik menghasilkan 200 dengan `UNKNOWN`.

| Bukti dari pasangan obat | Nilai `status` |
|---|---|
| Sedikitnya satu aturan berlaku menyatakan DANGEROUS | DANGEROUS |
| Ada aturan CAUTION dan tidak ada aturan DANGEROUS yang berlaku | CAUTION |
| Ada sedikitnya satu pasangan dan setiap pasangan mempunyai aturan SAFE yang berlaku | SAFE, terbatas pada pasangan produk yang dikirim dan sumber yang ditinjau |
| Kombinasi lain, termasuk aturan UNKNOWN atau cakupan parsial yang hanya memuat SAFE | UNKNOWN |

`data.rules` berisi aturan cocok beserta alasan, sumber, tanggal tinjauan, nama kedua produk dan rekomendasi bila tersedia. `references` hanya memuat sumber aturan yang digunakan, tanpa duplikasi. `summary_message` mencantumkan jumlah pasangan tanpa kesimpulan jika cakupan belum lengkap. `checked_at` memakai waktu server. Pemeriksaan Phase 6 tidak mengirim notifikasi, sehingga `doctor_alert_triggered` bernilai `false` untuk semua severity.

Admin aktif mengelola aturan melalui `/api/v1/admin/rules`. GET mengembalikan daftar aturan aktif termasuk draf. POST memerlukan `drug_a_id`, `drug_b_id`, `severity`, `rationale`, dan `source`. `recommendation` opsional. Kirim boolean `is_reviewed: true` hanya setelah peninjau memeriksa bukti untuk pasangan produk dan severity tersebut. Server mencatat identitas admin dari sesi, waktu tinjauan dan versi kedua produk. Pembuatan standar menyimpan draf. POST yang berhasil mengembalikan 201.

PATCH pada `/{id}` menerima sedikitnya satu perubahan dan mengembalikan 200. Setiap PATCH memerlukan penandaan eksplisit untuk mempertahankan status ditinjau. Perubahan versi katalog atau ketiadaan bukti peninjauan pada aturan lama juga mengeluarkan aturan dari perhitungan sampai ditinjau kembali. Respons aturan memakai `reviewed_at: null` bila tinjauan belum berlaku. DELETE mengarsipkan aturan dan mengembalikan 204, termasuk saat diulang. Mutasi dan audit sebelum/sesudah disimpan dalam satu transaksi. Pasangan kembar dengan urutan terbalik menghasilkan 409. Obat yang sama, produk nonaktif/tidak dikenal, sumber kosong atau field server yang dikirim klien menghasilkan 422.

### Pemetaan repository dari audit

| Method Flutter | Transport | Akses | Masukan | Hasil |
|---|---|---|---|---|
| `getDrugs` | GET /drugs?query= | Semua role login | pencarian opsional merek/generik/kekuatan | 200 Drug[] |
| `getDrugById` | GET /drugs/{id} | Semua role login | id | 200 Drug atau 404 → null |
| `createDrug` | POST /admin/drugs | Admin | input obat | 201 Drug |
| `updateDrug` | PATCH /admin/drugs/{id} | Admin | perubahan input obat, versi untuk kontrol konflik | 200 Drug, version naik |
| `deleteDrug` | DELETE /admin/drugs/{id} | Admin | id, periksa referensi aktif | 204 atau 409 |
| `checkInteractions` | POST /interactions/check | Pasien, delegasi scan, dokter terverifikasi tertaut | patient_id, medicine_ids string[] | 200 InteractionCheckResponse |
| `getAllRules` | GET /admin/rules | Admin | — | 200 DrugInteractionRule[] |
| `createRule` | POST /admin/rules | Admin | input aturan | 201 DrugInteractionRule |
| `updateRule` | PATCH /admin/rules/{id} | Admin | perubahan input aturan | 200 DrugInteractionRule |
| `deleteRule` | DELETE /admin/rules/{id} | Admin | id | 204 |

Input obat mencakup `generic_name, brand, variant, strength, form, active_ingredients, description, benefits, side_effects, usage_notes, tts_script, source` dan penandaan verifikasi yang diotorisasi. Server menetapkan ID, waktu verifikasi dan versi. Input aturan memuat `drug_a_id, drug_b_id, severity, rationale, source, recommendation`, dengan waktu peninjauan dan nama obat diisi server. Pasangan berbeda, tanpa membedakan urutan. Flutter mengirim himpunan ID jadwal aktif ditambah obat yang dipilih. Satu ID unik merupakan input UI yang sah dan menghasilkan UNKNOWN. Coverage seluruh pasangan dan sumber wajib diperiksa sebelum SAFE. `doctor_alert_triggered` perlu merefleksikan alert yang benar-benar dicatat.

## ScanRepository · satu kemasan

### Operasi tersedia sejak Phase 5

Kedua path di bawah memakai prefix `/api/v1` dan memerlukan Bearer token. Pasien aktif dapat memindai untuk dirinya. Untuk keluarga, kirim UUID pasien dengan tautan `ACTIVE` dan izin `can_scan=true`. Izin scan awalnya mati pada tautan baru maupun lama. Pemeriksaan akses berlaku kembali saat konfirmasi. Dokter dan admin tidak memiliki operasi scan pada kontrak ini.

- `POST /ai/recognize` menerima multipart dengan satu bagian biner bernama `file`. Field teks `patient_id` opsional bagi pasien sendiri dan wajib bagi keluarga. Server memeriksa format JPEG/PNG/WebP, kesesuaian MIME dengan isi, ukuran maksimum 8.000.000 byte, maksimum 20 juta piksel, dan satu frame. Hasil dirotasi sesuai EXIF, dikonversi ke RGB dan diperkecil hingga 1.800 piksel pada sisi terpanjang.
- Respons `200` menyimpan satu event. `RETAKE_REQUIRED` meminta foto ulang jika gambar terlalu kecil, kontras terlalu rendah, OCR tidak cukup terbaca, atau beberapa merek katalog terdeteksi. `FALLBACK_CATALOG` mengarahkan ke katalog bila teks terbaca tanpa produk yang cocok. `PENDING_CONFIRMATION` selalu meminta pengguna memeriksa kandidat, termasuk ketika hanya satu kandidat. Kandidat memakai UUID obat aktif dari Supabase dan field model Flutter. Foto asli tidak disimpan, sehingga `image_path` bernilai `null`.
- Pencocokan menggunakan nama merek utuh atau baris nama generik, serta kekuatan dan varian yang terbaca. Ambang confidence blok OCR adalah 0,5. Nilai `confidence` kandidat berasal dari blok teks nama yang mendukung kandidat tersebut. Nilai ini mengukur pembacaan teks. `package_count_detected` adalah perkiraan berdasarkan teks merek dan kecocokan katalog. Dua kemasan bermerek sama dapat lolos sebagai satu. Minta pengguna mengambil foto satu kemasan.
- `POST /scans/{id}/confirm` menerima JSON `patient_id`, `drug_id`, dan `strength`. Hanya pemilik scan yang masih berizin dapat memilih kandidat. Server memeriksa label dan kekuatan terhadap snapshot kandidat dan katalog aktif, lalu merekam pilihan serta audit dalam satu transaksi. Respons `200` memuat `CONFIRMED`, kandidat terpilih, dan `needs_confirmation=false`. Retry identik mengembalikan hasil tersimpan. Pilihan berbeda sesudah konfirmasi, obat berubah/diarsipkan, atau status awal yang tidak dapat dikonfirmasi menghasilkan `409`.
- Kesalahan memakai envelope standar. Sesi tidak sah menghasilkan `401`, izin pasien tidak cukup `403`, scan yang tidak dapat diakses aktor `404`, batas unggahan/resolusi `413`, format/MIME `415`, dan gambar rusak atau form tidak valid `422`. Model tidak tersedia, kegagalan inferensi, atau worker OCR sibuk menghasilkan `503` tanpa menyimpan prediksi.

| Method Flutter | Transport | Akses | Masukan | Hasil |
|---|---|---|---|---|
| `recognizeSinglePackage` | POST /ai/recognize | Pasien atau delegasi scan | multipart `file` satu gambar, patient_id sesuai target | 200 ScanRecognizeResponse, 413 ukuran, 415 format, 422 isi tidak valid |
| `confirmScan` | POST /scans/{id}/confirm | Aktor scan yang masih berhak atas pasien | drug_id, strength, patient_id | 200 ScanRecognizeResponse berstatus CONFIRMED, 409 jika konflik |

Interface menerima `imagePath`, serta `patientId, actorId, debugScenario` opsional. Controller mengisi ketiganya. Adapter membuka file nyata, mengirim byte dan menghilangkan parameter demo. Server menentukan aktor dan memverifikasi target, kandidat serta kecocokan kekuatan obat. Kualitas buruk atau katalog kosong merupakan hasil domain 200 dengan status yang dapat ditampilkan UI. Konfirmasi identik dapat diulang. Jalur pilih katalog manual melakukan lookup dan cek interaksi tanpa scan_id.

## PatientLinkRepository · kode, QR dan persetujuan

### Operasi tersedia sejak Phase 7

Semua path pada tabel memakai base `/api/v1`. Identitas pasien penerbit, penukar, dan pemilik keputusan selalu berasal dari sesi aktif. Admin dapat membaca daftar administratif.

- Pasien menerbitkan kode melalui POST tanpa body. Respons 201 memakai `Cache-Control: no-store`. `display_code` adalah string enam digit dan `qr_payload` memakai bentuk `eldermed://link?token=<uuid>&code=<enam-digit>&single_use=true`. Keduanya hanya tersedia pada respons penerbitan. Kode berlaku 15 menit menurut jam PostgreSQL. Rotasi langsung membatalkan undangan sebelumnya. Pengambilan ulang hanya memberi metadata. Field tambahan `invalidated_at` menunjukkan waktu pembatalan. Adapter perlu menggunakannya saat menampilkan riwayat.
- Anak atau dokter mengirim `{"code_or_qr_payload":"<kode atau QR>","relation":"<hubungan>"}`. Kode dengan format tiga digit, tanda hubung dan tiga digit juga diterima. Penukaran sukses mengembalikan 201 dan `PENDING`. Kedua bentuk undangan memakai token yang sama. QR harus memiliki UUID dan kode yang cocok. Token tidak dapat dipakai pada atau sesudah `expires_at`. Percobaan dengan kode salah, terpakai, kedaluwarsa, dibatalkan, atau pasangan yang sudah memiliki tautan terbuka menerima 409 dengan pesan yang sama.
- PostgreSQL membatasi lima percobaan penukaran per akun dalam jendela 15 menit, termasuk percobaan sukses. Percobaan berikutnya menerima 429 beserta `Retry-After` dalam detik. Batas ini berlaku di seluruh worker yang memakai database sama.
- Pasien meninjau nama pemohon, peran, relasi, dan rumah sakit dokter melalui GET /links. Pemohon hanya melihat nama pasien pada tautan aktif saat hak bacanya berlaku. Hanya pasien pemilik yang dapat mengirim PATCH, misalnya `{"consent_status":"ACTIVE","can_scan":true}` untuk menyetujui keluarga dengan delegasi scan. Persetujuan tanpa delegasi memberi akses pemantauan sesuai kebijakan yang ada. Pasien dapat mengubah `can_scan` pada tautan keluarga yang sudah aktif. Persetujuan untuk dokter mensyaratkan profil aktif dengan kredensial VERIFIED.
- Transisi yang tersedia adalah PENDING → ACTIVE, PENDING → REJECTED, dan ACTIVE → REVOKED. Mengulangi keputusan yang sama mempertahankan hasil. REJECTED dan REVOKED bersifat terminal. Untuk membuat permintaan baru, gunakan undangan baru. Pencabutan juga menonaktifkan delegasi scan. Field `can_scan` merupakan tambahan respons untuk membedakan akses pemantauan dan delegasi.

| Method Flutter | Transport | Akses | Masukan | Hasil |
|---|---|---|---|---|
| `generateSingleUseToken` | POST /link-tokens | Pasien | pasien dari sesi | 201 LinkToken dengan display_code dan qr_payload sekali |
| `getLatestToken` | GET /link-tokens/latest | Pasien | pasien dari sesi | 200 LinkToken? termasuk metadata token terpakai/kedaluwarsa |
| `getActiveToken` | GET /link-tokens/active | Pasien | pasien dari sesi | 200 LinkToken? metadata |
| `consumeToken` | Internal di transaksi POST /links, simulator lokal | Layanan penukaran | tokenId, pengikat aktor | LinkToken, tidak ada route konsumsi mandiri |
| `linkByToken` | POST /links | Anak/dokter login | code_or_qr_payload, relation | 201 PatientLink PENDING, 409 konflik, 429 pembatasan |
| `getLinksForUser` | GET /links | Peserta tautan | userId Dart → sesi | 200 PatientLink[] |
| `getAllLinks` | GET /admin/links | Admin | — | 200 PatientLink[] |
| `getAllTokens` | GET /admin/link-tokens | Admin | — | 200 LinkToken[] metadata, terbaru dahulu |
| `updateConsentStatus` | PATCH /links/{id}/consent | Pasien pemilik | consent_status, transisi valid | 200 PatientLink |

`linked_user_id` dan `linked_role` diturunkan dari identitas. Konsumsi dan pembuatan tautan harus satu transaksi. Enam digit disimpan sebagai string agar nol di depan terjaga. Data baca admin dan histori tidak mengandung kode, QR aktif atau hash asli. Dart mentolerir `code_hash` absen. Lihat kebutuhan perubahan tampilan QR dan persetujuan di analisis.

## ScheduleRepository · jadwal, dosis dan kepatuhan

| Method Flutter | Transport | Akses | Masukan | Hasil |
|---|---|---|---|---|
| `getSchedules` | GET /schedules?patient_id= | Pasien/pemantau | patient_id | 200 Schedule[] aktif, dengan schedule_times |
| `createSchedule` | POST /schedules | Pasien/delegasi MANUAL, penulis resep DOCTOR | input jadwal | 201 Schedule |
| `updateSchedule` | PATCH /schedules/{id} | Pasien/delegasi MANUAL, penulis resep DOCTOR | perubahan input jadwal | 200 Schedule |
| `deleteManualSchedule` | DELETE /schedules/{id} | Pasien, delegasi hanya bila diizinkan | id jadwal MANUAL | 204 |
| `deleteDoctorSchedule` | DELETE /schedules/{id} | Penulis resep | id jadwal DOCTOR | 204 |
| `getDoseOccurrences` | GET /dose-occurrences?patient_id=&start_date=&end_date= | Pasien/pemantau | interval instant, mock inklusif kedua ujung | 200 DoseOccurrence[] urut due_at |
| `markDoseTaken` | POST /dose-occurrences/{id}/taken | Pasien | idempotency_key, timestamp | 200 DoseOccurrence terkini, 409 jika belum waktunya/konflik |
| `markDoseMissed` | Internal worker, adapter membaca ulang GET /dose-occurrences | Layanan, baca oleh pasien | occurrenceId, idempotencyKey pada mock | DoseOccurrence aktual, bukan mutasi publik |
| `triggerDemoReminderOccurrence` | Lokal, build demo | Fixture pasien | patientId | DoseOccurrence DUE sintetis |
| `getAdherenceHistory` | GET /adherence/history?patient_id=&range= | Pasien/pemantau | patient_id, range | 200 DoseOccurrence[] termasuk dosis hari ini yang belum final |
| `getAdherenceStats` | GET /adherence/stats?patient_id=&range= | Pasien/pemantau | patient_id, range | 200 AdherenceStats |

### Operasi jadwal dan dosis Phase 8

Tersedia empat operasi HTTP jadwal dan dua operasi HTTP dosis pada tabel di atas. Worker menetapkan MISSED. Phase 9 menyediakan riwayat dan statistik dari occurrence yang sama.

- **Membuat jadwal.** Kirim `patient_id, source, dose, meal_rule, start_date, schedule_times` dan identitas obat. Gunakan UUID katalog aktif untuk resep DOCTOR. Untuk MANUAL, kirim UUID produk atau `drug_name` bebas. Nama bebas mendapat `drug_id` keluaran stabil berbentuk `manual-<uuid jadwal>` agar Flutter dapat mengenali obat yang belum dipetakan. Field `end_date` dan `notes` opsional.
- **Kepemilikan.** Pasien dapat mengelola jadwal MANUAL sendiri. Keluarga memerlukan tautan ACTIVE dan izin eksplisit pasien melalui `PATCH /links/{id}/consent` dengan `{"consent_status":"ACTIVE","can_manage_schedules":true}`. Field izin ini terpisah dari `can_scan`, default false, dan menjadi false saat tautan dicabut. Hanya dokter VERIFIED yang terhubung aktif dan menulis resep tersebut dapat merevisi atau mengarsipkannya. Pada PATCH, `prescription_version` opsional mendeteksi konflik versi dengan 409. Sumber dan pemilik jadwal ditetapkan saat pembuatan.
- **Kalender dan revisi.** Jam slot memakai `HH:mm`, tanggal mulai dan akhir inklusif di zona profil pasien, dan `weekday_pattern` memakai hari ISO 1–7 (default setiap hari). Tanggal kalender juga menerima serialisasi ISO Dart. Jam yang hilang saat transisi DST dilewati, jam yang berulang menghasilkan satu dosis pada offset waktu standar. Jadwal baru berlaku sejak disimpan. Revisi dan arsip mempertahankan dosis yang sudah memasuki jendela konfirmasi. Slot mendatang yang direvisi memperoleh kunci baru. DELETE mengembalikan 204.
- **Membaca dosis.** `GET /dose-occurrences` menerima `start_date` dan `end_date` sebagai timestamp ber-offset, inklusif pada kedua ujung. Batas akhir proyeksi maksimal 366 hari ke depan. Hasil diurutkan menurut `due_at` lalu ID. Jadwal dan dosis dapat dibaca oleh pasien serta pemantau dengan akses aktif.
- **Konfirmasi.** Pasien mengirim `{"idempotency_key":"<unique_key dari dosis>","timestamp":"<waktu klien ber-offset>"}`. Database menetapkan `taken_at` dengan jam server setelah memperoleh lock. Status UPCOMING berlaku sebelum `due_at`. Dosis menjadi DUE pada `due_at` dan dapat menjadi ON_TIME sampai sesaat sebelum `deadline_at = due_at + 15 menit`. Tepat di deadline, dosis yang belum diminum menjadi MISSED. Permintaan terlalu awal, terlambat, atau dengan kunci usang mendapat 409. Retry dengan kunci benar setelah ON_TIME mengembalikan 200 dan timestamp yang sama.

### Kepatuhan Phase 9

`GET /adherence/history` dan `GET /adherence/stats` memerlukan query `patient_id` dan `range`. Nilai `daily` mencakup hari ini, `weekly` hari ini dan enam hari sebelumnya, `monthly` hari ini dan 27 hari sebelumnya. Batas awal inklusif pada tengah malam di zona pasien dan batas akhir eksklusif pada tengah malam esok. Kosakata rentang lain menghasilkan 422. Pasien aktif, keluarga dengan tautan ACTIVE, dan dokter VERIFIED dengan tautan ACTIVE dapat membaca. Akses pasien lain menghasilkan 403.

Riwayat berisi array DoseOccurrence terurut menurut `due_at` lalu ID, termasuk dosis hari ini yang belum final dan riwayat dari jadwal yang diarsipkan. Slot yang dibatalkan dikecualikan. Statistik memakai baris pada rentang yang sama. Field `numerator` menghitung ON_TIME, `denominator` menghitung ON_TIME + MISSED, dan `percentage` dibulatkan ke satu desimal. Contoh dua ON_TIME dan satu MISSED menghasilkan `66.7`. Bila belum ada dosis final, persentase adalah `0.0`.

## NotificationRepository, PartnerHospitalRepository dan AuditLogRepository

| Method Flutter | Transport | Akses | Masukan | Hasil |
|---|---|---|---|---|
| `getNotifications` | GET /notifications | Semua role, kotak masuk sendiri | recipientId Dart → sesi | 200 NotificationItem[] terbaru dahulu |
| `addNotification` | Internal, efek mutasi domain | Layanan | kejadian dan penerima berhak, mengganti NotificationItem dari klien | NotificationItem tersimpan |
| `markAsRead` | PATCH /notifications/{id}/read | Pemilik notifikasi | id | 204, idempoten |
| `markAllAsRead` | PATCH /notifications/read-all | Pemilik kotak masuk | penerima dari sesi | 204, idempoten |
| `getPartnerHospitals` | GET /partner-hospitals?query= atau GET /admin/partner-hospitals?query= | Publik untuk direktori mitra aktif, admin untuk semua | query opsional nama/kota/alamat/spesialisasi | 200 PartnerHospital[] |
| `getHospitalById` | GET /partner-hospitals/{id} | Publik untuk mitra aktif | id | 200 PartnerHospital atau 404 → null |
| `createHospital` | POST /admin/partner-hospitals | Admin | input RS | 201 PartnerHospital |
| `updateHospital` | PATCH /admin/partner-hospitals/{id} | Admin | perubahan input RS termasuk aktivasi | 200 PartnerHospital |
| `deleteHospital` | DELETE /admin/partner-hospitals/{id} | Admin | id, periksa referensi | 204 atau 409 |
| `getAuditLogs` | GET /admin/audit-logs?entity= | Admin | entityFilter opsional, cocok persis | 200 AuditLog[] terbaru dahulu |
| `recordLog` | Internal di setiap layanan mutasi | Layanan | aktor tervalidasi, aksi, objek, waktu server | AuditLog tersimpan, append-only |

### Kotak masuk dan kejadian dosis Phase 9

`GET /notifications` menurunkan penerima dari sesi dan mengembalikan array NotificationItem terbaru dahulu. `PATCH /notifications/{id}/read` dan `PATCH /notifications/read-all` mengembalikan 204, termasuk saat diulang. ID yang tidak terlihat oleh penerima menghasilkan 404. Read-all hanya mengubah pesan yang dapat dilihat oleh sesi tersebut. Pencabutan tautan atau hilangnya verifikasi dokter menyembunyikan pesan klinis terkait.

| Kejadian | Penerima | Kapan dicatat |
|---|---|---|
| DOSE_REMINDER | Pasien aktif | Saat occurrence menjadi DUE dan jendela 15 menit masih terbuka. |
| DOSE_TAKEN | Pasien aktif, keluarga aktif tertaut, dokter VERIFIED aktif tertaut | Saat konfirmasi ON_TIME tercatat. |
| DOSE_MISSED | Penerima yang sama dengan DOSE_TAKEN | Saat occurrence menjadi MISSED, termasuk saat worker mengejar jadwal setelah berhenti. |

Perubahan dosis dan pesan disimpan dalam satu transaksi. Kombinasi penerima, occurrence dan jenis kejadian bersifat unik. Saat migrasi, dosis DUE yang jendelanya masih terbuka dapat menghasilkan reminder. Dosis yang sudah final sebelum migrasi tetap tersedia dalam riwayat. Pembuatan pesan terminal berlaku untuk transisi sejak migrasi. Field `is_read` awalnya false. Status pengiriman tetap `QUEUED` karena integrasi push belum dikonfigurasi.

Input RS mencakup `name, type, address, city, phone, emergency_phone, specialties, description, bpjs_supported, geriatric_clinic_available, distance_km, is_verified_partner, operating_hours`. Admin memakai direktori lengkap untuk mengaktifkan kembali RS yang dinonaktifkan. Login publik tidak diperlukan saat memilih RS pada registrasi. Belum ada repository untuk endpoint dashboard agregat, TTS, preferensi pengingat senyap, pengiriman push atau detail resep terpisah.

## Integrasi Flutter Phase 11

Sembilan provider repository menggunakan satu klien HTTP untuk FastAPI dan GoTrue. Flutter membaca `data` dari envelope dan menangani 204 tanpa body. Bearer token dikirim untuk operasi terproteksi. Operasi publik RS dapat dipanggil sebelum login. Kegagalan jaringan atau respons validasi dikembalikan ke pemanggil. Mutasi tidak diulang otomatis.

| Alur | Perilaku klien |
|---|---|
| Auth | GoTrue menerbitkan sesi, FastAPI menetapkan profil dan role. Refresh memakai satu permintaan bersama. Sesi disimpan di memori. Pemulihan memakai email. |
| Katalog, scan dan interaksi | Flutter mengunggah byte JPEG/PNG via multipart, mengonfirmasi produk dan kekuatan, kemudian memeriksa interaksi dengan daftar obat pasien. Tampilan peringatan dokter mengikuti `doctor_alert_triggered`. |
| Tautan pasien | Kode dan QR hanya tersedia saat penerbitan. Metadata daftar tidak mengungkap kode. Penukaran menghasilkan permintaan PENDING. Pasien memberi atau mencabut izin melalui PATCH consent. |
| Jadwal, dosis dan kepatuhan | Server membuat ID, menetapkan jendela 15 menit dan menangani retry konfirmasi dengan `unique_key`. Penandaan MISSED menjadi tanggung jawab worker. |
| Notifikasi dan admin | Aplikasi membaca kotak masuk milik sesi dan mengubah status baca. Mutasi bisnis menghasilkan audit dan pesan pada server. Admin menggunakan rute terlindungi untuk mengelola data. |

Mode demo memakai override eksplisit. Kode simulasi timer, scan, dan penerbitan notifikasi lokal hanya digunakan pada mode tersebut. [Konfigurasi Flutter](../../Frontend_ElderMed/README.md)
