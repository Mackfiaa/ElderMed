/// Model frontend. Nama status mengikuti PRD dan tetap dibedakan dari label UI.
enum AppRole { parent, child, doctor, admin }

enum DoseStatus { pending, onTime, missed }

enum ScheduleSource { manual, doctor }

enum InteractionStatus { unknown, safe, caution, dangerous }

extension AppRoleLabel on AppRole {
  String get label => switch (this) {
        AppRole.parent => 'Orang Tua',
        AppRole.child => 'Anak',
        AppRole.doctor => 'Dokter',
        AppRole.admin => 'Admin',
      };
}

class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.ingredient,
    required this.strength,
    required this.description,
    required this.sideEffects,
    this.source = 'Katalog ilustratif ElderMed',
  });

  final String id;
  final String name;
  final String ingredient;
  final String strength;
  final String description;
  final String sideEffects;
  final String source;
}

class MedicationSchedule {
  const MedicationSchedule({
    required this.id,
    required this.medicineId,
    required this.patientId,
    required this.dose,
    required this.time,
    required this.mealRule,
    required this.source,
  });

  final String id;
  final String medicineId;
  final String patientId;
  final String dose;
  final String time; // HH:mm pada waktu lokal pasien.
  final String mealRule;
  final ScheduleSource source;
}

class DoseOccurrence {
  DoseOccurrence({
    required this.id,
    required this.scheduleId,
    required this.dueAt,
    this.status = DoseStatus.pending,
    this.takenAt,
  });

  final String id;
  final String scheduleId;
  final DateTime dueAt;
  DoseStatus status;
  DateTime? takenAt;

  DateTime get deadlineAt => dueAt.add(const Duration(minutes: 15));

  /// Mencegah konfirmasi sebelum jatuh tempo, setelah batas, dan duplikasi.
  bool take(DateTime now) {
    if (status != DoseStatus.pending || now.isBefore(dueAt) || now.isAfter(deadlineAt)) {
      return false;
    }
    status = DoseStatus.onTime;
    takenAt = now;
    return true;
  }

  bool expire(DateTime now) {
    if (status != DoseStatus.pending || !now.isAfter(deadlineAt)) return false;
    status = DoseStatus.missed;
    return true;
  }
}

class AdherenceSummary {
  const AdherenceSummary(this.onTime, this.missed);

  final int onTime;
  final int missed;
  int get total => onTime + missed;
  double? get percentage => total == 0 ? null : onTime / total * 100;
}
