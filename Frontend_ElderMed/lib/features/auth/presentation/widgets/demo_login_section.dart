import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/enums/user_role.dart';

/// Quick 4-role Demo Login panel for easy mobile testing on physical devices.
class DemoLoginSection extends StatelessWidget {
  const DemoLoginSection({
    super.key,
    required this.isLoading,
    required this.onSelectRole,
  });

  final bool isLoading;
  final ValueChanged<UserRole> onSelectRole;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        role: UserRole.orangTua,
        title: 'Orang Tua',
        subtitle: 'Ibu Sari Wijaya',
        icon: Icons.elderly_rounded,
        bg: AppColors.softBlueBg,
        accent: AppColors.primaryDark,
      ),
      (
        role: UserRole.anak,
        title: 'Anak',
        subtitle: 'Raka Pratama',
        icon: Icons.family_restroom_rounded,
        bg: AppColors.safeBg,
        accent: AppColors.safeText,
      ),
      (
        role: UserRole.dokter,
        title: 'Dokter',
        subtitle: 'dr. Hendra, Sp.PD',
        icon: Icons.medical_services_outlined,
        bg: AppColors.cautionBg,
        accent: AppColors.cautionText,
      ),
      (
        role: UserRole.admin,
        title: 'Admin',
        subtitle: 'Admin Klinis',
        icon: Icons.admin_panel_settings_outlined,
        bg: AppColors.unknownBg,
        accent: AppColors.unknownText,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Demo Login Cepat',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pilih salah satu peran untuk langsung mencoba aplikasi di HP',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.05,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              return Material(
                color: item.bg,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  onTap: isLoading ? null : () => onSelectRole(item.role),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.buttonHeight,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(
                        color: item.accent.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.icon,
                            size: 20,
                            color: item.accent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: item.accent,
                                ),
                              ),
                              Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
