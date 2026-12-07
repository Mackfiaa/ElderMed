import '../../domain/enums/clinical_enums.dart';
import '../../domain/enums/user_role.dart';
import '../../domain/models/models.dart';

/// Realistic Indonesian mock dataset aligned with ElderMed Figma mockups,
/// FastAPI REST contracts, and Supabase PostgreSQL schema.
/// Shared as the single source of truth across Orang Tua, Anak, Dokter, and Admin.
abstract final class MockSeedData {
  static final DateTime _now = DateTime.now();

  static final List<PartnerHospital> partnerHospitals = [
    const PartnerHospital(
      id: 'hosp-rscm-01',
      name: 'RSUP Nasional Dr. Cipto Mangunkusumo (RSCM)',
      type: 'RS Umum Pusat • Mitra Utama',
      address: 'Jl. Pangeran Diponegoro No. 71, Salemba, Jakarta Pusat',
      city: 'Jakarta Pusat',
      phone: '(021) 1500-135',
      emergencyPhone: '(021) 3190-0001',
      specialties: [
        'Poli Geriatri',
        'Penyakit Dalam',
        'Kardiologi',
        'Neurologi',
      ],
      description:
          'Rumah sakit rujukan nasional dengan layanan Poli Geriatri Terpadu khusus lansia dan dukungan BPJS Kesehatan.',
      bpjsSupported: true,
      geriatricClinicAvailable: true,
      distanceKm: 2.4,
      isVerifiedPartner: true,
      operatingHours: 'IGD 24 Jam • Poli Geriatri 07.30–15.30',
    ),
    const PartnerHospital(
      id: 'hosp-siloam-02',
      name: 'RS Siloam Hospitals Kebon Jeruk',
      type: 'RS Swasta Mitra',
      address: 'Jl. Perjuangan No. 8, Kebon Jeruk, Jakarta Barat',
      city: 'Jakarta Barat',
      phone: '(021) 2567-7888',
      emergencyPhone: '1-500-911',
      specialties: [
        'Jantung & Pembuluh Darah',
        'Penyakit Dalam',
        'Rehabilitasi Medik',
      ],
      description:
          'Dilengkapi pusat layanan jantung terpadu, konsultasi farmasi klinis, dan pemeriksaan kronis rutin untuk lansia.',
      bpjsSupported: true,
      geriatricClinicAvailable: true,
      distanceKm: 4.1,
      isVerifiedPartner: true,
      operatingHours: 'IGD 24 Jam • Poli Penyakit Dalam 08.00–20.00',
    ),
    const PartnerHospital(
      id: 'hosp-rspi-03',
      name: 'RS Pondok Indah — Pondok Indah',
      type: 'RS Swasta Mitra',
      address: 'Jl. Metro Duta Kav. UE, Pondok Indah, Jakarta Selatan',
      city: 'Jakarta Selatan',
      phone: '(021) 765-7525',
      emergencyPhone: '(021) 765-7525',
      specialties: ['Poli Lansia', 'Endokrin & Diabetes', 'Saraf'],
      description:
          'Layanan rawat jalan ramah lansia dengan pendampingan manajemen terapi hipertensi dan diabetes melitus.',
      bpjsSupported: false,
      geriatricClinicAvailable: true,
      distanceKm: 6.8,
      isVerifiedPartner: true,
      operatingHours: 'IGD 24 Jam • Poli Lansia 08.00–17.00',
    ),
    const PartnerHospital(
      id: 'hosp-rshs-04',
      name: 'RSUP Dr. Hasan Sadikin (RSHS)',
      type: 'RS Umum Pusat • Mitra',
      address: 'Jl. Pasteur No. 38, Sukajadi, Kota Bandung',
      city: 'Bandung',
      phone: '(022) 203-4953',
      emergencyPhone: '(022) 255-1111',
      specialties: ['Poli Geriatri', 'Penyakit Dalam', 'Ginjal & Hipertensi'],
      description:
          'Pusat rujukan utama Jawa Barat dengan tim dokter spesialis penyakit dalam konsultan geriatri.',
      bpjsSupported: true,
      geriatricClinicAvailable: true,
      distanceKm: 9.2,
      isVerifiedPartner: true,
      operatingHours: 'IGD 24 Jam • Poli Geriatri 07.30–14.30',
    ),
    const PartnerHospital(
      id: 'hosp-bunda-05',
      name: 'RSU Bunda Jakarta',
      type: 'RS Umum Mitra',
      address: 'Jl. Teuku Cik Ditiro No. 21, Menteng, Jakarta Pusat',
      city: 'Jakarta Pusat',
      phone: '(021) 3192-2005',
      emergencyPhone: '(021) 3192-2005',
      specialties: ['Penyakit Dalam', 'Kardiologi', 'Farmasi Klinis'],
      description:
          'Fasilitas kesehatan mitra strategis di pusat kota dengan pelayanan rawat jalan yang nyaman bagi keluarga.',
      bpjsSupported: true,
      geriatricClinicAvailable: false,
      distanceKm: 3.0,
      isVerifiedPartner: true,
      operatingHours: 'IGD 24 Jam • Poli Umum 08.00–18.00',
    ),
  ];

