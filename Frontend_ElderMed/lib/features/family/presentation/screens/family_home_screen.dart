import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/schedule_slots.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../linking/presentation/widgets/connect_patient_card.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/family_controller.dart';

class FamilyHomeScreen extends ConsumerWidget {
  const FamilyHomeScreen({super.key});

  void _openAccountMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pengaturan Akun',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                ElderMedButton(
                  label: 'Syarat, Privasi & Disclaimer',
                  icon: Icons.policy_outlined,
                  variant: ElderMedButtonVariant.outline,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.push('${AppRoutes.terms}?viewOnly=true');
                  },
                ),
                const SizedBox(height: 10),
                ElderMedButton(
                  label: 'Keluar dari Akun',
                  icon: Icons.logout_rounded,
                  variant: ElderMedButtonVariant.danger,
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await ref.read(authControllerProvider.notifier).logout();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final state = ref.watch(familyControllerProvider);
    final notifState = ref.watch(notificationControllerProvider);
    final offlineDemo = ref.watch(offlineDemoProvider);
    final controller = ref.read(familyControllerProvider.notifier);

    return RefreshIndicator(
      onRefresh: () async {
        await controller.loadAll();
        await ref
            .read(notificationControllerProvider.notifier)
            .loadNotifications();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            ElderMedHeader(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: Row(
                children: [
                  const ElderMedLogo(size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pendamping Keluarga',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Halo, ${user?.name ?? "Keluarga"}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        key: const Key('family_notification_bell'),
                        tooltip: 'Notifikasi',
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTouchTarget,
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                        onPressed: () => controller.setTabIndex(3),
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      if (notifState.unreadCount > 0)
                        Positioned(
                          right: 2,
                          top: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.dangerAccent,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              '${notifState.unreadCount}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    key: const Key('family_account_menu'),
                    tooltip: 'Menu Akun',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                    ),
                    onPressed: () => _openAccountMenu(context, ref),
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConnectPatientCard(
                    title: 'Hubungkan Akun Orang Tua',
                    buttonLabel: 'Hubungkan Orang Tua',
                    onConnectWithCodeOrQr: (payload) async {
                      final error = await controller.connectParent(payload);
                      if (error == null && context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              backgroundColor: AppColors.safeAccent,
                              content: Text(
                                ref.read(offlineDemoProvider)
                                    ? 'Akun Orang Tua berhasil terhubung. Kode sekali pakai kini otomatis hangus.'
                                    : 'Permintaan tautan dikirim dan menunggu persetujuan.',
                              ),
                            ),
                          );
                      }
                      return error;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Row(
                    children: [
                      _FamilyMenuTile(
                        key: const Key('family_menu_schedule'),
                        icon: Icons.calendar_today_rounded,
                        label: 'Jadwal Obat',
                        onTap: () => context.push(AppRoutes.familySchedule),
                      ),
                      const SizedBox(width: 8),
                      _FamilyMenuTile(
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Scan Obat',
                        onTap: () => controller.setTabIndex(1),
                      ),
                      const SizedBox(width: 8),
                      _FamilyMenuTile(
                        icon: Icons.history_rounded,
                        label: 'Riwayat',
                        onTap: () => controller.setTabIndex(2),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pantauan Jadwal Orang Tua',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Text(
                        '${state.parents.length} terhubung',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  if (state.isLoading && state.parents.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.parents.isEmpty)
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        children: [
                          Text(
                            'Belum Ada Orang Tua Terhubung',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Masukkan kode 6 digit atau pindai QR milik Orang Tua di atas untuk memantau jadwal obat harian dari dokter.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...state.parents.map(
                      (parent) => _LinkedParentCard(
                        summary: parent,
                        onOpenSchedule: () {
                          controller.selectParent(parent.patientId);
                          context.push(AppRoutes.familySchedule);
                        },
                        onOpenHistory: () {
                          controller.selectParent(parent.patientId);
                          controller.setTabIndex(2);
                        },
                        onScanForParent: !offlineDemo && !parent.link.canScan
                            ? null
                            : () {
                                controller.selectParent(parent.patientId);
                                controller.setTabIndex(1);
                              },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FamilyMenuTile extends StatelessWidget {
  const _FamilyMenuTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: AppColors.primaryDark, size: 22),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkedParentCard extends StatelessWidget {
  const _LinkedParentCard({
    required this.summary,
    required this.onOpenSchedule,
    required this.onOpenHistory,
    required this.onScanForParent,
  });

  final LinkedParentSummary summary;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenHistory;
  final VoidCallback? onScanForParent;

  @override
  Widget build(BuildContext context) {
    final items = summary.dailyDoseItems;
    final total = items.length;
    final allDone = total > 0 && summary.completedToday == total;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.softBlueBg,
                child: Text(
                  summary.patientName.isNotEmpty
                      ? summary.patientName.substring(0, 1)
                      : 'O',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.patientName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.link.relation} • Jadwal dari dokter',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: allDone ? AppColors.safeBg : AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${summary.completedToday}/$total',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: allDone ? AppColors.safeText : AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),

          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Belum ada jadwal minum obat dari dokter hari ini.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              _buildDoseRow(items[i]),
              if (i < items.length - 1)
                const Divider(height: 1, color: AppColors.divider),
            ],

          const SizedBox(height: 12),
          ElderMedButton(
            label: 'Lihat Jadwal Obat',
            variant: ElderMedButtonVariant.secondary,
            height: 46,
            onPressed: onOpenSchedule,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElderMedButton(
                  label: 'Riwayat',
                  variant: ElderMedButtonVariant.outline,
                  height: 46,
                  onPressed: onOpenHistory,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElderMedButton(
                  label: 'Scan Obat',
                  variant: ElderMedButtonVariant.primary,
                  height: 46,
                  onPressed: onScanForParent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDoseRow(DailyDoseItem item) {
    final occ = item.occurrence;
    final (label, tone) = switch (item.status) {
      DoseStatus.onTime => ('Sudah Diminum', ClinicalTone.safe),
      DoseStatus.missed => ('Terlewat', ClinicalTone.danger),
      DoseStatus.due => ('Belum Diminum', ClinicalTone.caution),
      DoseStatus.upcoming => ('Belum Diminum', ClinicalTone.unknown),
    };
    final takenText = item.status == DoseStatus.onTime && occ?.takenAt != null
        ? 'Diminum ${DateFormat('HH:mm').format(occ!.takenAt!)} WIB'
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.time,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                Text(
                  item.period,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.drugName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.dose} • ${item.mealRule.label}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (takenText != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    takenText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.safeText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          ClinicalStatusBadge(
            label: label,
            tone: tone,
            compact: true,
          ),
        ],
      ),
    );
  }
}
