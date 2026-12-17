// [MODIFIKASI] Implementasi handler notifikasi sistem native Android & iOS (dan fallback desktop Windows)
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const MethodChannel _nativeNotifChannel = MethodChannel(
  'com.example.aplikasilaporan/native_notifications',
);

bool _nativePermissionGranted = false;
bool _handlerInitialized = false;
int _nextNotificationId = 1001;
void Function(String idLaporan)? _tapCallback;

bool get _isMobileNative =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

bool platformUsesNativeSystemSound() => _isMobileNative;

Future<void> initSystemNotificationHandler({
  required void Function(String idLaporan) onNotificationTap,
}) async {
  _tapCallback = onNotificationTap;
  if (!_isMobileNative) {
    _nativePermissionGranted = true;
    return;
  }

  if (!_handlerInitialized) {
    _handlerInitialized = true;
    _nativeNotifChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationTap') {
        final id = call.arguments?.toString().trim() ?? '';
        if (id.isNotEmpty) {
          _tapCallback?.call(id);
        }
      }
    });
  }

  try {
    await _nativeNotifChannel.invokeMethod('ensureChannel');
    final granted = await _nativeNotifChannel.invokeMethod<bool>(
      'isPermissionGranted',
    );
    _nativePermissionGranted = granted ?? false;

    final initialId = await _nativeNotifChannel.invokeMethod<String>(
      'getInitialNotificationTap',
    );
    if (initialId != null && initialId.trim().isNotEmpty) {
      _tapCallback?.call(initialId.trim());
    }
  } catch (e) {
    debugPrint('[NativeNotification] Info init channel: $e');
  }
}

void requestSystemNotificationPermission() {
  if (!_isMobileNative) return;
  requestSystemNotificationPermissionAsync();
}

Future<bool> requestSystemNotificationPermissionAsync() async {
  if (!_isMobileNative) return true;
  try {
    final granted = await _nativeNotifChannel.invokeMethod<bool>(
      'requestPermission',
    );
    _nativePermissionGranted = granted ?? false;
    return _nativePermissionGranted;
  } catch (e) {
    debugPrint('[NativeNotification] Gagal request permission: $e');
    return false;
  }
}

bool isSystemNotificationGranted() {
  if (!_isMobileNative) return true;
  return _nativePermissionGranted;
}

void showNativeSystemNotification({
  required String title,
  required String body,
  String? idLaporan,
  void Function()? onClick,
}) {
  if (!_isMobileNative) {
    debugPrint('[NativeNotification Desktop] $title: $body');
    return;
  }

  final notifId = _nextNotificationId++;
  if (_nextNotificationId > 999999) {
    _nextNotificationId = 1001;
  }

  _nativeNotifChannel.invokeMethod('showNotification', {
    'id': notifId,
    'title': title,
    'body': body,
    if (idLaporan != null && idLaporan.isNotEmpty) 'id_laporan': idLaporan,
  }).catchError((e) {
    debugPrint('[NativeNotification] Gagal menampilkan notifikasi sistem: $e');
  });
}

// [MODIFIKASI] Memutar nada/suara sistem notifikasi bawaan Android/iOS (atau fallback alert suara)
void playSystemNotificationSound() {
  if (_isMobileNative) {
    _nativeNotifChannel.invokeMethod('playNotificationSound').catchError((e) {
      debugPrint('[NativeNotification] Fallback alert sound: $e');
      SystemSound.play(SystemSoundType.alert);
    });
    return;
  }
  try {
    SystemSound.play(SystemSoundType.alert);
  } catch (e) {
    debugPrint('[NativeNotification] Gagal memutar suara notifikasi: $e');
  }
}