  static final List<UserProfile> users = [
    UserProfile(
      id: 'usr-elderly-01',
      role: UserRole.orangTua,
      name: 'Ibu Sari Wijaya',
      email: 'sari.wijaya@eldermed.id',
      phone: '081234567890',
      timezone: 'Asia/Jakarta',
      consentAcceptedAt: DateTime(2026, 10, 1, 9, 0),
      createdAt: DateTime(2026, 10, 1, 9, 0),
    ),
    UserProfile(
      id: 'usr-elderly-02',
      role: UserRole.orangTua,
      name: 'Bpk. Hendarto',
      email: 'hendarto@eldermed.id',
      phone: '081277778888',
      timezone: 'Asia/Jakarta',
      consentAcceptedAt: DateTime(2026, 10, 4, 8, 30),
      createdAt: DateTime(2026, 10, 4, 8, 30),
    ),
    UserProfile(
      id: 'usr-elderly-03',
      role: UserRole.orangTua,
      name: 'Ibu Ratna Dewi',
      email: 'ratna.dewi@eldermed.id',
      phone: '081299990001',
      timezone: 'Asia/Jakarta',
      consentAcceptedAt: DateTime(2026, 11, 10, 11, 0),
      createdAt: DateTime(2026, 11, 10, 11, 0),
    ),
    UserProfile(
      id: 'usr-family-01',
      role: UserRole.anak,
      name: 'Raka Pratama',
      email: 'raka.pratama@eldermed.id',
      phone: '081398765432',
      timezone: 'Asia/Jakarta',
      familyRelation: 'Anak Kandung',
      consentAcceptedAt: DateTime(2026, 10, 2, 10, 15),
      createdAt: DateTime(2026, 10, 2, 10, 15),
    ),
    UserProfile(
      id: 'usr-doctor-01',
      role: UserRole.dokter,
      name: 'dr. Hendra Wijaya, Sp.PD',
      email: 'hendra.wijaya@rscm.eldermed.id',
      phone: '081122334455',
      timezone: 'Asia/Jakarta',
      consentAcceptedAt: DateTime(2026, 9, 20, 8, 30),
      createdAt: DateTime(2026, 9, 20, 8, 30),
      doctorCredential: const DoctorCredential(
        userId: 'usr-doctor-01',
        strNumber: 'STR-3111100422019845',
        sipNumber: 'SIP-503/0142/DINKES/2025',
        hospital: 'RSUP Nasional Dr. Cipto Mangunkusumo (RSCM)',
        partnerHospitalId: 'hosp-rscm-01',
        specialization: 'Spesialis Penyakit Dalam (Geriatri)',
        verificationStatus: DoctorVerificationStatus.verified,
      ),
    ),
    UserProfile(
      id: 'usr-doctor-02',
      role: UserRole.dokter,
      name: 'dr. Nadia Kusuma, Sp.JP',
      email: 'nadia.kusuma@siloam.eldermed.id',
      phone: '081188776655',
      timezone: 'Asia/Jakarta',
      consentAcceptedAt: DateTime(2026, 11, 20, 14, 10),
      createdAt: DateTime(2026, 11, 20, 14, 10),
      doctorCredential: const DoctorCredential(
        userId: 'usr-doctor-02',
        strNumber: 'STR-3171200525091122',
        sipNumber: 'SIP-446/0891/DINKES/2026',
        hospital: 'RS Siloam Hospitals Kebon Jeruk',
        partnerHospitalId: 'hosp-siloam-02',
        specialization: 'Spesialis Jantung & Pembuluh Darah',
        verificationStatus: DoctorVerificationStatus.pending,
      ),
    ),
    UserProfile(
      id: 'usr-admin-01',
      role: UserRole.admin,
      name: 'Admin Klinis ElderMed',
      email: 'admin@eldermed.id',
      phone: '081100009999',
      timezone: 'Asia/Jakarta',
      consentAcceptedAt: DateTime(2026, 9, 1, 8, 0),
      createdAt: DateTime(2026, 9, 1, 8, 0),
    ),
  ];

  static final List<PatientLink> patientLinks = [
    PatientLink(
      id: 'lnk-01',
      patientId: 'usr-elderly-01',
      linkedUserId: 'usr-family-01',
      relation: 'Anak Kandung',
      linkedRole: UserRole.anak,
      consentStatus: ConsentStatus.active,
      createdAt: DateTime(2026, 10, 2, 10, 30),
      patientName: 'Ibu Sari Wijaya',
      linkedUserName: 'Raka Pratama',
    ),
    PatientLink(
      id: 'lnk-02',
      patientId: 'usr-elderly-01',
      linkedUserId: 'usr-doctor-01',
      relation: 'Dokter Penanggung Jawab',
      linkedRole: UserRole.dokter,
      consentStatus: ConsentStatus.active,
      createdAt: DateTime(2026, 10, 3, 14, 0),
      patientName: 'Ibu Sari Wijaya',
      linkedUserName: 'dr. Hendra Wijaya, Sp.PD',
      linkedUserHospital: 'RSUP Nasional Dr. Cipto Mangunkusumo (RSCM)',
    ),
    PatientLink(
      id: 'lnk-03',
      patientId: 'usr-elderly-02',
      linkedUserId: 'usr-family-01',
      relation: 'Anak Kandung',
      linkedRole: UserRole.anak,
      consentStatus: ConsentStatus.active,
      createdAt: DateTime(2026, 10, 5, 9, 0),
      patientName: 'Bpk. Hendarto',
      linkedUserName: 'Raka Pratama',
    ),
    PatientLink(
      id: 'lnk-04',
      patientId: 'usr-elderly-02',
      linkedUserId: 'usr-doctor-01',
      relation: 'Dokter Penanggung Jawab',
      linkedRole: UserRole.dokter,
      consentStatus: ConsentStatus.active,
      createdAt: DateTime(2026, 10, 5, 11, 20),
      patientName: 'Bpk. Hendarto',
      linkedUserName: 'dr. Hendra Wijaya, Sp.PD',
      linkedUserHospital: 'RSUP Nasional Dr. Cipto Mangunkusumo (RSCM)',
    ),
  ];

  static final LinkToken initialLinkToken = LinkToken(
    id: 'tok-init-01',
    patientId: 'usr-elderly-01',
    patientName: 'Ibu Sari Wijaya',
    codeHash: 'sha256_demo_894201',
    displayCode: '894201',
    qrPayload: 'eldermed://link?token=tok-init-01&code=894201&single_use=true',
    isSingleUse: true,
    expiresAt: _now.add(const Duration(minutes: 15)),
    createdAt: _now,
  );

  /// Fresh single-use token belonging to Ibu Ratna Dewi (not yet linked)
  /// so Role Anak and Role Dokter can test 1-time Code & QR linking immediately!
  static final LinkToken ratnaSingleUseToken = LinkToken(
    id: 'tok-ratna-01',
    patientId: 'usr-elderly-03',
    patientName: 'Ibu Ratna Dewi',
    codeHash: 'sha256_demo_512604',
    displayCode: '512604',
    qrPayload: 'eldermed://link?token=tok-ratna-01&code=512604&single_use=true',
    isSingleUse: true,
    expiresAt: _now.add(const Duration(hours: 2)),
    createdAt: _now,
  );

