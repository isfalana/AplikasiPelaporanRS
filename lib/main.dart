// lib/main.dart
import 'package:firebase_core/firebase_core.dart'; // Wajib diimpor
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/routes/app_pages.dart';
import 'firebase_options.dart'; // Buka komentar ini jika Anda sudah men-generate konfigurasi Firebase CLI
// [MODIFIKASI] Import NotificationService
import 'app/data/services/notification_service.dart';

// [MODIFIKASI] Handler top-level FCM untuk notifikasi saat aplikasi di background/terminated (Android & iOS)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('[FCM Background] Info init error: $e');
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
      title: 'Lapor Permata',
      debugShowCheckedModeBanner: false,
      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,
    );
  }
}
