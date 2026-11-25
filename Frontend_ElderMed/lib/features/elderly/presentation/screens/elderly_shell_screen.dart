import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../scan/presentation/screens/scan_medicine_screen.dart';
import '../providers/elderly_controller.dart';
import 'elderly_history_screen.dart';
import 'elderly_home_screen.dart';
import 'elderly_reminder_screen.dart';

/// Main 4-Tab Mobile Shell for Role Orang Tua:
/// 0: Beranda | 1: Scan Obat | 2: Pengingat (15 Menit) | 3: Riwayat
///
/// Mounts the camera tab lazily so camera hardware is only active when needed.
class ElderlyShellScreen extends ConsumerWidget {
  const ElderlyShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeIndex = ref.watch(
      elderlyControllerProvider.select((s) => s.activeTabIndex),
    );
    final controller = ref.read(elderlyControllerProvider.notifier);

    final error = ref.watch(
      elderlyControllerProvider.select((s) => s.loadError),
    );
    final Widget body = switch (activeIndex) {
      0 => const ElderlyHomeScreen(),
      1 => const ScanMedicineScreen(showBackButton: false),
      2 => const ElderlyReminderScreen(),
      _ => const ElderlyHistoryScreen(),
    };

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: error == null
          ? body
          : Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: controller.loadAll,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardBg,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: activeIndex,
          height: 74,
          backgroundColor: AppColors.cardBg,
          indicatorColor: AppColors.softBlueBg,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: controller.setTabIndex,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.qr_code_scanner_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.primary,
              ),
              label: 'Scan Obat',
            ),
            NavigationDestination(
              icon: Icon(Icons.alarm_outlined, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.alarm_rounded, color: AppColors.primary),
              label: 'Pengingat',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.history_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.history_rounded,
                color: AppColors.primary,
              ),
              label: 'Riwayat',
            ),
          ],
        ),
      ),
    );
  }
}