  static final List<LinkToken> initialTokens = [
    initialLinkToken,
    ratnaSingleUseToken,
    LinkToken(
      id: 'tok-used-sari-anak',
      patientId: 'usr-elderly-01',
      patientName: 'Ibu Sari Wijaya',
      codeHash: 'sha256_used_341902',
      displayCode: '341902',
      qrPayload: 'eldermed://link?token=tok-used-sari-anak&code=341902&single_use=true',
      isSingleUse: true,
      createdAt: _now.subtract(const Duration(days: 5, hours: 2)),
      expiresAt: _now.subtract(const Duration(days: 5, hours: 1, minutes: 45)),
      usedAt: _now.subtract(const Duration(days: 5, hours: 1, minutes: 56)),
      usedByUserId: 'usr-family-01',
      usedByUserName: 'Raka Pratama',
    ),
    LinkToken(
      id: 'tok-used-sari-doc',
      patientId: 'usr-elderly-01',
      patientName: 'Ibu Sari Wijaya',
      codeHash: 'sha256_used_718245',
      displayCode: '718245',
      qrPayload: 'eldermed://link?token=tok-used-sari-doc&code=718245&single_use=true',
      isSingleUse: true,
      createdAt: _now.subtract(const Duration(days: 3, hours: 4)),
      expiresAt: _now.subtract(const Duration(days: 3, hours: 3, minutes: 45)),
      usedAt: _now.subtract(const Duration(days: 3, hours: 3, minutes: 54)),
      usedByUserId: 'usr-doctor-01',
      usedByUserName: 'dr. Hendra Wijaya, Sp.PD',
    ),
    LinkToken(
      id: 'tok-expired-hendarto',
      patientId: 'usr-elderly-02',
      patientName: 'Bpk. Hendarto',
      codeHash: 'sha256_exp_604119',
      displayCode: '604119',
      qrPayload: 'eldermed://link?token=tok-expired-hendarto&code=604119&single_use=true',
      isSingleUse: true,
      createdAt: _now.subtract(const Duration(days: 1, hours: 3)),
      expiresAt: _now.subtract(const Duration(days: 1, hours: 2, minutes: 45)),
    ),
  ];

  static final List<Drug> drugs = [
    Drug(
      id: 'drug-amlo-5',
      genericName: 'Amlodipine Besylate',
      brand: 'Norvask',
      variant: 'Regular',
      strength: '5 mg',
      form: 'Tablet',
      activeIngredients: const ['Amlodipine Besylate 5 mg'],
      description:
          'Obat golongan penghambat kanal kalsium untuk membantu menurunkan tekanan darah tinggi dan menjaga aliran darah jantung.',
      benefits: const [
        'Membantu menurunkan tekanan darah tinggi (hipertensi)',
        'Mengurangi risiko nyeri dada (angina) dan komplikasi jantung',
      ],
      sideEffects: const [
        'Bengkak ringan pada pergelangan kaki',
        'Pusing ringan atau rasa hangat di wajah',
      ],
      usageNotes:
          'Diminum teratur pada jam yang sama setiap hari sesuai resep dokter.',
      ttsScript:
          'Norvask, kandungan aktif Amlodipine 5 miligram. Obat ini digunakan untuk membantu mengontrol tekanan darah tinggi. Minum teratur sesuai resep dokter.',
      source: 'BPOM RI & Formularium Nasional',
      verifiedAt: DateTime(2026, 9, 10),
    ),
    Drug(
      id: 'drug-metf-500',
      genericName: 'Metformin HCl',
      brand: 'Glucophage',
      variant: 'Regular',
      strength: '500 mg',
      form: 'Tablet Salut Selaput',
      activeIngredients: const ['Metformin Hydrochloride 500 mg'],
      description:
          'Obat antidiabetes oral lini pertama untuk membantu mengontrol kadar gula darah pada diabetes melitus tipe 2.',
      benefits: const [
        'Membantu menurunkan kadar gula darah harian',
        'Meningkatkan sensitivitas tubuh terhadap insulin',
      ],
      sideEffects: const [
        'Mual ringan atau rasa tidak nyaman di perut pada awal pemakaian',
        'Penurunan nafsu makan sementara',
      ],
      usageNotes:
          'Umumnya diminum saat makan atau segera sesudah makan untuk kenyamanan lambung.',
      ttsScript:
          'Glucophage, kandungan aktif Metformin 500 miligram. Obat untuk membantu mengontrol gula darah. Dianjurkan diminum bersama atau segera sesudah makan.',
      source: 'BPOM RI & PERKENI',
      verifiedAt: DateTime(2026, 9, 10),
    ),
    Drug(
      id: 'drug-vitb-comp',
      genericName: 'Vitamin B Complex',
      brand: 'Neurobion',
      variant: 'Putih',
      strength: '100 mg / 200 mg / 200 mcg',
      form: 'Tablet Salut Gula',
      activeIngredients: const [
        'Vitamin B1 (Thiamine 100 mg)',
        'Vitamin B6 (Pyridoxine 200 mg)',
        'Vitamin B12 (Cyanocobalamin 200 mcg)',
      ],
      description:
          'Suplemen vitamin neurotropik untuk membantu memelihara kesehatan saraf tepi pada lansia.',
      benefits: const [
        'Membantu memelihara fungsi saraf dan mengurangi rasa kesemutan',
        'Mendukung metabolisme energi harian',
      ],
      sideEffects: const [
        'Jarang terjadi; warna urin dapat menjadi kuning cerah (normal)',
      ],
      usageNotes: 'Diminum sesudah makan dengan segelas air putih.',
      ttsScript:
          'Neurobion Vitamin B Kompleks. Suplemen untuk membantu menjaga kesehatan saraf dan mengurangi kesemutan. Diminum sesudah makan.',
      source: 'BPOM RI & ISO Indonesia',
      verifiedAt: DateTime(2026, 9, 12),
    ),
    Drug(
      id: 'drug-para-500',
      genericName: 'Paracetamol',
      brand: 'Panadol',
      variant: 'Biru Regular',
      strength: '500 mg',
      form: 'Kaplet',
      activeIngredients: const ['Paracetamol (Acetaminophen) 500 mg'],
      description:
          'Obat pereda nyeri ringan hingga sedang serta penurun demam yang relatif ramah di lambung.',
      benefits: const [
        'Meredakan sakit kepala, nyeri sendi ringan, dan pegal',
        'Membantu menurunkan demam',
      ],
      sideEffects: const [
        'Umumnya jarang pada dosis anjuran',
        'Hindari melebihi dosis harian untuk menjaga fungsi hati',
      ],
      usageNotes: 'Dapat diminum sebelum atau sesudah makan bila perlu.',
      ttsScript:
          'Panadol Biru, kandungan aktif Paracetamol 500 miligram. Digunakan untuk meredakan demam dan nyeri ringan. Jangan melebihi dosis anjuran.',
      source: 'BPOM RI & ISO Indonesia',
      verifiedAt: DateTime(2026, 9, 14),
    ),
    Drug(
      id: 'drug-simva-20',
      genericName: 'Simvastatin',
      brand: 'Simvastatin Generik',
      strength: '20 mg',
      form: 'Tablet',
      activeIngredients: const ['Simvastatin 20 mg'],
      description:
          'Obat golongan statin untuk membantu menurunkan kadar kolesterol jahat (LDL) dalam darah.',
      benefits: const [
        'Menurunkan kadar kolesterol LDL dan trigliserida',
        'Membantu menurunkan risiko penyakit jantung dan stroke',
      ],
      sideEffects: const [
        'Nyeri atau kram otot ringan (segera lapor dokter bila memberat)',
        'Sakit kepala ringan',
      ],
      usageNotes: 'Umumnya diminum pada malam hari sesuai anjuran dokter.',
      ttsScript:
          'Simvastatin 20 miligram untuk membantu menurunkan kolesterol. Umumnya diminum malam hari. Perhatikan interaksi bila dikonsumsi bersama Amlodipine.',
      source: 'BPOM RI & Formularium Nasional',
      verifiedAt: DateTime(2026, 9, 12),
    ),
    Drug(
      id: 'drug-clarithro-500',
      genericName: 'Clarithromycin',
      brand: 'Abbotic',
      variant: 'XL',
      strength: '500 mg',
      form: 'Tablet Salut Selaput',
      activeIngredients: const ['Clarithromycin 500 mg'],
      description:
          'Antibiotik golongan makrolida untuk infeksi saluran pernapasan dan infeksi bakteri tertentu sesuai resep dokter.',
      benefits: const [
        'Mengatasi infeksi bakteri saluran pernapasan atas dan bawah',
      ],
      sideEffects: const [
        'Mual, rasa pahit di mulut, atau gangguan pencernaan',
        'Berpotensi memicu penurunan tekanan darah drastis jika digabung obat hipertensi tertentu',
      ],
      usageNotes:
          'Antibiotik keras — hanya boleh digunakan atas resep dan pemantauan dokter.',
      ttsScript:
          'Abbotic, kandungan aktif Clarithromycin 500 miligram. Antibiotik resep dokter. Hati-hati karena memiliki interaksi berbahaya dengan obat tekanan darah Amlodipine.',
      source: 'BPOM RI & BNF Clinical Guidelines',
      verifiedAt: DateTime(2026, 9, 16),
    ),
    Drug(
      id: 'drug-asp-80',
      genericName: 'Acetylsalicylic Acid',
      brand: 'Aspilets',
      variant: 'Chewable',
      strength: '80 mg',
      form: 'Tablet',
      activeIngredients: const ['Acetylsalicylic Acid 80 mg'],
      description:
          'Antiplatelet dosis rendah untuk membantu mencegah penggumpalan darah sesuai petunjuk dokter.',
      benefits: const [
        'Membantu mencegah terbentuknya gumpalan darah pada pembuluh darah',
      ],
      sideEffects: const [
        'Iritasi lambung atau nyeri ulu hati',
        'Mudah memar atau perdarahan ringan',
      ],
      usageNotes: 'Diminum sesudah makan dan hanya sesuai resep dokter.',
      ttsScript:
          'Aspilets, kandungan aktif Aspirin 80 miligram. Obat pengencer darah ringan. Minum sesudah makan sesuai petunjuk dokter.',
      source: 'BPOM RI & PERKI',
      verifiedAt: DateTime(2026, 9, 15),
    ),
    Drug(
      id: 'drug-warf-2',
      genericName: 'Warfarin Sodium',
      brand: 'Simarc-2',
      strength: '2 mg',
      form: 'Tablet',
      activeIngredients: const ['Warfarin Sodium 2 mg'],
      description:
          'Obat antikoagulan yang memerlukan pemantauan ketat oleh dokter.',
      benefits: const [
        'Mencegah pembekuan darah berbahaya pada kondisi medis tertentu',
      ],
      sideEffects: const [
        'Risiko perdarahan (mimisan, gusi berdarah, memar tidak wajar)',
      ],
      usageNotes:
          'Wajib dalam pengawasan dokter dan pemantauan INR secara berkala.',
      ttsScript:
          'Simarc-2, kandungan aktif Warfarin 2 miligram. Obat pengencer darah khusus yang memerlukan pemantauan ketat dokter.',
      source: 'BPOM RI & Formularium Nasional',
      verifiedAt: DateTime(2026, 9, 15),
    ),
    Drug(
      id: 'drug-calos-500',
      genericName: 'Calcium Carbonate',
      brand: 'Calos',
      variant: 'Chewable',
      strength: '500 mg',
      form: 'Tablet Kunyah',
      activeIngredients: const ['Calcium Carbonate 500 mg'],
      description:
          'Suplemen kalsium untuk membantu memelihara kepadatan tulang pada lansia.',
      benefits: const [
        'Membantu memenuhi kebutuhan kalsium harian dan menjaga kesehatan tulang',
      ],
      sideEffects: const [
        'Kembung ringan atau sembelit pada sebagian pengguna',
      ],
      usageNotes: 'Kunyah saat makan atau sesudah makan.',
      ttsScript:
          'Calos Kalsium Karbonat 500 miligram. Suplemen untuk membantu menjaga kekuatan tulang. Konsultasikan jadwal minumnya dengan dokter atau apoteker.',
      source: 'BPOM RI & ISO Indonesia',
      verifiedAt: DateTime(2026, 9, 18),
    ),
  ];

