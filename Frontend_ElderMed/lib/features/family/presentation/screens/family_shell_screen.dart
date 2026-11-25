import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/family_controller.dart';
import 'family_history_screen.dart';
import 'family_home_screen.dart';
import 'family_notifications_screen.dart';
import 'family_scan_tab.dart';

/// 4-Tab Mobile Shell for Role Anak:
/// 0: Orang Tua | 1: Scan Obat | 2: Riwayat | 3: Notifikasi
class FamilyShellScreen extends ConsumerWidget {
  const FamilyShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeIndex = ref.watch(
      familyControllerProvider.select((s) => s.activeTabIndex),
    );
    final unreadCount = ref.watch(
      notificationControllerProvider.select((s) => s.unreadCount),
    );
    final controller = ref.read(familyControllerProvider.notifier);

    final error = ref.watch(
      familyControllerProvider.select((s) => s.loadError),
    );
    final Widget body = switch (activeIndex) {
      0 => const FamilyHomeScreen(),
      1 => const FamilyScanTab(),
      2 => const FamilyHistoryScreen(),
      _ => const FamilyNotificationsScreen(),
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
          destinations: [
            const NavigationDestination(
              icon: Icon(
                Icons.people_outline_rounded,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.people_rounded,
                color: AppColors.primary,
              ),
              label: 'Orang Tua',
            ),
            const NavigationDestination(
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
            const NavigationDestination(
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
            NavigationDestination(
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                backgroundColor: AppColors.dangerAccent,
                label: Text('$unreadCount'),
                child: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
              selectedIcon: Badge(
                isLabelVisible: unreadCount > 0,
                backgroundColor: AppColors.dangerAccent,
                label: Text('$unreadCount'),
                child: const Icon(
                  Icons.notifications_rounded,
                  color: AppColors.primary,
                ),
              ),
              label: 'Notifikasi',
            ),
          ],
        ),
      ),
    );
  }
}
