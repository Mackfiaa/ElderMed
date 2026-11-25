import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../../domain/models/user_profile.dart';
import '../providers/admin_controller.dart';

/// Admin User Management Screen (19_Admin_Kelola_Pengguna).
/// - Tabs: Semua | Orang Tua | Anak | Dokter | Admin
/// - Search bar + Full CRUD (Detail, Tambah, Edit, Hapus)
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  UserRole? _roleFilter; // null => Semua

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteUser(UserProfile user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Akun Pengguna?'),
        content: Text(
          'Akun "${user.name}" (${user.email}) akan dihapus dari sistem dan tercatat pada Audit Log.',
          style: const TextStyle(fontSize: 14.5, height: 1.5),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: ElderMedButton(
                  label: 'Batal',
                  variant: ElderMedButtonVariant.outline,
                  height: 46,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElderMedButton(
                  label: 'Hapus',
                  variant: ElderMedButtonVariant.danger,
                  height: 46,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(adminControllerProvider.notifier).deleteUser(user);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.primaryDark,
            content: Text('Pengguna "${user.name}" telah dihapus.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminControllerProvider);
    final q = _query.trim().toLowerCase();

    final filteredUsers = state.users.where((u) {
      final matchesRole = _roleFilter == null || u.role == _roleFilter;
      if (!matchesRole) return false;
      if (q.isEmpty) return true;
      return u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.phone.toLowerCase().contains(q) ||
          (u.doctorCredential?.hospital.toLowerCase().contains(q) ?? false);
    }).toList();

    final tabs = <(String, UserRole?)>[
      ('Semua (${state.users.length})', null),
      ('Orang Tua', UserRole.orangTua),
      ('Anak', UserRole.anak),
      ('Dokter', UserRole.dokter),
      ('Admin', UserRole.admin),
    ];

    return Column(
      children: [
        ElderMedHeader(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kelola Pengguna',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'CRUD akun, verifikasi Dokter & pelacakan kode/QR',
                          style: TextStyle(fontSize: 13, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    key: const Key('admin_add_user_button'),
                    onPressed: () => context.push(AppRoutes.adminUserForm),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text(
                      'Tambah',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('admin_user_search_field'),
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari nama, email, HP, atau rumah sakit...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primaryDark,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),

        // 5 Category Tabs: Semua, Orang Tua, Anak, Dokter, Admin
        Container(
          color: AppColors.cardBg,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: tabs.map((tab) {
                final selected = _roleFilter == tab.$2;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(tab.$1),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.scaffoldBg,
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _roleFilter = tab.$2),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const Divider(height: 1),

        // User Cards List
        Expanded(
          child: filteredUsers.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Tidak ada pengguna yang cocok dengan pencarian.'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  itemCount: filteredUsers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    final linkedCount = state.linksForUser(user.id).length;
                    final tokensCount = state.tokensForUser(user.id).length;

                    final ClinicalTone roleTone = switch (user.role) {
                      UserRole.orangTua => ClinicalTone.info,
                      UserRole.anak => ClinicalTone.safe,
                      UserRole.dokter => ClinicalTone.caution,
                      UserRole.admin => ClinicalTone.unknown,
                    };

                    return Container(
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.softBlueBg,
                                child: Text(
                                  user.name.isNotEmpty
                                      ? user.name.substring(0, 1)
                                      : 'U',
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
                                      user.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${user.email} • ${user.phone}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ClinicalStatusBadge(
                                label: user.role.shortLabel,
                                tone: roleTone,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ClinicalStatusBadge(
                                label: '$linkedCount Koneksi Akun',
                                tone: ClinicalTone.info,
                                icon: Icons.link_rounded,
                                compact: true,
                              ),
                              ClinicalStatusBadge(
                                label: '$tokensCount Riwayat Kode/QR',
                                tone: ClinicalTone.unknown,
                                icon: Icons.qr_code_2_rounded,
                                compact: true,
                              ),
                              if (user.doctorCredential != null)
                                ClinicalStatusBadge(
                                  label: user
                                      .doctorCredential!
                                      .verificationStatus
                                      .label,
                                  tone: user.doctorCredential!
                                              .verificationStatus ==
                                          DoctorVerificationStatus.verified
                                      ? ClinicalTone.safe
                                      : user.doctorCredential!
                                                  .verificationStatus ==
                                              DoctorVerificationStatus.rejected
                                          ? ClinicalTone.danger
                                          : ClinicalTone.caution,
                                  compact: true,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: ElderMedButton(
                                  label: 'Detail & Kode',
                                  icon: Icons.visibility_outlined,
                                  variant: ElderMedButtonVariant.primary,
                                  height: 44,
                                  onPressed: () => context.push(
                                    AppRoutes.adminUserDetail,
                                    extra: user.id,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: ElderMedButton(
                                  label: 'Edit',
                                  icon: Icons.edit_outlined,
                                  variant: ElderMedButtonVariant.secondary,
                                  height: 44,
                                  onPressed: () => context.push(
                                    AppRoutes.adminUserForm,
                                    extra: user,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 46,
                                height: 44,
                                child: IconButton(
                                  tooltip: 'Hapus Pengguna',
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.dangerBg,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () => _confirmDeleteUser(user),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.dangerAccent,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