  static final List<DrugInteractionRule> interactionRules = [
    DrugInteractionRule(
      id: 'rule-01',
      drugAId: 'drug-asp-80',
      drugBId: 'drug-warf-2',
      drugAName: 'Aspilets (Acetylsalicylic Acid 80 mg)',
      drugBName: 'Simarc-2 (Warfarin Sodium 2 mg)',
      severity: InteractionSeverity.dangerous,
      rationale:
          'Kombinasi antikoagulan (Warfarin) dengan antiplatelet (Aspirin) meningkatkan risiko perdarahan berat saluran cerna secara signifikan.',
      recommendation:
          'Jangan minum bersamaan tanpa pengawasan ketat dokter. Segera hubungi dokter penanggung jawab.',
      source: 'BPOM RI • Drugs.com Clinical Monograph',
      reviewedAt: DateTime(2026, 9, 18),
    ),
    DrugInteractionRule(
      id: 'rule-02',
      drugAId: 'drug-amlo-5',
      drugBId: 'drug-clarithro-500',
      drugAName: 'Norvask (Amlodipine 5 mg)',
      drugBName: 'Abbotic (Clarithromycin 500 mg)',
      severity: InteractionSeverity.dangerous,
      rationale:
          'Clarithromycin menghambat enzim CYP3A4 sehingga kadar Amlodipine meningkat tajam, berisiko memicu hipotensi berat (tekanan darah turun drastis) dan gangguan ginjal akut pada lansia.',
      recommendation:
          'Hentikan rencana konsumsi bersamaan dan segera konsultasikan penggantian antibiotik dengan dokter tertaut.',
      source: 'FDA Safety Communication • BNF Clinical Monograph',
      reviewedAt: DateTime(2026, 9, 18),
    ),
    DrugInteractionRule(
      id: 'rule-03',
      drugAId: 'drug-amlo-5',
      drugBId: 'drug-simva-20',
      drugAName: 'Norvask (Amlodipine 5 mg)',
      drugBName: 'Simvastatin 20 mg',
      severity: InteractionSeverity.caution,
      rationale:
          'Amlodipine dapat meningkatkan kadar Simvastatin dalam darah sehingga berisiko memicu nyeri otot (miopati) bila dosis Simvastatin melebihi 20 mg/hari.',
      recommendation:
          'Pastikan dosis Simvastatin tidak melebihi 20 mg/hari sesuai anjuran dokter dan laporkan jika muncul nyeri otot.',
      source: 'FDA Safety Label • Formularium Nasional',
      reviewedAt: DateTime(2026, 9, 18),
    ),
    DrugInteractionRule(
      id: 'rule-04',
      drugAId: 'drug-amlo-5',
      drugBId: 'drug-vitb-comp',
      drugAName: 'Norvask (Amlodipine 5 mg)',
      drugBName: 'Neurobion (Vitamin B Complex)',
      severity: InteractionSeverity.safe,
      rationale:
          'Tidak ditemukan interaksi klinis bermakna antara Amlodipine dan Vitamin B Kompleks pada basis data aturan saat ini.',
      recommendation: 'Tetap minum sesuai jadwal dan aturan dokter.',
      source: 'ISO Indonesia • Master Klinis ElderMed',
      reviewedAt: DateTime(2026, 9, 18),
    ),
    DrugInteractionRule(
      id: 'rule-05',
      drugAId: 'drug-amlo-5',
      drugBId: 'drug-para-500',
      drugAName: 'Norvask (Amlodipine 5 mg)',
      drugBName: 'Panadol (Paracetamol 500 mg)',
      severity: InteractionSeverity.safe,
      rationale:
          'Tidak ditemukan interaksi klinis bermakna antara Amlodipine dan Paracetamol dosis anjuran pada aturan yang tersedia.',
      recommendation:
          'Gunakan sesuai kebutuhan dan hindari melebihi dosis maksimal harian.',
      source: 'BPOM RI • Master Klinis ElderMed',
      reviewedAt: DateTime(2026, 9, 18),
    ),
    DrugInteractionRule(
      id: 'rule-06',
      drugAId: 'drug-metf-500',
      drugBId: 'drug-para-500',
      drugAName: 'Glucophage (Metformin 500 mg)',
      drugBName: 'Panadol (Paracetamol 500 mg)',
      severity: InteractionSeverity.safe,
      rationale:
          'Tidak ditemukan interaksi bermakna antara Metformin dan Paracetamol pada basis data aturan saat ini.',
      recommendation: 'Tetap pantau kondisi bila demam berlanjut lebih dari 3 hari.',
      source: 'BPOM RI • Master Klinis ElderMed',
      reviewedAt: DateTime(2026, 9, 18),
    ),
  ];

