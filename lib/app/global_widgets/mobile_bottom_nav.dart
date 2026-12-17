import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../core/theme/app_colors.dart';
import '../data/services/master_data_store.dart';
import '../modules/auth/controllers/dashboard_controller.dart';
import '../modules/laporan/controllers/laporan_controller.dart';
import '../modules/master/controllers/master_karyawan_controller.dart';
import '../modules/master/controllers/master_kategori_controller.dart';
import '../modules/master/controllers/master_role_controller.dart';
import '../modules/master/controllers/master_template_tindakan_controller.dart';
import '../modules/master/controllers/master_unit_controller.dart';
import '../modules/report/controllers/report_controller.dart';
import '../modules/tindakan/controllers/tindakan_controller.dart';
import '../routes/app_pages.dart';
import 'notification_bell_widget.dart';
import 'password_requirement_widget.dart';
import 'sidebar_widgets.dart';

// [MODIFIKASI] Navigasi bawah bergaya Telegram Mobile khusus Android & iOS (tampilan Web tetap memakai Sidebar)
class MobileBottomNavBar extends StatelessWidget {
  const MobileBottomNavBar({
    super.key,
    required this.currentRoute,
    required this.permissions,
  });

  final String currentRoute;
  final Set<String> permissions;

  bool _can(String permission) {
    return permissions.contains(permission) ||
        permissions.contains(MasterDataStore.wildcardPermission);
  }

  bool get _canViewMaster {
    return _can('master.unit') ||
        _can('master.karyawan') ||
        _can('master.kategori') ||
        _can('master.template') ||
        _can('master.role');
  }

  bool get _isMasterRoute {
    return currentRoute == Routes.MASTER_UNIT ||
        currentRoute == Routes.MASTER_KARYAWAN ||
        currentRoute == Routes.MASTER_KATEGORI ||
        currentRoute == Routes.MASTER_TEMPLATE_TINDAKAN ||
        currentRoute == Routes.MASTER_ROLE;
  }

