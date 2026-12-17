import 'package:aplikasilaporan/app/data/services/master_data_store.dart';
import 'package:aplikasilaporan/app/global_widgets/main_layout_widget.dart';
import 'package:aplikasilaporan/app/global_widgets/mobile_bottom_nav.dart';
import 'package:aplikasilaporan/app/global_widgets/sidebar_widgets.dart';
import 'package:aplikasilaporan/app/routes/app_pages.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> initPrefs({
    String nik = 'NIK-001',
    String nama = 'Admin IT',
    String unit = 'UNIT-IT',
    String roleId = 'ROLE-01',
  }) async {
    SharedPreferences.setMockInitialValues({
      'jwt_token': 'test-token',
      'id_nik': nik,
      'nama_karyawan': nama,
      'unit_name': unit,
      'id_role': roleId,
    });
    final prefs = await SharedPreferences.getInstance();
    Get.put<SharedPreferences>(prefs, permanent: true);
  }

  Future<void> runWithPlatform(
    WidgetTester tester, {
    required TargetPlatform platform,
    required Size size,
    required Future<void> Function() body,
    String title = 'Dashboard',
    String initialRoute = Routes.DASHBOARD,
  }) async {
    debugDefaultTargetPlatformOverride = platform;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      Get.reset();
    });

    try {
      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: initialRoute,
          getPages: [
            GetPage(
              name: Routes.DASHBOARD,
              page: () => MainLayoutWidget(
                title: title,
                child: const Center(child: Text('Konten Dashboard')),
              ),
            ),
            GetPage(
              name: Routes.LAPORAN,
              page: () => const MainLayoutWidget(
                title: 'Laporan',
                child: Center(child: Text('Konten Laporan')),
              ),
            ),
            GetPage(
              name: Routes.TINDAKAN,
              page: () => const MainLayoutWidget(
                title: 'Tindakan',
                child: Center(child: Text('Konten Tindakan')),
              ),
            ),
            GetPage(
              name: Routes.REPORT,
              page: () => const MainLayoutWidget(
                title: 'Report',
                child: Center(child: Text('Konten Report')),
              ),
            ),
            GetPage(
              name: Routes.MASTER_UNIT,
              page: () => const MainLayoutWidget(
                title: 'Master Unit',
                child: Center(child: Text('Konten Master Unit')),
              ),
            ),
          ],
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await body();
    } finally {
      // Harus di-reset sebelum test body berakhir agar _verifyInvariants Flutter lulus
      debugDefaultTargetPlatformOverride = null;
    }
  }

  void setRolePermissions(String idRole, List<String> permissions) {
    final store = MasterDataStore.ensure();
    final index = store.listRole.indexWhere(
      (role) => role['id_role']?.toString() == idRole,
    );
    store.listRole[index] = {
      ...store.listRole[index],
      'permissions': permissions,
    };
  }

  for (final size in const [Size(390, 844), Size(320, 800)]) {
    testWidgets(
      'Android ${size.width.toInt()}x${size.height.toInt()} menampilkan bottom nav bergaya Telegram tanpa drawer',
      (tester) async {
        await initPrefs();
        await runWithPlatform(
          tester,
          platform: TargetPlatform.android,
          size: size,
          body: () async {
            final bottomNav = find.byType(MobileBottomNavBar);
            expect(bottomNav, findsOneWidget);
            expect(find.byType(SidebarWidget), findsNothing);
            expect(find.byIcon(Icons.menu), findsNothing);
            expect(find.byIcon(Icons.menu_rounded), findsNothing);

            for (final label in [
              'Dashboard',
              'Laporan',
              'Tindakan',
              'Report',
              'Master',
            ]) {
              expect(
                find.descendant(of: bottomNav, matching: find.text(label)),
                findsOneWidget,
              );
            }
            expect(tester.takeException(), isNull);
          },
        );
      },
    );
  }

  testWidgets('Tap tab Master di Android membuka bottom sheet Master Data', (
    tester,
  ) async {
    await initPrefs();
    await runWithPlatform(
      tester,
      platform: TargetPlatform.android,
      size: const Size(390, 844),
      body: () async {
        final bottomNav = find.byType(MobileBottomNavBar);
        await tester.tap(
          find.descendant(of: bottomNav, matching: find.text('Master')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Master Data'), findsOneWidget);
        expect(find.text('Master Unit'), findsOneWidget);
        expect(find.text('Master Karyawan'), findsOneWidget);
        expect(find.text('Master Kategori'), findsOneWidget);
        expect(find.text('Master Template Tindakan'), findsOneWidget);
        expect(find.text('Master Role'), findsOneWidget);

        await tester.tap(find.text('Master Unit'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(Get.currentRoute, Routes.MASTER_UNIT);
        expect(find.text('Konten Master Unit'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('Tap tab langsung di Android berpindah rute tanpa error', (
    tester,
  ) async {
    await initPrefs();
    await runWithPlatform(
      tester,
      platform: TargetPlatform.android,
      size: const Size(390, 844),
      body: () async {
        final bottomNav = find.byType(MobileBottomNavBar);
        await tester.tap(
          find.descendant(of: bottomNav, matching: find.text('Laporan')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(Get.currentRoute, Routes.LAPORAN);
        expect(find.text('Konten Laporan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('Tap avatar akun di AppBar Android membuka sheet profil & reset', (
    tester,
  ) async {
    await initPrefs();
    await runWithPlatform(
      tester,
      platform: TargetPlatform.android,
      size: const Size(390, 844),
      body: () async {
        await tester.tap(find.byTooltip('Menu akun'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Lihat Profil'), findsOneWidget);
        expect(find.text('Lupa / Reset Kata Sandi'), findsOneWidget);
        expect(find.text('Keluar Akun'), findsOneWidget);

        await tester.tap(find.text('Lihat Profil'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Profil pengguna'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('iOS menampilkan bottom nav bergaya Telegram tanpa error', (
    tester,
  ) async {
    await initPrefs();
    await runWithPlatform(
      tester,
      platform: TargetPlatform.iOS,
      size: const Size(390, 844),
      body: () async {
        expect(find.byType(MobileBottomNavBar), findsOneWidget);
        expect(find.byType(SidebarWidget), findsNothing);
        expect(find.byIcon(Icons.menu), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('Platform non-mobile desktop tetap memakai SidebarWidget', (
    tester,
  ) async {
    await initPrefs();
    await runWithPlatform(
      tester,
      platform: TargetPlatform.windows,
      size: const Size(1280, 800),
      body: () async {
        expect(find.byType(MobileBottomNavBar), findsNothing);
        expect(find.byType(SidebarWidget), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('Platform non-mobile layar sempit tetap memakai AppBar drawer', (
    tester,
  ) async {
    await initPrefs();
    await runWithPlatform(
      tester,
      platform: TargetPlatform.windows,
      size: const Size(390, 800),
      body: () async {
        expect(find.byType(MobileBottomNavBar), findsNothing);
        expect(find.byIcon(Icons.menu), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('Otorisasi role membatasi tab di Android sesuai izin role', (
    tester,
  ) async {
    await initPrefs(
      nik: 'NIK-002',
      nama: 'Siti Aminah',
      unit: 'UNIT-UMUM',
      roleId: 'ROLE-02',
    );
    setRolePermissions('ROLE-02', ['laporan.lihat']);

    await runWithPlatform(
      tester,
      platform: TargetPlatform.android,
      size: const Size(390, 844),
      body: () async {
        final bottomNav = find.byType(MobileBottomNavBar);
        expect(bottomNav, findsOneWidget);
        expect(
          find.descendant(of: bottomNav, matching: find.text('Dashboard')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Laporan')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Tindakan')),
          findsNothing,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Report')),
          findsNothing,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Master')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