  static final List<Schedule> schedules = [
    // Ibu Sari Wijaya (usr-elderly-01)
    Schedule(
      id: 'sch-01',
      patientId: 'usr-elderly-01',
      drugId: 'drug-amlo-5',
      drugName: 'Norvask (Amlodipine)',
      drugStrength: '5 mg',
      source: ScheduleSource.doctor,
      prescriptionId: 'rx-2026-01',
      doctorId: 'usr-doctor-01',
      doctorName: 'dr. Hendra Wijaya, Sp.PD',
      prescriptionVersion: 1,
      dose: '1 tablet',
      mealRule: MealRule.afterMeal,
      notes: 'Minum rutin pagi hari untuk menjaga tekanan darah stabil.',
      startDate: DateTime(2026, 11, 1),
      times: const [
        ScheduleTime(
          id: 'st-01',
          scheduleId: 'sch-01',
          localTime: '08:00',
        ),
      ],
    ),
    Schedule(
      id: 'sch-02',
      patientId: 'usr-elderly-01',
      drugId: 'drug-vitb-comp',
      drugName: 'Neurobion (Vitamin B Complex)',
      drugStrength: '1 tablet',
      source: ScheduleSource.doctor,
      prescriptionId: 'rx-2026-01',
      doctorId: 'usr-doctor-01',
      doctorName: 'dr. Hendra Wijaya, Sp.PD',
      prescriptionVersion: 1,
      dose: '1 tablet',
      mealRule: MealRule.afterMeal,
      notes: 'Suplemen harian untuk membantu mengurangi kesemutan.',
      startDate: DateTime(2026, 11, 5),
      times: const [
        ScheduleTime(
          id: 'st-02',
          scheduleId: 'sch-02',
          localTime: '12:00',
        ),
      ],
    ),
    Schedule(
      id: 'sch-03',
      patientId: 'usr-elderly-01',
      drugId: 'drug-metf-500',
      drugName: 'Glucophage (Metformin)',
      drugStrength: '500 mg',
      source: ScheduleSource.doctor,
      prescriptionId: 'rx-2026-01',
      doctorId: 'usr-doctor-01',
      doctorName: 'dr. Hendra Wijaya, Sp.PD',
      prescriptionVersion: 1,
      dose: '1 tablet',
      mealRule: MealRule.afterMeal,
      notes: 'Diminum malam hari sesudah makan.',
      startDate: DateTime(2026, 11, 1),
      times: const [
        ScheduleTime(
          id: 'st-03',
          scheduleId: 'sch-03',
          localTime: '20:00',
        ),
      ],
    ),
    // Bpk. Hendarto (usr-elderly-02)
    Schedule(
      id: 'sch-h-01',
      patientId: 'usr-elderly-02',
      drugId: 'drug-simva-20',
      drugName: 'Simvastatin Generik',
      drugStrength: '20 mg',
      source: ScheduleSource.doctor,
      prescriptionId: 'rx-2026-02',
      doctorId: 'usr-doctor-01',
      doctorName: 'dr. Hendra Wijaya, Sp.PD',
      prescriptionVersion: 1,
      dose: '1 tablet',
      mealRule: MealRule.afterMeal,
      notes: 'Kontrol kolesterol malam hari sesuai anjuran dokter.',
      startDate: DateTime(2026, 11, 1),
      times: const [
        ScheduleTime(
          id: 'st-h-01',
          scheduleId: 'sch-h-01',
          localTime: '20:00',
        ),
      ],
    ),
    Schedule(
      id: 'sch-h-02',
      patientId: 'usr-elderly-02',
      drugId: 'drug-asp-80',
      drugName: 'Aspilets (Aspirin 80 mg)',
      drugStrength: '80 mg',
      source: ScheduleSource.doctor,
      prescriptionId: 'rx-2026-02',
      doctorId: 'usr-doctor-01',
      doctorName: 'dr. Hendra Wijaya, Sp.PD',
      prescriptionVersion: 1,
      dose: '1 tablet',
      mealRule: MealRule.afterMeal,
      notes: 'Diminum pagi sesudah sarapan.',
      startDate: DateTime(2026, 11, 1),
      times: const [
        ScheduleTime(
          id: 'st-h-02',
          scheduleId: 'sch-h-02',
          localTime: '08:00',
        ),
      ],
    ),
  ];

