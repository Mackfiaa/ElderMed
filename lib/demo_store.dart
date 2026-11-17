import 'package:flutter/foundation.dart';

import 'models.dart';

/// Repository sementara untuk demo frontend. Tidak ada klaim autentikasi atau data klinis.
class DemoStore extends ChangeNotifier {
  DemoStore() {
    _seed();
  }

  static const patientId = 'demo-sari';
  static const familyCode = '884291';

  AppRole? role;
  String userName = '';
  bool childLinked = false;
  bool doctorLinked = false;
  final List<AppRole> pendingLinks = [];
  final List<Medicine> medicines = [];
  final List<MedicationSchedule> schedules = [];
  final List<DoseOccurrence> occurrences = [];
  int _nextId = 100;

  void _seed() {
    medicines.addAll(const [
      Medicine(
        id: 'amlodipine', name: 'Amlodipine Besylate 10 mg',
        ingredient: 'Amlodipine', strength: '10 mg',
        description: 'Contoh katalog: digunakan dalam perawatan tekanan darah tinggi sesuai arahan tenaga kesehatan.',
        sideEffects: 'Contoh informasi: pusing atau bengkak kaki. Tanyakan pada tenaga kesehatan bila ada keluhan.',
      ),
      Medicine(
        id: 'metformin', name: 'Metformin 500 mg', ingredient: 'Metformin',
        strength: '500 mg',
        description: 'Contoh katalog: digunakan dalam perawatan diabetes sesuai resep tenaga kesehatan.',
        sideEffects: 'Contoh informasi: gangguan pencernaan dapat terjadi. Periksa sumber klinis sebelum digunakan.',
      ),
      Medicine(
        id: 'vitamin', name: 'Vitamin B Complex', ingredient: 'Vitamin B kompleks',
        strength: '1 tablet',
        description: 'Informasi ilustratif. Detail kegunaan harus disesuaikan dengan produk yang terverifikasi.',
        sideEffects: 'Informasi efek samping belum tersedia pada katalog demo.',
      ),
      Medicine(
        id: 'simvastatin', name: 'Simvastatin 20 mg', ingredient: 'Simvastatin',
        strength: '20 mg',
        description: 'Contoh katalog: digunakan sesuai resep untuk pengelolaan kolesterol.',
        sideEffects: 'Informasi ilustratif. Tanyakan efek samping kepada dokter atau apoteker.',
      ),
    ]);
    schedules.addAll(const [
      MedicationSchedule(id: 's1', medicineId: 'metformin', patientId: patientId,
        dose: '1 tablet', time: '08:00', mealRule: 'Sesudah makan', source: ScheduleSource.doctor),
      MedicationSchedule(id: 's2', medicineId: 'vitamin', patientId: patientId,
        dose: '1 tablet', time: '12:00', mealRule: 'Sesudah makan', source: ScheduleSource.manual),
      MedicationSchedule(id: 's3', medicineId: 'simvastatin', patientId: patientId,
        dose: '1 tablet', time: '20:00', mealRule: 'Sesudah makan', source: ScheduleSource.doctor),
    ]);

    final today = DateTime.now();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    for (final schedule in schedules) {
      occurrences.add(DoseOccurrence(
        id: '${schedule.id}-today', scheduleId: schedule.id,
        dueAt: _dateAt(today, schedule.time),
      ));
      final historic = DoseOccurrence(
        id: '${schedule.id}-yesterday', scheduleId: schedule.id,
        dueAt: _dateAt(yesterday, schedule.time),
      );
      if (schedule.id == 's2') {
        historic.status = DoseStatus.missed;
      } else {
        historic.status = DoseStatus.onTime;
        historic.takenAt = historic.dueAt.add(const Duration(minutes: 4));
      }
      occurrences.add(historic);
    }
    refresh();
  }

  static DateTime _dateAt(DateTime date, String time) {
    final parts = time.split(':').map(int.parse).toList();
    return DateTime(date.year, date.month, date.day, parts[0], parts[1]);
  }

