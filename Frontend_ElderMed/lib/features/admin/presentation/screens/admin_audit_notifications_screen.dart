import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/audit_log.dart';
import '../../../../domain/models/notification_item.dart';
import '../providers/admin_controller.dart';

/// Admin Notifications & Complete Audit Log Screen (Tab 3):
/// - Notifications for pending Doctor STR/SIP registrations with 1-tap review
/// - Full chronological Audit Log of all Create/Update/Delete/Verify activities
class AdminAuditNotificationsScreen extends ConsumerStatefulWidget {
  const AdminAuditNotificationsScreen({super.key});

  @override
  ConsumerState<AdminAuditNotificationsScreen> createState() =>
      _AdminAuditNotificationsScreenState();
}

class _AdminAuditNotificationsScreenState
    extends ConsumerState<AdminAuditNotificationsScreen> {
  int _sectionIndex = 0; // 0: Notifikasi Admin | 1: Audit Log Lengkap
  String? _entityFilter;

  String _formatDateTime(DateTime dt) =>
      DateFormat('d MMM yyyy • HH:mm').format(dt);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminControllerProvider);
    final controller = ref.read(adminControllerProvider.notifier);

    final entityFilters = <(String, String?)>[
      ('Semua', null),
      ('Pengguna', 'profiles'),
      ('Verifikasi Dokter', 'doctor_credentials'),
      ('Obat', 'drugs'),
      ('Interaksi', 'drug_interaction_rules'),
      ('RS Mitra', 'partner_hospitals'),
      ('Tautan', 'patient_links'),
    ];

    final filteredLogs = _entityFilter == null
        ? state.auditLogs
        : state.auditLogs.where((l) => l.entity == _entityFilter).toList();

    return Column(
      children: [
        ElderMedHeader(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notifikasi & Audit Log',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${state.pendingDoctorsCount} dokter menunggu verifikasi • ${state.auditLogs.length} catatan audit',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
              if (_sectionIndex == 0)
                TextButton(
                  key: const Key('admin_mark_all_read_button'),
                  onPressed: state.unreadNotificationsCount == 0
                      ? null
                      : () => controller.markAllNotificationsRead(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    disabledForegroundColor:
                        Colors.white.withValues(alpha: 0.45),
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Tandai Dibaca',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Top Toggle: Notifikasi Admin | Audit Log Lengkap
        Container(
          color: AppColors.cardBg,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            10,
            AppSpacing.lg,
            10,
          ),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.softBlueBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: const Key('admin_section_notifications'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => setState(() => _sectionIndex = 0),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _sectionIndex == 0
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        'Notifikasi (${state.notifications.length})',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _sectionIndex == 0
                              ? Colors.white
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    key: const Key('admin_section_audit_logs'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => setState(() => _sectionIndex = 1),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _sectionIndex == 1
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        'Audit Log (${state.auditLogs.length})',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _sectionIndex == 1
                              ? Colors.white
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        if (_sectionIndex == 0)
          Expanded(
            child: _buildNotificationsBody(
              context,
              state.notifications,
              controller,
            ),
          )
        else ...[
          Container(
            color: AppColors.cardBg,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: entityFilters.map((f) {
                  final sel = _entityFilter == f.$2;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.$1),
                      selected: sel,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.scaffoldBg,
                      side: BorderSide(
                        color: sel ? AppColors.primary : AppColors.border,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: sel ? Colors.white : AppColors.textPrimary,
                      ),
                      onSelected: (_) => setState(() => _entityFilter = f.$2),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _buildAuditLogsBody(filteredLogs)),
        ],
      ],
    );
  }

  Widget _buildNotificationsBody(
    BuildContext context,
    List<NotificationItem> items,
    AdminController controller,
  ) {
    if (items.isEmpty) {
      return const Center(child: Text('Belum ada notifikasi sistem Admin.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        final isDoctorRequest = item.type == NotificationType.linkRequest &&
            item.patientId != null;

        return InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          onTap: () {
            if (!item.isRead) controller.markNotificationRead(item.id);
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: item.isRead ? AppColors.cardBg : AppColors.softBlueBg,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: isDoctorRequest
                    ? AppColors.cautionAccent.withValues(alpha: 0.45)
                    : item.isRead
                        ? AppColors.border
                        : AppColors.primaryBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight:
                              item.isRead ? FontWeight.w600 : FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(left: 8, top: 5),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.body,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ClinicalStatusBadge(
                      label: isDoctorRequest
                          ? 'Verifikasi Dokter'
                          : item.type.label,
                      tone: isDoctorRequest
                          ? ClinicalTone.caution
                          : ClinicalTone.info,
                      compact: true,
                    ),
                    const Spacer(),
                    Text(
                      _formatDateTime(item.createdAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (isDoctorRequest) ...[
                  const SizedBox(height: 12),
                  ElderMedButton(
                    label: 'Tinjau & Verifikasi STR/SIP',
                    icon: Icons.verified_user_outlined,
                    height: 46,
                    onPressed: () {
                      controller.markNotificationRead(item.id);
                      context.push(
                        AppRoutes.adminUserDetail,
                        extra: item.patientId!,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuditLogsBody(List<AuditLog> logs) {
    if (logs.isEmpty) {
      return const Center(
        child: Text('Belum ada catatan Audit Log pada filter ini.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: logs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final log = logs[index];
        final ClinicalTone actionTone = log.action.startsWith('DELETE') ||
                log.action.startsWith('REJECT')
            ? ClinicalTone.danger
            : log.action.startsWith('UPDATE')
                ? ClinicalTone.caution
                : ClinicalTone.safe;

        return Container(
          padding: const EdgeInsets.all(15),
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
                  Flexible(
                    child: ClinicalStatusBadge(
                      label: log.action,
                      tone: actionTone,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDateTime(log.timestamp),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                log.details ?? '${log.entity} (${log.entityId})',
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Aktor: ${log.actorName ?? log.actorId} • Entitas: ${log.entity}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