  static List<DoseOccurrence> buildTodayOccurrences() {
    final today = DateTime(_now.year, _now.month, _now.day);
    final morningDue = today.add(const Duration(hours: 8));
    final noonDue = today.add(const Duration(hours: 12));
    final eveningDue = today.add(const Duration(hours: 20));
    final dayKey = '${today.year}-${today.month}-${today.day}';

    return [
      // Ibu Sari Wijaya
      DoseOccurrence(
        id: 'occ-$dayKey-0800',
        scheduleId: 'sch-01',
        patientId: 'usr-elderly-01',
        drugId: 'drug-amlo-5',
        drugName: 'Norvask (Amlodipine 5 mg)',
        dose: '1 tablet',
        mealRule: MealRule.afterMeal,
        source: ScheduleSource.doctor,
        dueAt: morningDue,
        deadlineAt: morningDue.add(const Duration(minutes: 15)),
        status: DoseStatus.onTime,
        takenAt: morningDue.add(const Duration(minutes: 4)),
        uniqueKey: 'sch-01_${dayKey}_0800',
      ),
      DoseOccurrence(
        id: 'occ-$dayKey-1200',
        scheduleId: 'sch-02',
        patientId: 'usr-elderly-01',
        drugId: 'drug-vitb-comp',
        drugName: 'Neurobion (Vitamin B Complex)',
        dose: '1 tablet',
        mealRule: MealRule.afterMeal,
        source: ScheduleSource.doctor,
        dueAt: noonDue,
        deadlineAt: noonDue.add(const Duration(minutes: 15)),
        status: DoseStatus.due,
        uniqueKey: 'sch-02_${dayKey}_1200',
      ),
      DoseOccurrence(
        id: 'occ-$dayKey-2000',
        scheduleId: 'sch-03',
        patientId: 'usr-elderly-01',
        drugId: 'drug-metf-500',
        drugName: 'Glucophage (Metformin 500 mg)',
        dose: '1 tablet',
        mealRule: MealRule.afterMeal,
        source: ScheduleSource.doctor,
        dueAt: eveningDue,
        deadlineAt: eveningDue.add(const Duration(minutes: 15)),
        status: DoseStatus.upcoming,
        uniqueKey: 'sch-03_${dayKey}_2000',
      ),
      // Bpk. Hendarto
      DoseOccurrence(
        id: 'occ-h-$dayKey-0800',
        scheduleId: 'sch-h-02',
        patientId: 'usr-elderly-02',
        drugId: 'drug-asp-80',
        drugName: 'Aspilets (Aspirin 80 mg)',
        dose: '1 tablet',
        mealRule: MealRule.afterMeal,
        source: ScheduleSource.doctor,
        dueAt: morningDue,
        deadlineAt: morningDue.add(const Duration(minutes: 15)),
        status: DoseStatus.onTime,
        takenAt: morningDue.add(const Duration(minutes: 6)),
        uniqueKey: 'sch-h-02_${dayKey}_0800',
      ),
      DoseOccurrence(
        id: 'occ-h-$dayKey-2000',
        scheduleId: 'sch-h-01',
        patientId: 'usr-elderly-02',
        drugId: 'drug-simva-20',
        drugName: 'Simvastatin Generik 20 mg',
        dose: '1 tablet',
        mealRule: MealRule.afterMeal,
        source: ScheduleSource.doctor,
        dueAt: eveningDue,
        deadlineAt: eveningDue.add(const Duration(minutes: 15)),
        status: DoseStatus.upcoming,
        uniqueKey: 'sch-h-01_${dayKey}_2000',
      ),
    ];
  }

  /// Multi-day adherence history (past 14 days + today) for Ibu Sari (~86% high adherence)
  /// and Bpk. Hendarto (~64% low adherence for Doctor monitoring).
  /// Ibu Ratna Dewi intentionally starts with 0 occurrences for Empty State statistics testing!
  static List<DoseOccurrence> buildHistoricalAndTodayOccurrences() {
    final result = <DoseOccurrence>[];
    final today = DateTime(_now.year, _now.month, _now.day);

    for (var offset = 14; offset >= 1; offset--) {
      final day = today.subtract(Duration(days: offset));
      final dayKey = '${day.year}-${day.month}-${day.day}';
      final morning = day.add(const Duration(hours: 8));
      final noon = day.add(const Duration(hours: 12));
      final evening = day.add(const Duration(hours: 20));

      // Ibu Sari (~88% adherence)
      final sariMissedNoon = offset == 1 || offset == 4 || offset == 9;
      final sariMissedEvening = offset == 6 || offset == 12;

      result.addAll([
        DoseOccurrence(
          id: 'occ-$dayKey-0800',
          scheduleId: 'sch-01',
          patientId: 'usr-elderly-01',
          drugId: 'drug-amlo-5',
          drugName: 'Norvask (Amlodipine 5 mg)',
          dose: '1 tablet',
          mealRule: MealRule.afterMeal,
          source: ScheduleSource.doctor,
          dueAt: morning,
          deadlineAt: morning.add(const Duration(minutes: 15)),
          status: DoseStatus.onTime,
          takenAt: morning.add(Duration(minutes: 2 + (offset % 7))),
          uniqueKey: 'sch-01_${dayKey}_0800',
        ),
        DoseOccurrence(
          id: 'occ-$dayKey-1200',
          scheduleId: 'sch-02',
          patientId: 'usr-elderly-01',
          drugId: 'drug-vitb-comp',
          drugName: 'Neurobion (Vitamin B Complex)',
          dose: '1 tablet',
          mealRule: MealRule.afterMeal,
          source: ScheduleSource.doctor,
          dueAt: noon,
          deadlineAt: noon.add(const Duration(minutes: 15)),
          status: sariMissedNoon ? DoseStatus.missed : DoseStatus.onTime,
          takenAt: sariMissedNoon ? null : noon.add(const Duration(minutes: 6)),
          uniqueKey: 'sch-02_${dayKey}_1200',
        ),
        DoseOccurrence(
          id: 'occ-$dayKey-2000',
          scheduleId: 'sch-03',
          patientId: 'usr-elderly-01',
          drugId: 'drug-metf-500',
          drugName: 'Glucophage (Metformin 500 mg)',
          dose: '1 tablet',
          mealRule: MealRule.afterMeal,
          source: ScheduleSource.doctor,
          dueAt: evening,
          deadlineAt: evening.add(const Duration(minutes: 15)),
          status: sariMissedEvening ? DoseStatus.missed : DoseStatus.onTime,
          takenAt:
              sariMissedEvening ? null : evening.add(const Duration(minutes: 5)),
          uniqueKey: 'sch-03_${dayKey}_2000',
        ),
      ]);

      // Bpk. Hendarto (~64% lower adherence -> triggers Doctor low-adherence attention)
      final hendartoMissedMorning = offset % 4 == 0;
      final hendartoMissedEvening = offset % 2 == 1;
      result.addAll([
        DoseOccurrence(
          id: 'occ-h-$dayKey-0800',
          scheduleId: 'sch-h-02',
          patientId: 'usr-elderly-02',
          drugId: 'drug-asp-80',
          drugName: 'Aspilets (Aspirin 80 mg)',
          dose: '1 tablet',
          mealRule: MealRule.afterMeal,
          source: ScheduleSource.doctor,
          dueAt: morning,
          deadlineAt: morning.add(const Duration(minutes: 15)),
          status:
              hendartoMissedMorning ? DoseStatus.missed : DoseStatus.onTime,
          takenAt:
              hendartoMissedMorning ? null : morning.add(const Duration(minutes: 5)),
          uniqueKey: 'sch-h-02_${dayKey}_0800',
        ),
        DoseOccurrence(
          id: 'occ-h-$dayKey-2000',
          scheduleId: 'sch-h-01',
          patientId: 'usr-elderly-02',
          drugId: 'drug-simva-20',
          drugName: 'Simvastatin Generik 20 mg',
          dose: '1 tablet',
          mealRule: MealRule.afterMeal,
          source: ScheduleSource.doctor,
          dueAt: evening,
          deadlineAt: evening.add(const Duration(minutes: 15)),
          status:
              hendartoMissedEvening ? DoseStatus.missed : DoseStatus.onTime,
          takenAt:
              hendartoMissedEvening ? null : evening.add(const Duration(minutes: 8)),
          uniqueKey: 'sch-h-01_${dayKey}_2000',
        ),
      ]);
    }

    result.addAll(buildTodayOccurrences());
    return result;
  }