  /// AppBar mobile bersih tanpa tombol hamburger drawer, dengan lonceng notifikasi & tombol profil di kanan atas.
  static PreferredSizeWidget buildAppBar(
    BuildContext context, {
    required String title,
    required DashboardController dashboardController,
    List<Widget> extraActions = const [],
  }) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.white,
      surfaceTintColor: AppColors.white,
      elevation: 0,
      titleSpacing: 16,
      shape: const Border(
        bottom: BorderSide(color: AppColors.border),
      ),
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textStrong,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      actions: [
        const NotificationBellWidget(),
        ...extraActions,
        _MobileAccountButton(
          parentContext: context,
          dashboardController: dashboardController,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalMargin = screenWidth < 360 ? 10.0 : 12.0;

    final tabs = <Widget>[
      _MobileNavTab(
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        label: 'Dashboard',
        isSelected: currentRoute == Routes.DASHBOARD,
        onTap: () => _openRoute(Routes.DASHBOARD),
      ),
      if (_can('laporan.lihat'))
        _MobileNavTab(
          icon: Icons.send_outlined,
          activeIcon: Icons.send_rounded,
          label: 'Laporan',
          isSelected: currentRoute == Routes.LAPORAN,
          onTap: () => _openRoute(Routes.LAPORAN),
        ),
      if (_can('tindakan.lihat'))
        _MobileNavTab(
          icon: Icons.task_alt_outlined,
          activeIcon: Icons.task_alt_rounded,
          label: 'Tindakan',
          isSelected: currentRoute == Routes.TINDAKAN,
          onTap: () => _openRoute(Routes.TINDAKAN),
        ),
      if (_can('report.lihat'))
        _MobileNavTab(
          icon: Icons.assessment_outlined,
          activeIcon: Icons.assessment_rounded,
          label: 'Report',
          isSelected: currentRoute == Routes.REPORT,
          onTap: () => _openRoute(Routes.REPORT),
        ),
      if (_canViewMaster)
        _MobileNavTab(
          icon: Icons.folder_open_outlined,
          activeIcon: Icons.folder_rounded,
          label: 'Master',
          isSelected: _isMasterRoute,
          onTap: () => _showMasterSheet(context),
        ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalMargin,
          6,
          horizontalMargin,
          10,
        ),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.sidebarDark.withValues(alpha: 0.10),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        for (final tab in tabs) Expanded(child: tab),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openRoute(String route) {
    if (route == Routes.DASHBOARD) {
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().resetToInitialView();
      }
    } else if (route == Routes.LAPORAN) {
      if (Get.isRegistered<LaporanController>()) {
        Get.find<LaporanController>().resetToInitialView();
      }
    } else if (route == Routes.TINDAKAN) {
      if (Get.isRegistered<TindakanController>()) {
        Get.find<TindakanController>().resetToInitialView();
      }
    } else if (route == Routes.REPORT) {
      if (Get.isRegistered<ReportController>()) {
        Get.find<ReportController>().resetToInitialView();
      }
    } else if (route == Routes.MASTER_UNIT) {
      if (Get.isRegistered<MasterUnitController>()) {
        final c = Get.find<MasterUnitController>();
        c.searchQuery.value = '';
        c.fetchUnits();
      }
    } else if (route == Routes.MASTER_KARYAWAN) {
      if (Get.isRegistered<MasterKaryawanController>()) {
        final c = Get.find<MasterKaryawanController>();
        c.searchQuery.value = '';
        c.fetchAll();
      }
    } else if (route == Routes.MASTER_KATEGORI) {
      if (Get.isRegistered<MasterKategoriController>()) {
        final c = Get.find<MasterKategoriController>();
        c.searchQuery.value = '';
        c.fetchKategori();
      }
    } else if (route == Routes.MASTER_TEMPLATE_TINDAKAN) {
      if (Get.isRegistered<MasterTemplateTindakanController>()) {
        final c = Get.find<MasterTemplateTindakanController>();
        c.searchQuery.value = '';
        c.fetchTemplate();
      }
    } else if (route == Routes.MASTER_ROLE) {
      if (Get.isRegistered<MasterRoleController>()) {
        final c = Get.find<MasterRoleController>();
        c.searchQuery.value = '';
        c.fetchRole();
      }
    }

    if (currentRoute == route) {
      return;
    }
    Get.offNamed(route);
  }

  void _showMasterSheet(BuildContext context) {
    final items = <_MasterSheetItem>[
      if (_can('master.unit'))
        const _MasterSheetItem(
          title: 'Master Unit',
          subtitle: 'Kelola daftar unit dan ruangan RS',
          icon: Icons.apartment_rounded,
          route: Routes.MASTER_UNIT,
        ),
      if (_can('master.karyawan'))
        const _MasterSheetItem(
          title: 'Master Karyawan',
          subtitle: 'Kelola data pengguna dan penugasan',
          icon: Icons.badge_outlined,
          route: Routes.MASTER_KARYAWAN,
        ),
      if (_can('master.kategori'))
        const _MasterSheetItem(
          title: 'Master Kategori',
          subtitle: 'Kelola jenis kategori laporan',
          icon: Icons.category_outlined,
          route: Routes.MASTER_KATEGORI,
        ),
      if (_can('master.template'))
        const _MasterSheetItem(
          title: 'Master Template Tindakan',
          subtitle: 'Kelola template langkah tindak lanjut',
          icon: Icons.playlist_add_check_rounded,
          route: Routes.MASTER_TEMPLATE_TINDAKAN,
        ),
      if (_can('master.role'))
        const _MasterSheetItem(
          title: 'Master Role',
          subtitle: 'Kelola role dan hak akses menu',
          icon: Icons.shield_outlined,
          route: Routes.MASTER_ROLE,
        ),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Master Data',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textStrong,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih menu pengelolaan data',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textWeak,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final item in items)
                    _buildMasterSheetTile(
                      item: item,
                      isSelected: currentRoute == item.route,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _openRoute(item.route);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMasterSheetTile({
    required _MasterSheetItem item,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.08)
            : AppColors.surface.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onTap: onTap,
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.14)
                  : AppColors.white,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              item.icon,
              size: 20,
              color: isSelected ? AppColors.primary : AppColors.textStrong,
            ),
          ),
          title: Text(
            item.title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? AppColors.primary : AppColors.textStrong,
            ),
          ),
          subtitle: Text(
            item.subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textWeak,
            ),
          ),
          trailing: isSelected
              ? const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 20,
                )
              : const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textWeak,
                  size: 20,
                ),
        ),
      ),
    );
  }
}

