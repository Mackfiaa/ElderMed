/// Supabase table: `drugs`
/// FastAPI endpoints: `GET /drugs`, `GET /drugs/{id}`, `/admin/drugs`
/// Columns: `id, generic_name, brand, variant, strength, form, active_ingredients, description, verified_at`
class Drug {
  const Drug({
    required this.id,
    required this.genericName,
    required this.brand,
    this.variant,
    required this.strength,
    required this.form,
    required this.activeIngredients,
    required this.description,
    this.benefits = const [],
    this.sideEffects = const [],
    this.usageNotes,
    this.ttsScript,
    this.source = 'BPOM RI & Master Katalog ElderMed',
    this.verifiedAt,
    this.version = 1,
  });

  final String id;
  final String genericName;
  final String brand;
  final String? variant;
  final String strength;
  final String form;
  final List<String> activeIngredients;
  final String description;
  final List<String> benefits;
  final List<String> sideEffects;
  final String? usageNotes;
  final String? ttsScript;
  final String source;
  final DateTime? verifiedAt;
  final int version;

  String get displayName {
    final variantPart =
        (variant != null && variant!.trim().isNotEmpty) ? ' $variant' : '';
    return '$brand$variantPart $strength';
  }

  bool get isVerified => verifiedAt != null;

  factory Drug.fromJson(Map<String, dynamic> json) {
    return Drug(
      id: json['id'] as String? ?? '',
      genericName: json['generic_name'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      variant: json['variant'] as String?,
      strength: json['strength'] as String? ?? '',
      form: json['form'] as String? ?? 'Tablet',
      activeIngredients: (json['active_ingredients'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      description: json['description'] as String? ?? '',
      benefits: (json['benefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      sideEffects: (json['side_effects'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      usageNotes: json['usage_notes'] as String?,
      ttsScript: json['tts_script'] as String?,
      source: json['source'] as String? ?? 'BPOM RI & Master Katalog ElderMed',
      verifiedAt: json['verified_at'] != null
          ? DateTime.tryParse(json['verified_at'] as String)
          : null,
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'generic_name': genericName,
      'brand': brand,
      'variant': variant,
      'strength': strength,
      'form': form,
      'active_ingredients': activeIngredients,
      'description': description,
      'benefits': benefits,
      'side_effects': sideEffects,
      'usage_notes': usageNotes,
      'tts_script': ttsScript,
      'source': source,
      'verified_at': verifiedAt?.toIso8601String(),
      'version': version,
    };
  }

  Drug copyWith({
    String? id,
    String? genericName,
    String? brand,
    String? variant,
    String? strength,
    String? form,
    List<String>? activeIngredients,
    String? description,
    List<String>? benefits,
    List<String>? sideEffects,
    String? usageNotes,
    String? ttsScript,
    String? source,
    DateTime? verifiedAt,
    int? version,
  }) {
    return Drug(
      id: id ?? this.id,
      genericName: genericName ?? this.genericName,
      brand: brand ?? this.brand,
      variant: variant ?? this.variant,
      strength: strength ?? this.strength,
      form: form ?? this.form,
      activeIngredients: activeIngredients ?? this.activeIngredients,
      description: description ?? this.description,
      benefits: benefits ?? this.benefits,
      sideEffects: sideEffects ?? this.sideEffects,
      usageNotes: usageNotes ?? this.usageNotes,
      ttsScript: ttsScript ?? this.ttsScript,
      source: source ?? this.source,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      version: version ?? this.version,
    );
  }
}
