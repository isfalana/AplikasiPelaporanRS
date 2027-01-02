import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../modules/laporan/controllers/laporan_controller.dart';
import '../../routes/app_pages.dart';
import 'api_services.dart';
import 'notification_platform_helper.dart';

// [MODIFIKASI] Service terpusat untuk notifikasi lintas platform (Web, Desktop, Mobile)
// Mengelola in-app notifications, status badge, FCM push tokens, polling real-time cepat (5s), 
// dan pop-up latar belakang (Web Background Native Notification)
class NotificationService extends GetxService with WidgetsBindingObserver {
  static NotificationService get to => Get.find<NotificationService>();

  final notifications = <Map<String, dynamic>>[].obs;
  final unreadCount = 0.obs;
  final isLoading = false.obs;
  // [MODIFIKASI] State toggle notifikasi perangkat latar belakang
  final isDeviceNotificationEnabled = false.obs;

  Timer? _pollingTimer;
  int _lastKnownUnreadCount = 0;
  bool _fcmListenersAttached = false;
  bool _initialMessageChecked = false;
  bool _isFetchingNotifications = false;
  bool _isInitialFetch = true;
  String _activeSessionNik = '';
  String? _cachedFcmToken;
  String _lastRegisteredToken = '';
  String _lastRegisteredNik = '';
  final Set<String> _alertedNotificationIds = <String>{};
  String _lastAlertSignature = '';
  DateTime _lastAlertAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _isMobileNative =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void onInit() {
    super.onInit();
    // [MODIFIKASI] Pantau lifecycle aplikasi agar polling & sinkronisasi FCM pulih saat app kembali aktif
    WidgetsBinding.instance.addObserver(this);
    init();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _ensurePollingActive();
      fetchNotifications(silent: true);
      syncFcmToken();
    }
  }

  /// [MODIFIKASI] Reset state sesi notifikasi saat pengguna logout tanpa mengubah preferensi perangkat
  void resetSession({required bool keepDeviceNotificationEnabled}) {
    _activeSessionNik = '';
    _isInitialFetch = true;
    _lastKnownUnreadCount = 0;
    _alertedNotificationIds.clear();
    _lastAlertSignature = '';
    _lastRegisteredNik = '';
    notifications.clear();
    unreadCount.value = 0;
    isDeviceNotificationEnabled.value = keepDeviceNotificationEnabled;
  }

  void _ensurePollingActive() {
    if (_pollingTimer == null || !_pollingTimer!.isActive) {
      _startPolling();
    }
  }

  /// Inisialisasi service: setup polling, ambil notifikasi awal, lalu setup FCM tanpa bentrok izin
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final currentNik = prefs.getString('id_nik')?.trim() ?? '';
    if (currentNik != _activeSessionNik) {
      _activeSessionNik = currentNik;
      _isInitialFetch = true;
      _lastKnownUnreadCount = 0;
      _alertedNotificationIds.clear();
      _lastAlertSignature = '';
      _lastRegisteredNik = '';
      _lastRegisteredToken = '';
    }

    // [MODIFIKASI] Inisialisasi notification channel native & handler klik notifikasi sistem
    await NotificationPlatformHelper.initialize(
      onNotificationTap: (idLaporan) => openLaporanDetail(idLaporan),
    );

    // Muat preferensi status notifikasi perangkat (default aktif di Android/iOS)
    final savedEnabled = prefs.getBool('device_notification_enabled');
    if (savedEnabled != null) {
      isDeviceNotificationEnabled.value = savedEnabled;
    } else if (_isMobileNative) {
      isDeviceNotificationEnabled.value = true;
      await prefs.setBool('device_notification_enabled', true);
    } else {
      isDeviceNotificationEnabled.value =
          NotificationPlatformHelper.isPermissionGranted();
    }

    // [MODIFIKASI] Pastikan polling 5 detik aktif terlebih dahulu sebelum menunggu setup FCM/permission
    _ensurePollingActive();

    // Muat notifikasi awal
    await fetchNotifications(silent: true);

    // Setup Firebase Cloud Messaging (listener dipasang dulu, izin tunggal per platform)
    await _setupFcm();

    // [MODIFIKASI] Pastikan token FCM selalu tersinkronisasi setelah user login
    await syncFcmToken();
  }

  /// [MODIFIKASI] Mengaktifkan atau menonaktifkan notifikasi perangkat latar belakang
  Future<void> toggleDeviceNotification(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    isDeviceNotificationEnabled.value = enabled;
    await prefs.setBool('device_notification_enabled', enabled);

    if (enabled) {
      bool sysGranted = false;
      try {
        sysGranted = await NotificationPlatformHelper.requestPermissionAsync();
      } catch (e) {
        debugPrint('[NotificationService] Request permission error: $e');
      }

      await syncFcmToken();

      // Putar audio eksplisit hanya bila tidak memakai notifikasi sistem bersuara native
      if (!sysGranted || !NotificationPlatformHelper.usesNativeSystemSound) {
        NotificationPlatformHelper.playNotificationSound();
      }

      // Pop-up notifikasi foreground dalam aplikasi konfirmasi aktif
      _showInAppToast(
        title: 'Notifikasi Perangkat Aktif',
        body: 'Pemberitahuan laporan dan tindak lanjut aktif di perangkat ini.',
      );

      // Pop-up sistem background jika didukung oleh peramban / OS
      if (sysGranted) {
        NotificationPlatformHelper.showBackgroundNotification(
          title: 'Notifikasi Perangkat Aktif',
          body: 'Notifikasi laporan dan tindak lanjut akan muncul di perangkat ini.',
        );
      }
    } else {
      _showInAppToast(
        title: 'Notifikasi Dinonaktifkan',
        body: 'Pemberitahuan perangkat telah dimatikan.',
      );
    }
  }

  /// Meminta izin notifikasi sistem / browser
  void requestPermission() {
    NotificationPlatformHelper.requestPermission();
  }

  /// Menunggu APNs token tersedia di iOS agar `getToken()` tidak gagal dengan `apns-token-not-set`
  Future<String?> _waitForApnsTokenOnIos(FirebaseMessaging messaging) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
    for (var attempt = 0; attempt < 6; attempt++) {
      try {
        final apnsToken = await messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) {
          return apnsToken;
        }
      } catch (e) {
        debugPrint('[NotificationService] Info APNs token: $e');
        return null;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return null;
  }

  /// Setup Firebase Cloud Messaging (hanya di Web dan Mobile)
  Future<void> _setupFcm() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      debugPrint('[NotificationService] Desktop Windows menggunakan In-App Polling notifications');
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;

      // [MODIFIKASI] Pasang listener FCM lebih dulu agar pesan foreground/tap tidak hilang saat request permission
      if (!_fcmListenersAttached) {
        _fcmListenersAttached = true;

        messaging.onTokenRefresh.listen((newToken) {
          _cachedFcmToken = newToken;
          _lastRegisteredToken = '';
          syncFcmToken();
        });

        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          debugPrint('[NotificationService] Pesan foreground diterima: ${message.notification?.title ?? message.data['title']}');
          _handleForegroundMessage(message);
        });

        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          debugPrint('[NotificationService] Notifikasi diklik di background: ${message.data}');
          final idLaporan = message.data['id_laporan']?.toString();
          final type = message.data['type']?.toString();
          if (idLaporan != null && idLaporan.isNotEmpty) {
            openLaporanDetail(idLaporan, type: type);
          }
        });
      }

      try {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      } catch (e) {
        debugPrint('[NotificationService] Info foreground presentation options: $e');
      }

      // [MODIFIKASI] Gunakan satu jalur permintaan izin per platform agar tidak bentrok di Android 13+/HyperOS
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        try {
          final granted = await NotificationPlatformHelper.requestPermissionAsync()
              .timeout(
            const Duration(seconds: 8),
            onTimeout: () => NotificationPlatformHelper.isPermissionGranted(),
          );
          debugPrint('[NotificationService] Status izin notifikasi Android: $granted');
        } catch (permErr) {
          debugPrint('[NotificationService] Info izin Android: $permErr');
        }
      } else {
        try {
          final settings = await messaging
              .requestPermission(
                alert: true,
                badge: true,
                sound: true,
                provisional: false,
              )
              .timeout(const Duration(seconds: 8));
          debugPrint('[NotificationService] Status izin FCM: ${settings.authorizationStatus}');
          if (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.iOS &&
              (settings.authorizationStatus == AuthorizationStatus.authorized ||
                  settings.authorizationStatus ==
                      AuthorizationStatus.provisional)) {
            await NotificationPlatformHelper.requestPermissionAsync().timeout(
              const Duration(seconds: 5),
              onTimeout: () => true,
            );
          }
        } catch (permErr) {
          debugPrint('[NotificationService] Info izin FCM: $permErr');
        }
      }

      // Ambil FCM Token
      try {
        await _waitForApnsTokenOnIos(messaging);
        final token = await messaging.getToken().timeout(
          const Duration(seconds: 10),
          onTimeout: () => null,
        );
        if (token != null && token.isNotEmpty) {
          _cachedFcmToken = token;
          debugPrint('[NotificationService] FCM Token diperoleh');
          await syncFcmToken();
        }
      } catch (tokenErr) {
        debugPrint('[NotificationService] Info FCM token: $tokenErr');
      }

      // Tangani pembukaan aplikasi dari notifikasi saat kondisi terminated (sekali saja)
      if (!_initialMessageChecked) {
        _initialMessageChecked = true;
        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          final idLaporan = initialMessage.data['id_laporan']?.toString();
          final type = initialMessage.data['type']?.toString();
          if (idLaporan != null && idLaporan.isNotEmpty) {
            openLaporanDetail(idLaporan, type: type);
          }
        }
      }
    } catch (e) {
      debugPrint('[NotificationService] Info inisialisasi FCM: $e');
    }
  }

  /// [MODIFIKASI] Sinkronkan token FCM aktif dengan akun yang sedang login ke backend
  Future<void> syncFcmToken() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final jwt = prefs.getString('jwt_token');
      if (jwt == null || jwt.isEmpty) return;
      final currentNik = prefs.getString('id_nik')?.trim() ?? '';

      var token = _cachedFcmToken;
      if (token == null || token.isEmpty) {
        await _waitForApnsTokenOnIos(FirebaseMessaging.instance);
        token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) {
          _cachedFcmToken = token;
        }
      }
      if (token == null || token.isEmpty) return;
      if (token == _lastRegisteredToken && currentNik == _lastRegisteredNik) {
        return;
      }
      await registerFcmToken(token);
    } catch (e) {
      debugPrint('[NotificationService] Info sinkronisasi FCM Token: $e');
    }
  }

  /// Registrasi FCM Token ke backend API
  Future<void> registerFcmToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jwt = prefs.getString('jwt_token');
      if (jwt == null || jwt.isEmpty) return;
      final currentNik = prefs.getString('id_nik')?.trim() ?? '';

      final dio = await ApiService.getClient();
      String platformName = 'web';
      if (!kIsWeb) {
        if (defaultTargetPlatform == TargetPlatform.android) {
          platformName = 'android';
        } else if (defaultTargetPlatform == TargetPlatform.iOS) {
          platformName = 'ios';
        } else if (defaultTargetPlatform == TargetPlatform.windows) {
          platformName = 'windows';
        }
      }

      await dio.put('/auth/fcm-token', data: {
        'fcm_token': token,
        'platform': platformName,
        'device_id': 'app_$platformName',
      });
      _lastRegisteredToken = token;
      _lastRegisteredNik = currentNik;
      debugPrint('[NotificationService] FCM Token berhasil didaftarkan');
    } catch (e) {
      debugPrint('[NotificationService] Info mendaftarkan FCM Token: $e');
    }
  }

  /// Menjalankan interval polling berkala setiap 5 detik untuk sinkronisasi notifikasi real-time
  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      fetchNotifications(silent: true);
    });
  }

  bool _isDuplicateAlert(String? idNotification, String title, String body) {
    if (idNotification != null &&
        idNotification.isNotEmpty &&
        _alertedNotificationIds.contains(idNotification)) {
      return true;
    }
    final signature = '$title|$body';
    if (signature == _lastAlertSignature &&
        DateTime.now().difference(_lastAlertAt) < const Duration(seconds: 12)) {
      if (idNotification != null && idNotification.isNotEmpty) {
        _alertedNotificationIds.add(idNotification);
      }
      return true;
    }
    return false;
  }

  void _recordAlert(String? idNotification, String title, String body) {
    if (idNotification != null && idNotification.isNotEmpty) {
      _alertedNotificationIds.add(idNotification);
      if (_alertedNotificationIds.length > 200) {
        _alertedNotificationIds.remove(_alertedNotificationIds.first);
      }
    }
    _lastAlertSignature = '$title|$body';
    _lastAlertAt = DateTime.now();
  }

  /// [MODIFIKASI] Terpusat menampilkan notifikasi in-app, notifikasi sistem bergaya WhatsApp, dan suara tanpa duplikasi
  void _dispatchNotificationAlert({
    String? idNotification,
    required String title,
    required String body,
    String? idLaporan,
    String? type,
    bool skipNativeSystemBanner = false,
  }) {
    if (_isDuplicateAlert(idNotification, title, body)) return;
    _recordAlert(idNotification, title, body);

    final sysEnabled = isDeviceNotificationEnabled.value;
    final usesNativeSound =
        sysEnabled && NotificationPlatformHelper.usesNativeSystemSound;

    if (!usesNativeSound) {
      NotificationPlatformHelper.playNotificationSound();
    }

    _showInAppToast(
      title: title,
      body: body,
      idLaporan: idLaporan,
    );

    if (sysEnabled && !skipNativeSystemBanner) {
      NotificationPlatformHelper.showBackgroundNotification(
        title: title,
        body: body,
        idLaporan: idLaporan,
        onClick: () {
          if (idLaporan != null && idLaporan.isNotEmpty) {
            openLaporanDetail(idLaporan, type: type);
          }
        },
      );
    }
  }

  /// Menangani pesan yang masuk saat aplikasi aktif di foreground
  void _handleForegroundMessage(RemoteMessage message) {
    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'Notifikasi Baru';
    final body = message.notification?.body ??
        message.data['body']?.toString() ??
        '';
    final idLaporan = message.data['id_laporan']?.toString();
    final type = message.data['type']?.toString();
    final idNotification = message.data['id_notification']?.toString();

    _dispatchNotificationAlert(
      idNotification: idNotification,
      title: title,
      body: body,
      idLaporan: idLaporan,
      type: type,
      skipNativeSystemBanner: !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.iOS &&
          message.notification != null,
    );

    // Refresh daftar notifikasi dari backend
    fetchNotifications(silent: true);
  }

  /// Menampilkan banner/toast mengambang di aplikasi
  void _showInAppToast({
    required String title,
    required String body,
    String? idLaporan,
  }) {
    Get.snackbar(
      title,
      body,
      snackPosition: SnackPosition.TOP,
      backgroundColor: const Color(0xFF1E293B),
      colorText: Colors.white,
      icon: const Icon(Icons.notifications_active_rounded, color: Color(0xFF6366F1), size: 28),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: 12,
      duration: const Duration(seconds: 5),
      boxShadows: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 10,
          offset: const Offset(0, 4),
        )
      ],
      mainButton: (idLaporan != null && idLaporan.isNotEmpty)
          ? TextButton(
              onPressed: () {
                if (Get.isSnackbarOpen) {
                  Get.closeCurrentSnackbar();
                }
                openLaporanDetail(idLaporan);
              },
              child: const Text(
                'Lihat',
                style: TextStyle(
                  color: Color(0xFF818CF8),
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  /// Mengambil daftar notifikasi dari server
  Future<void> fetchNotifications({bool silent = false}) async {
    if (_isFetchingNotifications && silent) return;

    final prefs = await SharedPreferences.getInstance();
    final jwt = prefs.getString('jwt_token');
    if (jwt == null || jwt.isEmpty) return;

    _isFetchingNotifications = true;
    if (!silent) isLoading.value = true;
    try {
      final dio = await ApiService.getClient();
      final response = await dio.get('/notifications', queryParameters: {
        'limit': 30,
      });

      if (response.statusCode == 200 && response.data?['data'] != null) {
        final data = response.data['data'];
        final list = (data['notifications'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final count = (data['unread_count'] as num? ?? 0).toInt();

        // Jika polling mendeteksi notifikasi baru yang masuk setelah inisialisasi
        if (_isInitialFetch) {
          for (final item in list) {
            final itemId = item['id_notification']?.toString();
            if (itemId != null && itemId.isNotEmpty) {
              _alertedNotificationIds.add(itemId);
            }
          }
        } else {
          // [MODIFIKASI] Deteksi semua notifikasi unread yang belum pernah diberi alert (tidak hanya saat count naik)
          final unseenUnread = list.where((item) {
            if (item['is_read'] == true) return false;
            final itemId = item['id_notification']?.toString() ?? '';
            return itemId.isNotEmpty && !_alertedNotificationIds.contains(itemId);
          }).toList();

          if (unseenUnread.isNotEmpty) {
            final newest = unseenUnread.first;
            _dispatchNotificationAlert(
              idNotification: newest['id_notification']?.toString(),
              title: newest['title']?.toString() ?? 'Notifikasi Baru',
              body: newest['body']?.toString() ?? '',
              idLaporan: newest['id_laporan']?.toString(),
              type: newest['type']?.toString(),
            );
            for (final extra in unseenUnread.skip(1)) {
              final extraId = extra['id_notification']?.toString();
              if (extraId != null && extraId.isNotEmpty) {
                _alertedNotificationIds.add(extraId);
              }
            }
          } else if (count > _lastKnownUnreadCount && list.isNotEmpty) {
            final newest = list.first;
            final newestId = newest['id_notification']?.toString() ?? '';
            if (newest['is_read'] != true && newestId.isEmpty) {
              _dispatchNotificationAlert(
                idNotification: null,
                title: newest['title']?.toString() ?? 'Notifikasi Baru',
                body: newest['body']?.toString() ?? '',
                idLaporan: newest['id_laporan']?.toString(),
                type: newest['type']?.toString(),
              );
            }
          }
        }

        _isInitialFetch = false;
        _lastKnownUnreadCount = count;
        notifications.value = list;
        unreadCount.value = count;
      }
    } catch (e) {
      debugPrint('[NotificationService] Gagal fetch notifications: $e');
    } finally {
      _isFetchingNotifications = false;
      if (!silent) isLoading.value = false;
    }
  }

  /// Menandai satu notifikasi sebagai telah dibaca
  Future<void> markAsRead(String idNotification) async {
    try {
      final dio = await ApiService.getClient();
      await dio.put('/notifications/$idNotification/read');

      // Update status lokal
      final index = notifications.indexWhere(
        (n) => n['id_notification']?.toString() == idNotification,
      );
      if (index != -1) {
        final updated = Map<String, dynamic>.from(notifications[index]);
        if (updated['is_read'] != true) {
          updated['is_read'] = true;
          notifications[index] = updated;
          if (unreadCount.value > 0) unreadCount.value--;
          _lastKnownUnreadCount = unreadCount.value;
        }
      }
    } catch (e) {
      debugPrint('[NotificationService] Gagal markAsRead: $e');
    }
  }

  /// Menandai semua notifikasi sebagai telah dibaca
  Future<void> markAllAsRead() async {
    try {
      final dio = await ApiService.getClient();
      await dio.put('/notifications/read-all');

      final updatedList = notifications.map((n) {
        final m = Map<String, dynamic>.from(n);
        m['is_read'] = true;
        return m;
      }).toList();

      notifications.value = updatedList;
      unreadCount.value = 0;
      _lastKnownUnreadCount = 0;
    } catch (e) {
      debugPrint('[NotificationService] Gagal markAllAsRead: $e');
    }
  }

  /// Membuka detail laporan terkait ketika notifikasi diklik
  Future<void> openLaporanDetail(String idLaporan, {String? type}) async {
    if (idLaporan.isEmpty) return;

    // Jika laporan berjenis penghapusan, jangan arahkan ke halaman detail karena sudah tidak ada di backend
    if (type == 'REPORT_DELETED' || type == 'DELETE_REPORT') {
      Get.snackbar(
        'Laporan Telah Dihapus',
        'Laporan ini telah dihapus dari sistem sehingga detail laporan tidak lagi tersedia.',
        backgroundColor: const Color(0xFFEF4444),
        colorText: Colors.white,
        icon: const Icon(Icons.delete_forever_rounded, color: Colors.white),
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    try {
      // Pastikan LaporanController aktif
      LaporanController laporanCtrl;
      if (Get.isRegistered<LaporanController>()) {
        laporanCtrl = Get.find<LaporanController>();
      } else {
        laporanCtrl = Get.put(LaporanController());
      }

      await laporanCtrl.fetchLaporanData();
      final exists = laporanCtrl.listLaporan.any(
        (r) => r['id_laporan']?.toString() == idLaporan,
      );

      if (!exists) {
        Get.snackbar(
          'Laporan Tidak Tersedia',
          'Laporan ini telah dihapus atau Anda tidak memiliki akses ke laporan tersebut.',
          backgroundColor: const Color(0xFFEF4444),
          colorText: Colors.white,
          icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
          snackPosition: SnackPosition.TOP,
        );
        return;
      }

      laporanCtrl.viewingReportId.value = idLaporan;

      if (Get.currentRoute != Routes.LAPORAN) {
        Get.toNamed(Routes.LAPORAN);
      }
    } catch (e) {
      debugPrint('[NotificationService] Gagal membuka detail laporan: $e');
    }
  }
}
