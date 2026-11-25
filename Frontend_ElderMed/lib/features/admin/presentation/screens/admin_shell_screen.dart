import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/admin_controller.dart';
import 'admin_audit_notifications_screen.dart';
import 'admin_catalog_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_users_screen.dart';

/// 4-Tab Mobile Shell for Role Admin:
/// 0: Dashboard | 1: Pengguna | 2: Katalog (Obat / Interaksi / RS Mitra) | 3: Log & Notif
class AdminShellScreen extends ConsumerWidget {
  const AdminShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeIndex = ref.watch(
      adminControllerProvider.select((s) => s.activeTabIndex),
    );
    final unreadCount = ref.watch(
      adminControllerProvider.select((s) => s.unreadNotificationsCount),
    );
    final controller = ref.read(adminControllerProvider.notifier);

    final error = ref.watch(adminControllerProvider.select((s) => s.loadError));
    final Widget body = switch (activeIndex) {
      0 => const AdminDashboardScreen(),
      1 => const AdminUsersScreen(),
      2 => const AdminCatalogScreen(),
      _ => const AdminAuditNotificationsScreen(),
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
                Icons.dashboard_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.dashboard_rounded,
                color: AppColors.primary,
              ),
              label: 'Dashboard',
            ),
            const NavigationDestination(
              icon: Icon(
                Icons.people_outline_rounded,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.people_rounded,
                color: AppColors.primary,
              ),
              label: 'Pengguna',
            ),
            const NavigationDestination(
              icon: Icon(
                Icons.inventory_2_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.inventory_2_rounded,
                color: AppColors.primary,
              ),
              label: 'Katalog',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                backgroundColor: AppColors.dangerAccent,
                label: Text('$unreadCount'),
                child: const Icon(
                  Icons.fact_check_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
              selectedIcon: Badge(
                isLabelVisible: unreadCount > 0,
                backgroundColor: AppColors.dangerAccent,
                label: Text('$unreadCount'),
                child: const Icon(
                  Icons.fact_check_rounded,
                  color: AppColors.primary,
                ),
              ),
              label: 'Log & Notif',
            ),
          ],
        ),
      ),
    );
  }
}