  static final List<NotificationItem> notifications = [
    // Orang Tua (usr-elderly-01)
    NotificationItem(
      id: 'notif-e-01',
      recipientId: 'usr-elderly-01',
      occurrenceId: 'occ-today-02',
      patientId: 'usr-elderly-01',
      type: NotificationType.doseReminder,
      title: 'Waktunya Minum Obat Siang (12:00)',
      body:
          'Silakan minum Neurobion (Vitamin B Complex) 1 tablet sesudah makan. Batas konfirmasi 15 menit.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.caution,
      isRead: false,
      createdAt: _now.subtract(const Duration(minutes: 10)),
    ),
    NotificationItem(
      id: 'notif-e-02',
      recipientId: 'usr-elderly-01',
      occurrenceId: 'occ-today-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.doseTaken,
      title: 'Obat Pagi Tercatat Tepat Waktu',
      body:
          'Norvask (Amlodipine 5 mg) berhasil dikonfirmasi pukul 08:04 WIB. Laporan terkirim ke Raka Pratama.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.safe,
      isRead: false,
      createdAt: _now.subtract(const Duration(hours: 3)),
    ),
    NotificationItem(
      id: 'notif-e-03',
      recipientId: 'usr-elderly-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.linkApproved,
      title: 'Akun Keluarga Terhubung via Kode Sekali Pakai',
      body:
          'Raka Pratama (Anak Kandung) berhasil terhubung ke akun Anda menggunakan Kode/QR sekali pakai. Kode sebelumnya otomatis hangus.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.safe,
      isRead: false,
      createdAt: _now.subtract(const Duration(hours: 6)),
    ),
    NotificationItem(
      id: 'notif-e-04',
      recipientId: 'usr-elderly-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.doseMissed,
      title: 'Dosis Siang Kemarin Terlewat (MISSED)',
      body:
          'Neurobion (Vitamin B Complex) jadwal 12:00 WIB melewati batas konfirmasi 15 menit dan tercatat Terlewat.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.dangerous,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 1, hours: 1)),
    ),
    NotificationItem(
      id: 'notif-e-05',
      recipientId: 'usr-elderly-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.dangerousInteraction,
      title: 'Peringatan Interaksi Obat Berbahaya',
      body:
          'Simulasi cek interaksi Abbotic (Clarithromycin 500 mg) dengan Norvask (Amlodipine 5 mg) berstatus DANGEROUS. Notifikasi otomatis dikirim ke dr. Hendra Wijaya, Sp.PD.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.dangerous,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 1, hours: 4)),
    ),
    NotificationItem(
      id: 'notif-e-06',
      recipientId: 'usr-elderly-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.linkApproved,
      title: 'Dokter Penanggung Jawab Terhubung via QR',
      body:
          'dr. Hendra Wijaya, Sp.PD (RSCM) telah terhubung melalui QR sekali pakai untuk menyusun jadwal resep Anda.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.safe,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 2)),
    ),
    NotificationItem(
      id: 'notif-e-07',
      recipientId: 'usr-elderly-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.prescriptionUpdated,
      title: 'Jadwal Resep Dokter Diperbarui',
      body:
          'dr. Hendra Wijaya, Sp.PD menetapkan jadwal rutin Norvask 5 mg (08:00) dan Glucophage 500 mg (20:00). Jadwal resep bersifat read-only demi keselamatan terapi.',
      deliveryStatus: DeliveryStatus.delivered,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 3)),
    ),
    NotificationItem(
      id: 'notif-e-08',
      recipientId: 'usr-elderly-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.system,
      title: 'Perlindungan Privasi Data Kesehatan Aktif',
      body:
          'Data kesehatan Anda terlindungi sesuai persetujuan UU PDP. Anda dapat mencabut izin tautan keluarga atau dokter kapan saja.',
      deliveryStatus: DeliveryStatus.delivered,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 5)),
    ),

    // Anak / Keluarga (usr-family-01) — includes non-intrusive silent reminder!
    NotificationItem(
      id: 'notif-f-01',
      recipientId: 'usr-family-01',
      occurrenceId: 'occ-today-02',
      patientId: 'usr-elderly-01',
      type: NotificationType.doseReminder,
      title: 'Pengingat Senyap • Jadwal Siang Ibu Sari (12:00)',
      body:
          'Waktunya Ibu Sari Wijaya meminum Neurobion (Vitamin B Complex) sesudah makan. Pengingat dikirim 1x secara senyap agar Anda dapat mengingatkan Ibu.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.caution,
      isRead: false,
      createdAt: _now.subtract(const Duration(minutes: 8)),
    ),
    NotificationItem(
      id: 'notif-f-02',
      recipientId: 'usr-family-01',
      occurrenceId: 'occ-today-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.doseTaken,
      title: 'Ibu Sari Sudah Minum Obat Pagi (ON TIME)',
      body: 'Norvask (Amlodipine 5 mg) tercatat Tepat Waktu pukul 08:04 WIB.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.safe,
      isRead: false,
      createdAt: _now.subtract(const Duration(hours: 2)),
    ),
    NotificationItem(
      id: 'notif-f-03',
      recipientId: 'usr-family-01',
      patientId: 'usr-elderly-02',
      type: NotificationType.doseMissed,
      title: 'Dosis Malam Bpk. Hendarto Terlewat (MISSED)',
      body:
          'Simvastatin 20 mg jadwal 20:00 WIB kemarin melewati batas konfirmasi 15 menit. Mohon bantu mengingatkan Bpk. Hendarto.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.dangerous,
      isRead: false,
      createdAt: _now.subtract(const Duration(hours: 14)),
    ),
    NotificationItem(
      id: 'notif-f-04',
      recipientId: 'usr-family-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.dangerousInteraction,
      title: 'Peringatan Interaksi Obat Berat • Ibu Sari',
      body:
          'Terdeteksi interaksi DANGEROUS antara Abbotic (Clarithromycin 500 mg) dan Norvask (Amlodipine 5 mg). Dokter penanggung jawab telah diberi notifikasi.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.dangerous,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 1, hours: 3)),
    ),
    NotificationItem(
      id: 'notif-f-05',
      recipientId: 'usr-family-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.linkApproved,
      title: 'Terhubung ke Ibu Sari Wijaya via Kode Sekali Pakai',
      body:
          'Tautan pendamping keluarga aktif. Kode sekali pakai milik Ibu Sari telah otomatis hangus demi keamanan akun.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.safe,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 2)),
    ),

    // Dokter (usr-doctor-01)
    NotificationItem(
      id: 'notif-d-01',
      recipientId: 'usr-doctor-01',
      patientId: 'usr-elderly-01',
      type: NotificationType.dangerousInteraction,
      title: 'Alert Interaksi Berat (DANGEROUS) • Ibu Sari Wijaya',
      body:
          'Pemeriksaan obat mendeteksi kombinasi Abbotic (Clarithromycin 500 mg) dengan Norvask (Amlodipine 5 mg) berisiko hipotensi berat. Mohon tinjau pasien.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.dangerous,
      isRead: false,
      createdAt: _now.subtract(const Duration(hours: 3)),
    ),
    NotificationItem(
      id: 'notif-d-02',
      recipientId: 'usr-doctor-01',
      patientId: 'usr-elderly-02',
      type: NotificationType.doseMissed,
      title: 'Kepatuhan Rendah (< 75%) • Bpk. Hendarto',
      body:
          'Kepatuhan minum obat Bpk. Hendarto minggu ini berada di bawah target klinis (beberapa dosis malam Simvastatin 20 mg tercatat MISSED).',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.caution,
      isRead: false,
      createdAt: _now.subtract(const Duration(hours: 9)),
    ),
    NotificationItem(
      id: 'notif-d-03',
      recipientId: 'usr-doctor-01',
      patientId: 'usr-elderly-02',
      type: NotificationType.linkApproved,
      title: 'Pasien Baru Terhubung via QR Sekali Pakai',
      body:
          'Bpk. Hendarto berhasil terhubung ke daftar pasien Anda melalui kode/QR sekali pakai. Otorisasi resep aktif.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.safe,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 2)),
    ),

    // Admin (usr-admin-01) — Doctor registration pending verification + system notices
    NotificationItem(
      id: 'notif-a-01',
      recipientId: 'usr-admin-01',
      patientId: 'usr-doctor-02',
      type: NotificationType.linkRequest,
      title: 'Pendaftaran Dokter Baru Menunggu Verifikasi STR/SIP',
      body:
          'dr. Nadia Kusuma, Sp.JP (RS Siloam Hospitals Kebon Jeruk) mengajukan verifikasi STR-3171200525091122 & SIP-446/0891/DINKES/2026.',
      deliveryStatus: DeliveryStatus.delivered,
      severity: InteractionSeverity.caution,
      isRead: false,
      createdAt: _now.subtract(const Duration(hours: 2)),
    ),
    NotificationItem(
      id: 'notif-a-02',
      recipientId: 'usr-admin-01',
      type: NotificationType.system,
      title: 'Pembaruan Katalog Obat & Aturan Interaksi Aktif',
      body:
          'Seluruh perubahan Master Obat, Aturan Interaksi, RS Mitra, dan Verifikasi Dokter dicatat otomatis pada Audit Log sistem.',
      deliveryStatus: DeliveryStatus.delivered,
      isRead: true,
      createdAt: _now.subtract(const Duration(days: 1)),
    ),
  ];

  static final List<AuditLog> auditLogs = [
    AuditLog(
      id: 'aud-01',
      actorId: 'usr-admin-01',
      actorName: 'Admin Klinis ElderMed',
      actorRole: UserRole.admin,
      action: 'VERIFY_DOCTOR',
      entity: 'doctor_credentials',
      entityId: 'usr-doctor-01',
      details: 'Verifikasi STR/SIP dr. Hendra Wijaya, Sp.PD (RSCM) disetujui.',
      timestamp: DateTime(2026, 9, 21, 10, 0),
    ),
    AuditLog(
      id: 'aud-02',
      actorId: 'usr-admin-01',
      actorName: 'Admin Klinis ElderMed',
      actorRole: UserRole.admin,
      action: 'CREATE_INTERACTION_RULE',
      entity: 'drug_interaction_rules',
      entityId: 'rule-01',
      details:
          'Menambahkan aturan interaksi DANGEROUS: Aspirin 80 mg + Warfarin 2 mg.',
      timestamp: DateTime(2026, 9, 18, 15, 20),
    ),
    AuditLog(
      id: 'aud-03',
      actorId: 'usr-elderly-01',
      actorName: 'Ibu Sari Wijaya',
      actorRole: UserRole.orangTua,
      action: 'APPROVE_PATIENT_LINK',
      entity: 'patient_links',
      entityId: 'lnk-01',
      details: 'Persetujuan tautan akun keluarga dengan Raka Pratama (Anak).',
      timestamp: DateTime(2026, 10, 2, 10, 30),
    ),
  ];
}
