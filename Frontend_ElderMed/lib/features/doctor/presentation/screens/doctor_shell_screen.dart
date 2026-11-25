import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/doctor_controller.dart';
import 'doctor_history_screen.dart';
import 'doctor_home_screen.dart';
import 'doctor_schedule_screen.dart';
import 'doctor_stats_screen.dart';

/// 4-Tab Mobile Shell for Role Dokter:
/// 0: Pasien | 1: Atur Jadwal | 2: Riwayat | 3: Grafik
class DoctorShellScreen extends ConsumerWidget {
  const DoctorShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeIndex = ref.watch(
      doctorControllerProvider.select((s) => s.activeTabIndex),
    );
    final controller = ref.read(doctorControllerProvider.notifier);

    final error = ref.watch(
      doctorControllerProvider.select((s) => s.loadError),
    );
    final Widget body = switch (activeIndex) {
      0 => const DoctorHomeScreen(),
      1 => const DoctorScheduleScreen(),
      2 => const DoctorHistoryScreen(),
      _ => const DoctorStatsScreen(),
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
              icon: Icon(
                Icons.people_outline_rounded,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.people_rounded,
                color: AppColors.primary,
              ),
              label: 'Pasien',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.edit_calendar_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.edit_calendar_rounded,
                color: AppColors.primary,
              ),
              label: 'Atur Jadwal',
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
            NavigationDestination(
              icon: Icon(
                Icons.bar_chart_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.bar_chart_rounded,
                color: AppColors.primary,
              ),
              label: 'Grafik',
            ),
          ],
        ),
      ),
    );
  }
}
