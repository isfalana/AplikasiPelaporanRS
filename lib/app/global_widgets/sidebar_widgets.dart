import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/theme/app_colors.dart';
import '../routes/app_pages.dart';
// [MODIFIKASI] Import controller untuk fungsi reset tampilan awal menu
import '../modules/auth/controllers/dashboard_controller.dart';
import '../modules/laporan/controllers/laporan_controller.dart';
import '../modules/tindakan/controllers/tindakan_controller.dart';
import '../modules/report/controllers/report_controller.dart';
import '../modules/master/controllers/master_unit_controller.dart';
import '../modules/master/controllers/master_karyawan_controller.dart';
import '../modules/master/controllers/master_kategori_controller.dart';
import '../modules/master/controllers/master_template_tindakan_controller.dart';
import '../modules/master/controllers/master_role_controller.dart';
// [MODIFIKASI] Import password_requirement_widget untuk menampilkan dialog reset kata sandi pada profil user
import 'password_requirement_widget.dart';

class SidebarWidget extends StatelessWidget {
  static const backgroundColor = AppColors.sidebarDark;

  static PreferredSizeWidget mobileAppBar({
    required String title,
    List<Widget> actions = const [],
  }) {
    return AppBar(
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textStrong,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: AppColors.white,
      surfaceTintColor: AppColors.white,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppColors.textStrong),
      actions: actions,
    );
  }

  static Widget mobileDrawer({required Widget child}) {
    return Drawer(
      width: 280,
      backgroundColor: backgroundColor,
      child: SafeArea(child: child),
    );
  }

  const SidebarWidget({
    required this.isCollapsed,
    required this.isMobile,
    required this.currentRoute,
    required this.unitName,
    required this.employeeName,
    required this.employeeNik,
    required this.roleName,
    required this.isMasterExpanded,
    required this.permissions,
    required this.onMasterMenuTap,
    required this.onLogout,
    super.key,
  });

  final bool isCollapsed;
  final bool isMobile;
  final String currentRoute;
  final String unitName;
  final String employeeName;
  final String employeeNik;
  final String roleName;
  final bool isMasterExpanded;
  final Set<String> permissions;
  final VoidCallback onMasterMenuTap;
  final VoidCallback onLogout;

  bool _can(String permission) {
    return permissions.contains(permission) || permissions.contains('*');
  }

  bool get _canViewMaster {
    return _can('master.unit') ||
        _can('master.karyawan') ||
        _can('master.kategori') ||
        _can('master.template') ||
        _can('master.role');
  }

  @override
  Widget build(BuildContext context) {
    final profileName = employeeName.trim().isNotEmpty
        ? employeeName.trim()
        : unitName.trim();
    final initials = profileName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.substring(0, 1).toUpperCase())
        .join();

    return Container(
      color: backgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              isCollapsed ? 16 : 22,
              24,
              isCollapsed ? 16 : 22,
              28,
            ),
            child: Row(
              mainAxisAlignment: isCollapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                const Icon(
                  Icons.assignment_outlined,
                  color: AppColors.accent,
                  size: 25,
                ),
                if (!isCollapsed) ...[
                  const SizedBox(width: 12),
                  const Flexible(
                    child: Text(
                      'MyPermata Helpdesk',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          _buildSidebarItem(
            icon: Icons.dashboard_outlined,
            title: 'Dashboard',
            isSelected: currentRoute == Routes.DASHBOARD,
            isCollapsed: isCollapsed,
            onTap: _openDashboard,
          ),
          const SizedBox(height: 24),
          if (!isCollapsed)
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 0, 16, 8),
              child: Text(
                'MENU UTAMA',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          if (_can('laporan.lihat'))
            _buildSidebarItem(
              icon: Icons.send_outlined,
              title: 'Laporan',
              isSelected: currentRoute == Routes.LAPORAN,
              isCollapsed: isCollapsed,
              onTap: _openReports,
            ),
          if (_can('tindakan.lihat'))
            _buildSidebarItem(
              icon: Icons.task_alt_outlined,
              title: 'Tindakan',
              isSelected: currentRoute == Routes.TINDAKAN,
              isCollapsed: isCollapsed,
              onTap: _openActions,
            ),
          if (_can('report.lihat'))
            _buildSidebarItem(
              icon: Icons.assessment_outlined,
              title: 'Report',
              isSelected: currentRoute == Routes.REPORT,
              isCollapsed: isCollapsed,
              onTap: _openReport,
            ),
          if (_canViewMaster) ...[
            const SizedBox(height: 18),
            if (!isCollapsed)
              const Padding(
                padding: EdgeInsets.fromLTRB(22, 0, 16, 8),
                child: Text(
                  'PENGELOLAAN',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            _buildMasterMenu(),
          ],
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: 'Menu akun',
            color: AppColors.white,
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            constraints: const BoxConstraints(minWidth: 230),
            onSelected: (value) {
              if (value == 'profile') {
                showProfileDialog(
                  context,
                  name: profileName,
                  unit: unitName,
                  nik: employeeNik,
                  role: roleName,
                  initials: initials,
                );
              // [MODIFIKASI] Aksi untuk membuka dialog reset kata sandi dari popup akun
              } else if (value == 'reset_password') {
                showResetPasswordDialog(context, initialNik: employeeNik);
              } else if (value == 'logout') {
                onLogout();
              }
            },
            itemBuilder: (context) => [
              // Header menu: nama dan unit pengguna.
              PopupMenuItem<String>(
                enabled: false,
                height: 62,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      profileName.isEmpty ? 'Pengguna' : profileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textStrong,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      unitName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textWeak,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              const PopupMenuItem(
                value: 'profile',
                height: 46,
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Lihat profil',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textStrong,
                      ),
                    ),
                  ],
                ),
              ),
              // [MODIFIKASI] Opsi Lupa/Reset kata sandi pada menu profil user
              const PopupMenuItem(
                value: 'reset_password',
                height: 46,
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_reset_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Lupa / Reset kata sandi',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textStrong,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                height: 46,
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_outlined,
                      size: 19,
                      color: AppColors.error,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Keluar akun',
                      style: TextStyle(fontSize: 13, color: AppColors.error),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                isCollapsed ? 12 : 20,
                12,
                isCollapsed ? 12 : 20,
                20,
              ),
              child: Row(
                mainAxisAlignment: isCollapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.25),
                    child: Text(
                      initials.isEmpty ? 'P' : initials,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!isCollapsed) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profileName.isEmpty ? 'Pengguna' : profileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            unitName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textWeak,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.more_vert,
                      color: AppColors.textWeak,
                      size: 18,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // [MODIFIKASI] Jadikan dialog profil static agar dapat dipakai ulang oleh menu akun navigasi mobile
  static void showProfileDialog(
    BuildContext context, {
    required String name,
    required String unit,
    required String nik,
    required String role,
    required String initials,
  }) {
    final displayName = name.trim().isEmpty ? 'Pengguna' : name.trim();
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Profil pengguna',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textWeak,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup profil',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        color: AppColors.textWeak,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Text(
                          initials.isEmpty ? 'P' : initials,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textStrong,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              unit.trim().isEmpty
                                  ? 'Unit belum diatur'
                                  : unit.trim(),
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
                const Divider(height: 1, color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      _profileRow(Icons.badge_outlined, 'NIK', nik),
                      const Divider(height: 1, color: AppColors.border),
                      _profileRow(Icons.apartment_rounded, 'Unit', unit),
                      const Divider(height: 1, color: AppColors.border),
                      _profileRow(Icons.shield_outlined, 'Role', role),
                      const Divider(height: 1, color: AppColors.border),
                      _profileRow(
                        Icons.check_circle_outline_rounded,
                        'Status',
                        'Aktif',
                        accent: AppColors.success,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                  child: Column(
                    children: [
                      // [MODIFIKASI] Tombol Lupa/Reset Kata Sandi pada dialog profil user
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          showResetPasswordDialog(context, initialNik: nik);
                        },
                        icon: const Icon(Icons.lock_reset_rounded, size: 18),
                        label: const Text('Lupa / Reset Kata Sandi'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          minimumSize: const Size.fromHeight(42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textStrong,
                          side: const BorderSide(color: AppColors.divider),
                          minimumSize: const Size.fromHeight(42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _profileRow(
    IconData icon,
    String label,
    String value, {
    Color? accent,
  }) {
    final text = value.trim().isEmpty ? '-' : value.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: accent ?? AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textWeak,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: accent ?? AppColors.textStrong,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMasterMenu() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSidebarItem(
          icon: Icons.folder_open_outlined,
          title: 'Master Data',
          isSelected: false,
          isCollapsed: isCollapsed,
          trailing: isCollapsed
              ? null
              : Icon(
                  isMasterExpanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.keyboard_arrow_right_rounded,
                  color: AppColors.accent,
                  size: 20,
                ),
          onTap: onMasterMenuTap,
        ),
        if (isMasterExpanded && !isCollapsed) ...[
          if (_can('master.unit'))
            _buildMasterSubmenu(
              'Master Unit',
              isSelected: currentRoute == Routes.MASTER_UNIT,
              onTap: _openMasterUnit,
            ),
          if (_can('master.karyawan'))
            _buildMasterSubmenu(
              'Master Karyawan',
              isSelected: currentRoute == Routes.MASTER_KARYAWAN,
              onTap: _openMasterKaryawan,
            ),
          if (_can('master.kategori'))
            _buildMasterSubmenu(
              'Master Kategori',
              isSelected: currentRoute == Routes.MASTER_KATEGORI,
              onTap: _openMasterKategori,
            ),
          if (_can('master.template'))
            _buildMasterSubmenu(
              'Master Template Tindakan',
              isSelected: currentRoute == Routes.MASTER_TEMPLATE_TINDAKAN,
              onTap: _openMasterTemplateTindakan,
            ),
          // _buildMasterSubmenu('Master Tindak Lanjut'),
          if (_can('master.role'))
            _buildMasterSubmenu(
              'Master Role',
              isSelected: currentRoute == Routes.MASTER_ROLE,
              onTap: _openMasterRole,
            ),
        ],
      ],
    );
  }

  Widget _buildMasterSubmenu(
    String title, {
    VoidCallback? onTap,
    bool isSelected = false,
  }) {
    final content = Padding(
      padding: const EdgeInsets.only(left: 40, right: 12),
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.2)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            height: 36,
            child: Padding(
              padding: const EdgeInsets.only(left: 17),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? AppColors.white
                        : AppColors.white.withValues(alpha: 0.52),
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (onTap == null) {
      return Tooltip(message: 'Halaman $title belum tersedia', child: content);
    }
    return content;
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String title,
    required bool isSelected,
    required bool isCollapsed,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final item = Container(
      height: 44,
      margin: EdgeInsets.symmetric(
        horizontal: isCollapsed ? 10 : 12,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.2)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Row(
          mainAxisAlignment: isCollapsed
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(left: isCollapsed ? 0 : 12),
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? AppColors.white : AppColors.accent,
              ),
            ),
            if (!isCollapsed) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected ? AppColors.white : AppColors.accent,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (trailing != null) ...[trailing, const SizedBox(width: 10)],
            ],
          ],
        ),
      ),
    );

    return isCollapsed ? Tooltip(message: title, child: item) : item;
  }

  void _openDashboard() {
    // [MODIFIKASI] Reset tampilan awal dashboard
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().resetToInitialView();
    }
    if (currentRoute == Routes.DASHBOARD) {
      if (isMobile) {
        Get.back();
      }
      return;
    }

    if (isMobile) {
      Get.back();
    }
    Get.offNamed(Routes.DASHBOARD);
  }

  void _openReports() {
    // [MODIFIKASI] Reset tampilan awal laporan: tutup detail/edit dan tampilkan daftar laporan bersih
    if (Get.isRegistered<LaporanController>()) {
      Get.find<LaporanController>().resetToInitialView();
    }
    if (currentRoute == Routes.LAPORAN) {
      if (isMobile) {
        Get.back();
      }
      return;
    }

    if (isMobile) {
      Get.back();
    }
    Get.offNamed(Routes.LAPORAN);
  }

  void _openActions() {
    // [MODIFIKASI] Reset tampilan awal tindakan: bersihkan form dan pilih laporan default
    if (Get.isRegistered<TindakanController>()) {
      Get.find<TindakanController>().resetToInitialView();
    }
    if (currentRoute == Routes.TINDAKAN) {
      if (isMobile) Get.back();
      return;
    }

    if (isMobile) {
      Get.back();
    }
    Get.offNamed(Routes.TINDAKAN);
  }

  void _openReport() {
    // [MODIFIKASI] Reset tampilan awal rekap/report
    if (Get.isRegistered<ReportController>()) {
      Get.find<ReportController>().resetToInitialView();
    }
    if (currentRoute == Routes.REPORT) {
      if (isMobile) Get.back();
      return;
    }

    if (isMobile) Get.back();
    Get.offNamed(Routes.REPORT);
  }

  void _openMasterUnit() {
    if (Get.isRegistered<MasterUnitController>()) {
      final c = Get.find<MasterUnitController>();
      c.searchQuery.value = '';
      c.fetchUnits();
    }
    if (currentRoute == Routes.MASTER_UNIT) {
      if (isMobile) Get.back();
      return;
    }

    if (isMobile) Get.back();
    Get.offNamed(Routes.MASTER_UNIT);
  }

  void _openMasterKaryawan() {
    if (Get.isRegistered<MasterKaryawanController>()) {
      final c = Get.find<MasterKaryawanController>();
      c.searchQuery.value = '';
      c.fetchAll();
    }
    if (currentRoute == Routes.MASTER_KARYAWAN) {
      if (isMobile) Get.back();
      return;
    }

    if (isMobile) Get.back();
    Get.offNamed(Routes.MASTER_KARYAWAN);
  }

  void _openMasterKategori() {
    if (Get.isRegistered<MasterKategoriController>()) {
      final c = Get.find<MasterKategoriController>();
      c.searchQuery.value = '';
      c.fetchKategori();
    }
    if (currentRoute == Routes.MASTER_KATEGORI) {
      if (isMobile) Get.back();
      return;
    }

    if (isMobile) Get.back();
    Get.offNamed(Routes.MASTER_KATEGORI);
  }

  void _openMasterTemplateTindakan() {
    if (Get.isRegistered<MasterTemplateTindakanController>()) {
      final c = Get.find<MasterTemplateTindakanController>();
      c.searchQuery.value = '';
      c.fetchTemplate();
    }
    if (currentRoute == Routes.MASTER_TEMPLATE_TINDAKAN) {
      if (isMobile) Get.back();
      return;
    }

    if (isMobile) Get.back();
    Get.offNamed(Routes.MASTER_TEMPLATE_TINDAKAN);
  }

  void _openMasterRole() {
    if (Get.isRegistered<MasterRoleController>()) {
      final c = Get.find<MasterRoleController>();
      c.searchQuery.value = '';
      c.fetchRole();
    }
    if (currentRoute == Routes.MASTER_ROLE) {
      if (isMobile) Get.back();
      return;
    }

    if (isMobile) Get.back();
    Get.offNamed(Routes.MASTER_ROLE);
  }
}