class _MobileNavTab extends StatelessWidget {
  const _MobileNavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.06 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: Icon(
                  isSelected ? activeIcon : icon,
                  size: 22,
                  color: isSelected ? AppColors.primary : AppColors.textWeak,
                ),
              ),
              const SizedBox(height: 2),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textWeak,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MasterSheetItem {
  const _MasterSheetItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
}

class _MobileAccountButton extends StatelessWidget {
  const _MobileAccountButton({
    required this.parentContext,
    required this.dashboardController,
  });

  final BuildContext parentContext;
  final DashboardController dashboardController;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final activeNik = dashboardController.activeNik.value.trim();
      final employeeName = dashboardController.employeeName.value.trim();
      final unitName = dashboardController.unitName.value.trim();
      final store = MasterDataStore.ensure();
      var roleId = activeNik.isEmpty ? '' : store.employeeRole(activeNik);
      if (roleId.isEmpty && dashboardController.activeRoleId.value.isNotEmpty) {
        roleId = dashboardController.activeRoleId.value.trim();
      }
      final roleName = roleId.isEmpty ? '' : store.roleName(roleId);

      final profileName = employeeName.isNotEmpty ? employeeName : unitName;
      final initials = profileName
          .split(RegExp(r'\s+'))
          .where((part) => part.isNotEmpty)
          .take(2)
          .map((part) => part.substring(0, 1).toUpperCase())
          .join();

      return Tooltip(
        message: 'Menu akun',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _showAccountSheet(
              parentContext,
              name: profileName,
              unit: unitName,
              nik: activeNik,
              role: roleName,
              initials: initials,
              onLogout: dashboardController.logout,
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                child: Text(
                  initials.isEmpty ? 'P' : initials,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  void _showAccountSheet(
    BuildContext parentContext, {
    required String name,
    required String unit,
    required String nik,
    required String role,
    required String initials,
    required VoidCallback onLogout,
  }) {
    final displayName = name.trim().isEmpty ? 'Pengguna' : name.trim();
    final displayUnit = unit.trim().isEmpty ? 'Unit belum diatur' : unit.trim();
    final displayRole = role.trim();

    showModalBottomSheet<void>(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.14,
                          ),
                          child: Text(
                            initials.isEmpty ? 'P' : initials,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textStrong,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                displayRole.isNotEmpty
                                    ? '$displayUnit · $displayRole'
                                    : displayUnit,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textWeak,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _accountActionTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Lihat Profil',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      SidebarWidget.showProfileDialog(
                        parentContext,
                        name: name,
                        unit: unit,
                        nik: nik,
                        role: role,
                        initials: initials,
                      );
                    },
                  ),
                  _accountActionTile(
                    icon: Icons.lock_reset_rounded,
                    label: 'Lupa / Reset Kata Sandi',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      showResetPasswordDialog(parentContext, initialNik: nik);
                    },
                  ),
                  const SizedBox(height: 4),
                  _accountActionTile(
                    icon: Icons.logout_outlined,
                    label: 'Keluar Akun',
                    color: AppColors.error,
                    isDestructive: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onLogout();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _accountActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isDestructive
            ? AppColors.error.withValues(alpha: 0.06)
            : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isDestructive
                ? AppColors.error.withValues(alpha: 0.22)
                : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onTap: onTap,
          leading: Icon(icon, size: 20, color: color),
          title: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: isDestructive ? AppColors.error : AppColors.textStrong,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: isDestructive ? AppColors.error : AppColors.textWeak,
          ),
        ),
      ),
    );
  }
}