  void login(AppRole selectedRole, String name) {
    role = selectedRole;
    userName = name.trim().isEmpty ? _defaultName(selectedRole) : name.trim();
    notifyListeners();
  }

  void logout() {
    role = null;
    notifyListeners();
  }

  static String _defaultName(AppRole role) => switch (role) {
        AppRole.parent => 'Ibu Sari Wijaya',
        AppRole.child => 'Raka Pratama',
        AppRole.doctor => 'dr. Hendra Wijaya',
        AppRole.admin => 'Admin ElderMed',
      };

  /// Kode hanya contoh. Di produksi, server memvalidasi masa berlaku dan pemilik.
  bool requestLink(AppRole requester, String code) {
    if (code.replaceAll('-', '').trim() != familyCode ||
        (requester != AppRole.child && requester != AppRole.doctor)) return false;
    if (!pendingLinks.contains(requester) && !isLinked(requester)) {
      pendingLinks.add(requester);
      notifyListeners();
    }
    return true;
  }

  bool isLinked(AppRole requester) =>
      requester == AppRole.child ? childLinked : doctorLinked;

  void approveLink(AppRole requester) {
    if (!pendingLinks.remove(requester)) return;
    if (requester == AppRole.child) childLinked = true;
    if (requester == AppRole.doctor) doctorLinked = true;
    notifyListeners();
  }

  Medicine medicine(String id) => medicines.firstWhere((item) => item.id == id);
  MedicationSchedule schedule(String id) => schedules.firstWhere((item) => item.id == id);

  List<DoseOccurrence> occurrencesOn(DateTime day) {
    final result = occurrences.where((item) =>
        item.dueAt.year == day.year && item.dueAt.month == day.month && item.dueAt.day == day.day).toList();
    result.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return result;
  }

  void refresh() {
    final now = DateTime.now();
    bool changed = false;
    for (final occurrence in occurrences) {
      changed = occurrence.expire(now) || changed;
    }
    if (changed) notifyListeners();
  }

  bool takeDose(DoseOccurrence occurrence) {
    final taken = occurrence.take(DateTime.now());
    if (taken) notifyListeners();
    return taken;
  }

  /// Tombol demo membuka pengingat yang benar-benar memiliki deadline 15 menit.
  DoseOccurrence createDemoReminder() {
    final now = DateTime.now();
    final occurrence = DoseOccurrence(
      id: 'demo-${_nextId++}', scheduleId: 's2', dueAt: now,
    );
    occurrences.add(occurrence);
    notifyListeners();
    return occurrence;
  }

  String? addSchedule({
    required String medicineId,
    required String dose,
    required String time,
    required String mealRule,
    required ScheduleSource source,
  }) {
    final match = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time);
    if (!match || dose.trim().isEmpty || medicineId.isEmpty) {
      return 'Isi obat, dosis, dan waktu yang valid (HH:mm).';
    }
    if (schedules.any((s) => s.medicineId == medicineId && s.time == time)) {
      return 'Obat ini sudah ada pada jam yang sama.';
    }
    final id = 's${_nextId++}';
    schedules.add(MedicationSchedule(
      id: id, medicineId: medicineId, patientId: patientId,
      dose: dose.trim(), time: time, mealRule: mealRule, source: source,
    ));
    occurrences.add(DoseOccurrence(
      id: '$id-today', scheduleId: id, dueAt: _dateAt(DateTime.now(), time),
    ));
    refresh();
    notifyListeners();
    return null;
  }

  AdherenceSummary adherence(DateTime start, DateTime end) {
    int onTime = 0;
    int missed = 0;
    final now = DateTime.now();
    for (final item in occurrences) {
      if (item.dueAt.isBefore(start) || !item.dueAt.isBefore(end) || item.dueAt.isAfter(now)) continue;
      if (item.status == DoseStatus.onTime) onTime++;
      if (item.status == DoseStatus.missed) missed++;
    }
    return AdherenceSummary(onTime, missed);
  }

  void addMedicine(Medicine item) {
    medicines.add(item);
    notifyListeners();
  }
}
