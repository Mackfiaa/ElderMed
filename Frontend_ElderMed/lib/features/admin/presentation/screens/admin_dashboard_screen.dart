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
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/admin_controller.dart';

/// Admin Dashboard (18_Admin_Dashboard):
/// - Live statistics: Users per role, Active Account Links, Drugs Catalog, Partner Hospitals
/// - Quick navigation cards to all Admin management modules
/// - Latest Audit Log activity list
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  void _openAdminAccountSheet(BuildContext context, WidgetRef ref) {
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
                  'Pengaturan Akun Admin',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                ElderMedButton(
                  label: 'Tinjau Syarat, Privasi (UU PDP) & Disclaimer',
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
    final state = ref.watch(adminControllerProvider);
    final controller = ref.read(adminControllerProvider.notifier);

    return RefreshIndicator(
      onRefresh: () => controller.loadAll(),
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
                  const ElderMedLogo(size: 50, onDarkHeader: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pusat Kontrol ElderMed',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.name ?? 'Dashboard Admin',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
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
                        key: const Key('admin_notification_bell'),
                        tooltip: 'Notifikasi & Audit Log',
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
                      if (state.unreadNotificationsCount > 0)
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
                              '${state.unreadNotificationsCount}',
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
                    key: const Key('admin_account_menu'),
                    tooltip: 'Keluar / Pengaturan',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                    ),
                    onPressed: () => _openAdminAccountSheet(context, ref),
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
                  // Pending Doctor Verification Banner (if any)
                  if (state.pendingDoctorsCount > 0) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      onTap: () => controller.setTabIndex(3),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cautionBg,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          border: Border.all(
                            color: AppColors.cautionAccent
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.pending_actions_rounded,
                              color: AppColors.cautionAccent,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${state.pendingDoctorsCount} Dokter Menunggu Verifikasi STR/SIP',
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.cautionText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Ketuk untuk meninjau kredensial & menyetujui akun dokter.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.cautionText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.cautionText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // Primary 2x2 Summary KPI Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.55,
                    children: [
                      _KpiCard(
                        icon: Icons.people_rounded,
                        label: 'Total Pengguna',
                        value: '${state.users.length}',
                        subtitle: 'Semua peran aktif',
                        bg: AppColors.softBlueBg,
                        accent: AppColors.primaryDark,
                        onTap: () => controller.setTabIndex(1),
                      ),
                      _KpiCard(
                        icon: Icons.link_rounded,
                        label: 'Koneksi Aktif',
                        value: '${state.activeLinksCount}',
                        subtitle: '${state.tokens.length} riwayat kode/QR',
                        bg: AppColors.safeBg,
                        accent: AppColors.safeText,
                        onTap: () => controller.setTabIndex(1),
                      ),
                      _KpiCard(
                        icon: Icons.medication_rounded,
                        label: 'Obat di Katalog',
                        value: '${state.drugs.length}',
                        subtitle: '${state.rules.length} aturan interaksi',
                        bg: AppColors.cautionBg,
                        accent: AppColors.cautionText,
                        onTap: () => controller.openCatalogSubTab(0),
                      ),
                      _KpiCard(
                        icon: Icons.local_hospital_rounded,
                        label: 'RS Mitra',
                        value: '${state.hospitals.length}',
                        subtitle: 'Sinkron ke Orang Tua',
                        bg: AppColors.unknownBg,
                        accent: AppColors.unknownText,
                        onTap: () => controller.openCatalogSubTab(2),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Breakdown User per Role
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Distribusi Pengguna per Peran',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ClinicalStatusBadge(
                              label:
                                  'Orang Tua: ${state.countUsersByRole(UserRole.orangTua)}',
                              tone: ClinicalTone.info,
                              compact: true,
                            ),
                            ClinicalStatusBadge(
                              label:
                                  'Anak: ${state.countUsersByRole(UserRole.anak)}',
                              tone: ClinicalTone.safe,
                              compact: true,
                            ),
                            ClinicalStatusBadge(
                              label:
                                  'Dokter: ${state.countUsersByRole(UserRole.dokter)}',
                              tone: ClinicalTone.caution,
                              compact: true,
                            ),
                            ClinicalStatusBadge(
                              label:
                                  'Admin: ${state.countUsersByRole(UserRole.admin)}',
                              tone: ClinicalTone.unknown,
                              compact: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Quick Navigation Menu (matches Figma 18_Admin_Dashboard)
                  Text(
                    'Menu Pengelolaan Sistem',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _QuickMenuTile(
                    key: const Key('admin_menu_users'),
                    icon: Icons.manage_accounts_rounded,
                    iconBg: AppColors.softBlueBg,
                    iconColor: AppColors.primaryDark,
                    title: 'Manajemen Pengguna & Kode Koneksi',
                    subtitle:
                        'CRUD user, verifikasi STR/SIP Dokter, pelacakan riwayat kode 6 digit & QR',
                    badge: '${state.users.length} Akun',
                    onTap: () => controller.setTabIndex(1),
                  ),
                  _QuickMenuTile(
                    key: const Key('admin_menu_drugs'),
                    icon: Icons.medication_liquid_rounded,
                    iconBg: AppColors.safeBg,
                    iconColor: AppColors.safeAccent,
                    title: 'Katalog Obat & Konten Suara (TTS)',
                    subtitle:
                        'Kelola generik, merek, dosis, manfaat, efek samping, dan naskah TTS',
                    badge: '${state.drugs.length} Obat',
                    onTap: () => controller.openCatalogSubTab(0),
                  ),
                  _QuickMenuTile(
                    key: const Key('admin_menu_rules'),
                    icon: Icons.science_outlined,
                    iconBg: AppColors.dangerBg,
                    iconColor: AppColors.dangerAccent,
                    title: 'Aturan Interaksi Obat',
                    subtitle:
                        'Kelola pasangan obat SAFE / CAUTION / DANGEROUS & alasan klinis',
                    badge: '${state.rules.length} Aturan',
                    onTap: () => controller.openCatalogSubTab(1),
                  ),
                  _QuickMenuTile(
                    key: const Key('admin_menu_hospitals'),
                    icon: Icons.local_hospital_rounded,
                    iconBg: AppColors.cautionBg,
                    iconColor: AppColors.cautionAccent,
                    title: 'Manajemen Rumah Sakit Mitra',
                    subtitle:
                        'CRUD RS Mitra yang otomatis tersinkron ke Empty State Orang Tua',
                    badge: '${state.hospitals.length} RS',
                    onTap: () => controller.openCatalogSubTab(2),
                  ),
                  _QuickMenuTile(
                    key: const Key('admin_menu_audit'),
                    icon: Icons.fact_check_outlined,
                    iconBg: AppColors.unknownBg,
                    iconColor: AppColors.unknownAccent,
                    title: 'Notifikasi & Audit Log Aktivitas',
                    subtitle:
                        'Pendaftaran dokter baru & catatan perubahan data (Create/Update/Delete)',
                    badge: '${state.auditLogs.length} Log',
                    onTap: () => controller.setTabIndex(3),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Recent Audit Log Activity
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Audit Log Aktivitas Terbaru',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: () => controller.setTabIndex(3),
                        child: const Text('Lihat Semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...state.auditLogs.take(4).map(
                        (log) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      log.action,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    DateFormat('d MMM, HH:mm')
                                        .format(log.timestamp),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                log.details ?? '${log.entity} (${log.entityId})',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Oleh: ${log.actorName ?? log.actorId}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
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

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.bg,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color bg;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBg,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 19, color: accent),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickMenuTile extends StatelessWidget {
  const _QuickMenuTile({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softBlueBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
