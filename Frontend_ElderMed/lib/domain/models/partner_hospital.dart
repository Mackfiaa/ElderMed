/// Partner Hospital (RS Mitra) model.
///
/// Priority Rule: Displayed in empty-state recommendations (e.g., when no
/// doctor/schedule is linked yet) and used as verified hospital directory
/// during Doctor registration and Admin CRUD.
class PartnerHospital {
  const PartnerHospital({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.city,
    required this.phone,
    this.emergencyPhone,
    this.specialties = const ['Poli Geriatri', 'Penyakit Dalam'],
    this.description,
    this.bpjsSupported = true,
    this.geriatricClinicAvailable = true,
    this.distanceKm,
    this.isVerifiedPartner = true,
    this.operatingHours = '24 Jam (IGD) • Poli 08.00–16.00',
  });

  final String id;
  final String name;
  final String type;
  final String address;
  final String city;
  final String phone;
  final String? emergencyPhone;
  final List<String> specialties;
  final String? description;
  final bool bpjsSupported;
  final bool geriatricClinicAvailable;
  final double? distanceKm;
  final bool isVerifiedPartner;
  final String operatingHours;

  String get specialtiesSummary => specialties.join(' • ');

  factory PartnerHospital.fromJson(Map<String, dynamic> json) {
    return PartnerHospital(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? 'RS Mitra',
      address: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      emergencyPhone: json['emergency_phone'] as String?,
      specialties: (json['specialties'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['Poli Geriatri', 'Penyakit Dalam'],
      description: json['description'] as String?,
      bpjsSupported: json['bpjs_supported'] as bool? ?? true,
      geriatricClinicAvailable:
          json['geriatric_clinic_available'] as bool? ?? true,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      isVerifiedPartner: json['is_verified_partner'] as bool? ?? true,
      operatingHours:
          json['operating_hours'] as String? ?? '24 Jam (IGD) • Poli 08.00–16.00',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'address': address,
      'city': city,
      'phone': phone,
      'emergency_phone': emergencyPhone,
      'specialties': specialties,
      'description': description,
      'bpjs_supported': bpjsSupported,
      'geriatric_clinic_available': geriatricClinicAvailable,
      'distance_km': distanceKm,
      'is_verified_partner': isVerifiedPartner,
      'operating_hours': operatingHours,
    };
  }

  PartnerHospital copyWith({
    String? id,
    String? name,
    String? type,
    String? address,
    String? city,
    String? phone,
    String? emergencyPhone,
    List<String>? specialties,
    String? description,
    bool? bpjsSupported,
    bool? geriatricClinicAvailable,
    double? distanceKm,
    bool? isVerifiedPartner,
    String? operatingHours,
  }) {
    return PartnerHospital(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      address: address ?? this.address,
      city: city ?? this.city,
      phone: phone ?? this.phone,
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      specialties: specialties ?? this.specialties,
      description: description ?? this.description,
      bpjsSupported: bpjsSupported ?? this.bpjsSupported,
      geriatricClinicAvailable:
          geriatricClinicAvailable ?? this.geriatricClinicAvailable,
      distanceKm: distanceKm ?? this.distanceKm,
      isVerifiedPartner: isVerifiedPartner ?? this.isVerifiedPartner,
      operatingHours: operatingHours ?? this.operatingHours,
    );
  }
}
