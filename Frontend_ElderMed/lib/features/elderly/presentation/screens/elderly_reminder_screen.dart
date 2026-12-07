import '../../../../data/providers/repository_providers.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/dose_occurrence.dart';
import '../providers/elderly_controller.dart';
import '../widgets/countdown_ring_widget.dart';

/// 15-Minute Medication Reminder / Alarm Screen (08_OrangTua_Pengingat_Obat).
///
/// Features:
/// - Clean, symmetrical 15-minute CustomPainter countdown ring.
/// - Large idempotent "Saya Sudah Minum Obat" button -> records ON TIME once.
/// - "Simulasikan Batas Waktu Habis" button -> records MISSED once.
class ElderlyReminderScreen extends ConsumerStatefulWidget {
  const ElderlyReminderScreen({super.key});

  @override
  ConsumerState<ElderlyReminderScreen> createState() =>
      _ElderlyReminderScreenState();
}

class _ElderlyReminderScreenState extends ConsumerState<ElderlyReminderScreen> {
  static const int _totalWindowSeconds = 15 * 60; // 15 minutes
  int _remainingSeconds = 11 * 60 + 42; // Starts at 11:42 like Figma 08 demo
  String? _trackedOccurrenceId;
  Timer? _countdownTimer;
  DateTime _lastRefresh = DateTime.now();
  bool _refreshing = false;
  Future<void> _refreshFromServer() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await ref.read(elderlyControllerProvider.notifier).loadAll();
    } catch (_) {
      // The next poll retries a read. Dose confirmations are never replayed here.
    } finally {
      _refreshing = false;
    }
  }

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  DoseOccurrence? _resolveDisplayedOccurrence(ElderlyDashboardState state) {
    if (ref.read(offlineDemoProvider) && _trackedOccurrenceId != null) {
      for (final item in state.allOccurrences) {
        if (item.id == _trackedOccurrenceId) {
          return item;
        }
      }
    }
    return state.nextActionableOccurrence;
  }

  void _startTicker() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final occ = _resolveDisplayedOccurrence(
        ref.read(elderlyControllerProvider),
      );
      if (!ref.read(offlineDemoProvider)) {
        if (occ != null && !occ.isFinalized) {
          final seconds = occ.deadlineAt
              .difference(DateTime.now())
              .inSeconds
              .clamp(0, _totalWindowSeconds);
          setState(() => _remainingSeconds = seconds);
        }
        if (!_isSubmitting &&
            DateTime.now().difference(_lastRefresh).inSeconds >= 15) {
          _lastRefresh = DateTime.now();
          _refreshFromServer();
        }
        return;
      }
      if (occ == null || occ.isFinalized) return;

      if (_remainingSeconds > 1) {
        setState(() => _remainingSeconds -= 1);
      } else if (_remainingSeconds == 1) {
        setState(() => _remainingSeconds = 0);
        _handleTimeoutMissed(occ);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _syncOccurrenceTimer(DoseOccurrence? occ) {
    if (occ == null) return;
    if (_trackedOccurrenceId != occ.id) {
      _trackedOccurrenceId = occ.id;
      if (occ.status == DoseStatus.missed) {
        _remainingSeconds = 0;
      } else if (occ.status == DoseStatus.onTime) {
        _remainingSeconds = _totalWindowSeconds;
      } else {
        _remainingSeconds = ref.read(offlineDemoProvider)
            ? 11 * 60 + 42
            : occ.deadlineAt
                  .difference(DateTime.now())
                  .inSeconds
                  .clamp(0, _totalWindowSeconds);
      }
    }
  }

  Future<void> _handleConfirmOnTime(DoseOccurrence occ) async {
    if (_isSubmitting || occ.isFinalized) return;
    setState(() => _isSubmitting = true);
    try {
      await ref.read(elderlyControllerProvider.notifier).confirmDoseOnTime(occ);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.safeAccent,
          content: Text(
            'Hebat! Obat tercatat Tepat Waktu (ON TIME) satu kali secara idempoten.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
      if (mounted && !ref.read(offlineDemoProvider)) await _refreshFromServer();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleTimeoutMissed(DoseOccurrence occ) async {
    if (_isSubmitting || occ.isFinalized) return;
    setState(() {
      _isSubmitting = true;
      _remainingSeconds = 0;
    });
    try {
      await ref
          .read(elderlyControllerProvider.notifier)
          .markDoseMissedTimeout(occ);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.dangerAccent,
          content: Text(
            'Batas 15 menit habis. Status tercatat Terlewat (MISSED) dan dilaporkan ke keluarga.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
      if (mounted && !ref.read(offlineDemoProvider)) await _refreshFromServer();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _periodName(DateTime dt) {
    if (dt.hour < 11) return 'Jadwal Pagi';
    if (dt.hour < 15) return 'Jadwal Siang';
    if (dt.hour < 18) return 'Jadwal Sore';
    return 'Jadwal Malam';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(elderlyControllerProvider);
    final occ = _resolveDisplayedOccurrence(state);
    _syncOccurrenceTimer(occ);

    final dueTimeLabel = occ != null
        ? DateFormat('HH:mm').format(occ.dueAt)
        : '--:--';
    final isOnTime = occ?.status == DoseStatus.onTime;
    final isMissed = occ?.status == DoseStatus.missed;

    return SingleChildScrollView(
      child: Column(
        children: [
          // Healthcare Blue Alarm Top Header (ref: 08_OrangTua_Pengingat_Obat)
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.alarm_rounded, size: 16, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'Waktunya Minum Obat',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  dueTimeLabel,
                  style: const TextStyle(
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: Colors.white,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  occ != null
                      ? '${_periodName(occ.dueAt)} • ${occ.mealRule?.label ?? "Sesudah Makan"}'
                      : 'Belum ada alarm aktif',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: occ == null
                ? Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.alarm_on_rounded,
                          size: 56,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum Ada Jadwal Pengingat',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Jadwal pengingat akan muncul setelah dokter mengatur resep obat Anda.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (ref.watch(offlineDemoProvider))
                          ElderMedButton(
                            label: 'Simulasikan Alarm 15 Menit',
                            icon: Icons.play_circle_outline_rounded,
                            onPressed: () async {
                              await ref
                                  .read(elderlyControllerProvider.notifier)
                                  .triggerFreshDemoAlarm();
                            },
                          ),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Medicine + Symmetrical Countdown Ring Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.softBlueBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.medication_rounded,
                                    color: AppColors.primaryDark,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        occ.drugName ?? 'Obat Terjadwal',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${occ.dose ?? "1 tablet"} • ${occ.source.label}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClinicalStatusBadge(
                              label: occ.mealRule?.label ?? 'Sesudah Makan',
                              tone: ClinicalTone.caution,
                              icon: Icons.restaurant_outlined,
                              compact: true,
                            ),
                            const SizedBox(height: 22),

                            // Clean Precision Symmetrical 15-Min Countdown Ring
                            CountdownRingWidget(
                              remainingSeconds: _remainingSeconds,
                              totalSeconds: _totalWindowSeconds,
                              isCompletedOnTime: isOnTime,
                              isMissed: isMissed,
                            ),

                            const SizedBox(height: 18),
                            Text(
                              isOnTime
                                  ? 'Konfirmasi sudah dicatat pada pukul ${occ.takenAt != null ? DateFormat("HH:mm").format(occ.takenAt!) : "--:--"} WIB.'
                                  : isMissed
                                  ? 'Batas konfirmasi 15 menit telah berakhir. Status tercatat Terlewat (MISSED).'
                                  : 'Tekan tombol hijau di bawah setelah Anda selesai meminum obat.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14.5,
                                height: 1.45,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Primary Huge Action Button: "Saya Sudah Minum Obat"
                      SizedBox(
                        height: 60,
                        child: ElevatedButton.icon(
                          key: const Key('confirm_dose_taken_button'),
                          onPressed:
                              (occ.isFinalized ||
                                  _isSubmitting ||
                                  (!ref.watch(offlineDemoProvider) &&
                                      (DateTime.now().isBefore(occ.dueAt) ||
                                          !DateTime.now().isBefore(
                                            occ.deadlineAt,
                                          ))))
                              ? null
                              : () => _handleConfirmOnTime(occ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.safeAccent,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: isOnTime
                                ? AppColors.safeBg
                                : AppColors.border,
                            disabledForegroundColor: isOnTime
                                ? AppColors.safeText
                                : AppColors.textSecondary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                            ),
                          ),
                          icon: Icon(
                            isOnTime
                                ? Icons.verified_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 26,
                          ),
                          label: Text(
                            isOnTime
                                ? 'Sudah Tercatat Tepat Waktu (ON TIME)'
                                : 'Saya Sudah Minum Obat',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Timeout Simulation Button -> records MISSED
                      if (ref.watch(offlineDemoProvider) && !occ.isFinalized)
                        ElderMedButton(
                          key: const Key('simulate_timeout_missed_button'),
                          label: 'Simulasikan Batas Waktu Habis (MISSED)',
                          icon: Icons.timer_off_outlined,
                          variant: ElderMedButtonVariant.danger,
                          isLoading: _isSubmitting,
                          onPressed: () => _handleTimeoutMissed(occ),
                        )
                      else if (ref.watch(offlineDemoProvider))
                        ElderMedButton(
                          key: const Key('trigger_new_demo_alarm_button'),
                          label: 'Simulasikan Alarm Dosis Berikutnya',
                          icon: Icons.replay_rounded,
                          variant: ElderMedButtonVariant.secondary,
                          onPressed: () async {
                            final nextOcc = await ref
                                .read(elderlyControllerProvider.notifier)
                                .triggerFreshDemoAlarm();
                            if (!mounted) return;
                            setState(() {
                              _trackedOccurrenceId = nextOcc.id;
                              _remainingSeconds = 11 * 60 + 42;
                            });
                          },
                        ),
                      const SizedBox(height: AppSpacing.md),

                      // Confirmation window notice card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isMissed
                              ? AppColors.dangerBg
                              : AppColors.softBlueBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          border: Border.all(
                            color: isMissed
                                ? AppColors.dangerAccent.withValues(alpha: 0.35)
                                : AppColors.primaryBorder,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              isMissed
                                  ? Icons.error_outline_rounded
                                  : Icons.info_outline_rounded,
                              color: isMissed
                                  ? AppColors.dangerAccent
                                  : AppColors.primaryDark,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Aturan Jendela Konfirmasi 15 Menit',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: isMissed
                                          ? AppColors.dangerText
                                          : AppColors.primaryDark,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Konfirmasi dalam 15 menit dicatat sebagai ON TIME satu kali (idempoten). Lewat 15 menit otomatis tercatat MISSED pada riwayat kalender dan laporan dokter.',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.45,
                                      color: isMissed
                                          ? AppColors.dangerText
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
