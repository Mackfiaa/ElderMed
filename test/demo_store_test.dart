import 'package:flutter_test/flutter_test.dart';
import 'package:eldermed/demo_store.dart';
import 'package:eldermed/models.dart';

void main() {
  test('konfirmasi hanya sekali dalam jendela 15 menit', () {
    final due = DateTime(2026, 11, 16, 12);
    final dose = DoseOccurrence(id: 'd1', scheduleId: 's1', dueAt: due);
    expect(dose.take(due.subtract(const Duration(seconds: 1))), isFalse);
    expect(dose.take(due.add(const Duration(minutes: 15))), isTrue);
    expect(dose.take(due.add(const Duration(minutes: 15))), isFalse);
    expect(dose.status, DoseStatus.onTime);
  });

  test('setelah deadline status final adalah missed', () {
    final due = DateTime(2026, 11, 16, 12);
    final dose = DoseOccurrence(id: 'd2', scheduleId: 's1', dueAt: due);
    expect(dose.expire(due.add(const Duration(minutes: 15))), isFalse);
    expect(dose.expire(due.add(const Duration(minutes: 15, seconds: 1))), isTrue);
    expect(dose.take(due.add(const Duration(minutes: 15, seconds: 2))), isFalse);
    expect(dose.status, DoseStatus.missed);
  });

  test('statistik hanya menghitung status final pada rentang', () {
    final store = DemoStore();
    final today = DateTime.now();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final result = store.adherence(yesterday, DateTime(today.year, today.month, today.day));
    expect(result.onTime, 2);
    expect(result.missed, 1);
    expect(result.percentage, closeTo(66.67, .01));
  });

  test('kode keluarga memerlukan persetujuan pasien', () {
    final store = DemoStore();
    expect(store.requestLink(AppRole.child, '000000'), isFalse);
    expect(store.requestLink(AppRole.child, '884-291'), isTrue);
    expect(store.childLinked, isFalse);
    store.approveLink(AppRole.child);
    expect(store.childLinked, isTrue);
  });
}
