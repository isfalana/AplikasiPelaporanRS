// lib/main.dart
import 'dart:ui' as ui;

import 'package:firebase_core/firebase_core.dart'; // Wajib diimpor
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'app/routes/app_pages.dart';
import 'firebase_options.dart'; // Buka komentar ini jika Anda sudah men-generate konfigurasi Firebase CLI
// [MODIFIKASI] Import NotificationService
import 'app/data/services/notification_service.dart';

const String _kNotifChannelId = 'lapor_permata_high_channel';
const String _kNotifChannelName = 'Notifikasi MyPermata Helpdesk';

final FlutterLocalNotificationsPlugin _backgroundLocalNotifications =
    FlutterLocalNotificationsPlugin();

bool _backgroundLocalNotificationsInitialized = false;

Future<void> _ensureBackgroundLocalNotifications() async {
  if (_backgroundLocalNotificationsInitialized) return;

  const androidSettings = AndroidInitializationSettings('@drawable/ic_stat_notification');
  const darwinSettings = DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
  );
  const initSettings = InitializationSettings(
    android: androidSettings,
    iOS: darwinSettings,
  );
  await _backgroundLocalNotifications.initialize(initSettings);

  const channel = AndroidNotificationChannel(
    _kNotifChannelId,
    _kNotifChannelName,
    description:
        'Pemberitahuan laporan baru, tindak lanjut, approval, dan pengingat tenggat penyelesaian',
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
    showBadge: true,
  );

  final androidPlugin = _backgroundLocalNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await androidPlugin?.createNotificationChannel(channel);

  _backgroundLocalNotificationsInitialized = true;
}

// [MODIFIKASI] Handler top-level FCM untuk notifikasi saat aplikasi di background/terminated (Android & iOS)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  ui.DartPluginRegistrant.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('[FCM Background] Info init error: $e');
  }

  // Tampilkan notifikasi sistem saat app di background/terminated.
  // Jika pesan FCM membawa payload "notification", Android biasanya sudah menampilkannya otomatis.
  // Untuk pesan data-only (yang umum pada backend ini), kita tampilkan manual agar tetap muncul.
  try {
    if (message.notification != null) return;

    final data = message.data;
    final title = (data['title'] ?? '').toString().trim();
    final body = (data['body'] ?? data['message'] ?? '').toString().trim();
    final hasPayload = data.isNotEmpty || title.isNotEmpty || body.isNotEmpty;
    if (!hasPayload) return;

    await _ensureBackgroundLocalNotifications();

    final idLaporan = (data['id_laporan'] ?? '').toString().trim();
    final notifId =
        (message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch) &
            0x7fffffff;

    const androidDetails = AndroidNotificationDetails(
      _kNotifChannelId,
      _kNotifChannelName,
      channelDescription:
          'Pemberitahuan laporan baru, tindak lanjut, approval, dan pengingat tenggat penyelesaian',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_stat_notification',
      color: Color(0xFF8C3DD8),
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.message,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    final resolvedTitle = title.isEmpty ? 'MyPermata Helpdesk' : title;
    final resolvedBody = body.isEmpty
        ? 'Ada pembaruan laporan. Buka aplikasi untuk melihat detail.'
        : body;

    await _backgroundLocalNotifications.show(
      notifId,
      resolvedTitle,
      resolvedBody,
      details,
      payload: idLaporan.isEmpty ? null : idLaporan,
    );
  } catch (e) {
    debugPrint('[FCM Background] Gagal menampilkan notifikasi: $e');
  }
}

void main() async {
  // Wajib ditambahkan agar binding Flutter siap sebelum Firebase dipanggil
  WidgetsFlutterBinding.ensureInitialized();

  // [MODIFIKASI] Inisialisasi SharedPreferences permanen di awal aplikasi agar AuthMiddleware dapat berjalan sinkron
  final prefs = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(prefs, permanent: true);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
    }
  } catch (e) {
    debugPrint('Firebase belum terkonfigurasi sepenuhnya: $e');
  }

  // [MODIFIKASI] Inisialisasi NotificationService global (Web, Desktop, Mobile)
  Get.put(NotificationService(), permanent: true);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'MyPermata Helpdesk',
      debugShowCheckedModeBanner: false,
      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,
    );
  }
}
