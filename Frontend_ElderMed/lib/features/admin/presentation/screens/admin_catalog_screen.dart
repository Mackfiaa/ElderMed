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
import '../../../../domain/models/models.dart';
import '../providers/admin_controller.dart';

/// Admin Master Data Management Hub (Tab 2):
/// 0: Katalog Obat | 1: Aturan Interaksi | 2: Rumah Sakit Mitra
class AdminCatalogScreen extends ConsumerStatefulWidget {
  const AdminCatalogScreen({super.key});

  @override
  ConsumerState<AdminCatalogScreen> createState() => _AdminCatalogScreenState();
}

class _AdminCatalogScreenState extends ConsumerState<AdminCatalogScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete({
    required String title,
    required String message,
    required Future<void> Function() onDelete,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message, style: const TextStyle(fontSize: 14.5)),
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
    if (ok == true) {
      await onDelete();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            backgroundColor: AppColors.primaryDark,
            content: Text('Data berhasil dihapus & dicatat di Audit Log.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminControllerProvider);
    final controller = ref.read(adminControllerProvider.notifier);
    final subTab = state.activeCatalogSubTab;
    final q = _query.trim().toLowerCase();

    final (title, subtitle, addLabel, addKey) = switch (subTab) {
      0 => (
          'Katalog Obat & TTS',
          'Kelola Master Obat & konten suara bahasa Indonesia',
          'Tambah Obat',
          const Key('admin_add_drug_button'),
        ),
      1 => (
          'Aturan Interaksi Obat',
          'Kelola pasangan obat SAFE / CAUTION / DANGEROUS',
          'Tambah Aturan',
          const Key('admin_add_rule_button'),
        ),
      _ => (
          'Rumah Sakit Mitra',
          'Sinkron otomatis ke Empty State Beranda Orang Tua',
          'Tambah RS',
          const Key('admin_add_hospital_button'),
        ),
    };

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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    key: addKey,
                    onPressed: () {
                      if (subTab == 0) {
                        context.push(AppRoutes.adminDrugForm);
                      } else if (subTab == 1) {
                        context.push(AppRoutes.adminRuleForm);
                      } else {
                        context.push(AppRoutes.adminHospitalForm);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      addLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: subTab == 0
                      ? 'Cari merek, generik, atau kekuatan dosis...'
                      : subTab == 1
                          ? 'Cari pasangan obat atau tingkat keparahan...'
                          : 'Cari nama RS Mitra, kota, atau spesialisasi...',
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

        // 3 Sub-Tabs: Katalog Obat | Aturan Interaksi | RS Mitra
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
                _SubTabButton(
                  key: const Key('admin_subtab_drugs'),
                  label: 'Obat (${state.drugs.length})',
                  selected: subTab == 0,
                  onTap: () => controller.setCatalogSubTab(0),
                ),
                _SubTabButton(
                  key: const Key('admin_subtab_rules'),
                  label: 'Interaksi (${state.rules.length})',
                  selected: subTab == 1,
                  onTap: () => controller.setCatalogSubTab(1),
                ),
                _SubTabButton(
                  key: const Key('admin_subtab_hospitals'),
                  label: 'RS Mitra (${state.hospitals.length})',
                  selected: subTab == 2,
                  onTap: () => controller.setCatalogSubTab(2),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        // Sub-Tab Body
        Expanded(
          child: switch (subTab) {
            0 => _buildDrugsList(state.drugs, q),
            1 => _buildRulesList(state.rules, q),
            _ => _buildHospitalsList(state.hospitals, q),
          },
        ),
      ],
    );
  }

  Widget _buildDrugsList(List<Drug> allDrugs, String q) {
    final drugs = q.isEmpty
        ? allDrugs
        : allDrugs
            .where(
              (d) =>
                  d.brand.toLowerCase().contains(q) ||
                  d.genericName.toLowerCase().contains(q) ||
                  d.strength.toLowerCase().contains(q),
            )
            .toList();

    if (drugs.isEmpty) {
      return const Center(child: Text('Obat tidak ditemukan di katalog.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: drugs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final d = drugs[index];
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
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${d.genericName} • ${d.form}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ClinicalStatusBadge(
                    label: d.ttsScript != null ? 'TTS Siap' : 'Teks',
                    tone: d.ttsScript != null
                        ? ClinicalTone.safe
                        : ClinicalTone.unknown,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElderMedButton(
                      label: 'Detail',
                      icon: Icons.visibility_outlined,
                      variant: ElderMedButtonVariant.primary,
                      height: 44,
                      onPressed: () =>
                          context.push(AppRoutes.adminDrugDetail, extra: d.id),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElderMedButton(
                      label: 'Edit',
                      icon: Icons.edit_outlined,
                      variant: ElderMedButtonVariant.secondary,
                      height: 44,
                      onPressed: () =>
                          context.push(AppRoutes.adminDrugForm, extra: d),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 46,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Hapus Obat',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.dangerBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _confirmDelete(
                        title: 'Hapus Obat?',
                        message:
                            'Hapus "${d.displayName}" dari Master Katalog Obat?',
                        onDelete: () => ref
                            .read(adminControllerProvider.notifier)
                            .deleteDrug(d),
                      ),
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
    );
  }

  Widget _buildRulesList(List<DrugInteractionRule> allRules, String q) {
    final rules = q.isEmpty
        ? allRules
        : allRules
            .where(
              (r) =>
                  (r.drugAName ?? r.drugAId).toLowerCase().contains(q) ||
                  (r.drugBName ?? r.drugBId).toLowerCase().contains(q) ||
                  r.severity.apiValue.toLowerCase().contains(q) ||
                  r.rationale.toLowerCase().contains(q),
            )
            .toList();

    if (rules.isEmpty) {
      return const Center(child: Text('Belum ada aturan interaksi yang cocok.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: rules.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final rule = rules[index];
        final tone = switch (rule.severity) {
          InteractionSeverity.safe => ClinicalTone.safe,
          InteractionSeverity.caution => ClinicalTone.caution,
          InteractionSeverity.dangerous => ClinicalTone.danger,
          InteractionSeverity.unknown => ClinicalTone.unknown,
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
                children: [
                  ClinicalStatusBadge(
                    label: rule.severity.apiValue,
                    tone: tone,
                    compact: true,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      rule.source,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${rule.drugAName ?? rule.drugAId}  +  ${rule.drugBName ?? rule.drugBId}',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                rule.rationale,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElderMedButton(
                      label: 'Edit Aturan',
                      icon: Icons.edit_outlined,
                      variant: ElderMedButtonVariant.secondary,
                      height: 44,
                      onPressed: () =>
                          context.push(AppRoutes.adminRuleForm, extra: rule),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElderMedButton(
                      label: 'Hapus',
                      icon: Icons.delete_outline_rounded,
                      variant: ElderMedButtonVariant.danger,
                      height: 44,
                      onPressed: () => _confirmDelete(
                        title: 'Hapus Aturan Interaksi?',
                        message:
                            'Hapus aturan antara ${rule.drugAName ?? rule.drugAId} dan ${rule.drugBName ?? rule.drugBId}?',
                        onDelete: () => ref
                            .read(adminControllerProvider.notifier)
                            .deleteRule(rule),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHospitalsList(List<PartnerHospital> allHospitals, String q) {
    final hospitals = q.isEmpty
        ? allHospitals
        : allHospitals
            .where(
              (h) =>
                  h.name.toLowerCase().contains(q) ||
                  h.city.toLowerCase().contains(q) ||
                  h.address.toLowerCase().contains(q) ||
                  h.specialties.any((s) => s.toLowerCase().contains(q)),
            )
            .toList();

    if (hospitals.isEmpty) {
      return const Center(child: Text('Belum ada RS Mitra yang cocok.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: hospitals.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final h = hospitals[index];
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          h.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${h.address} • ${h.city}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ClinicalStatusBadge(
                    label: h.isVerifiedPartner ? 'Aktif' : 'Nonaktif',
                    tone: h.isVerifiedPartner
                        ? ClinicalTone.safe
                        : ClinicalTone.unknown,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Telp: ${h.phone}${h.emergencyPhone != null ? " • IGD: ${h.emergencyPhone}" : ""}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Layanan: ${h.specialtiesSummary}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElderMedButton(
                      label: 'Edit RS',
                      icon: Icons.edit_outlined,
                      variant: ElderMedButtonVariant.secondary,
                      height: 44,
                      onPressed: () =>
                          context.push(AppRoutes.adminHospitalForm, extra: h),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElderMedButton(
                      label: h.isVerifiedPartner ? 'Nonaktifkan' : 'Aktifkan',
                      icon: Icons.power_settings_new_rounded,
                      variant: ElderMedButtonVariant.outline,
                      height: 44,
                      onPressed: () {
                        ref
                            .read(adminControllerProvider.notifier)
                            .updateHospital(
                              h.copyWith(
                                isVerifiedPartner: !h.isVerifiedPartner,
                              ),
                            );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 46,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Hapus RS Mitra',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.dangerBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _confirmDelete(
                        title: 'Hapus RS Mitra?',
                        message:
                            'Hapus "${h.name}" dari daftar RS Mitra? Data juga akan hilang dari Empty State Orang Tua.',
                        onDelete: () => ref
                            .read(adminControllerProvider.notifier)
                            .deleteHospital(h),
                      ),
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
    );
  }
}

class _SubTabButton extends StatelessWidget {
  const _SubTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 42,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }
}
