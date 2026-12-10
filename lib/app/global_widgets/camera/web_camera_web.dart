// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
// [MODIFIKASI] Pembuka kamera perangkat interaktif langsung di Flutter Web via WebRTC
import 'dart:async';
import 'dart:js' as js;
import 'package:flutter/foundation.dart';

Future<Map<String, dynamic>?> openDeviceCameraWeb() async {
  try {
    if (!js.context.hasProperty('openWebCameraCapture')) {
      return null;
    }

    final completer = Completer<Map<String, dynamic>?>();
    final promise = js.context.callMethod('openWebCameraCapture', []);
    if (promise == null) return null;

    // [MODIFIKASI] Callback Promise langsung (dart:js membungkus closure secara otomatis) dengan guard isCompleted
    promise.callMethod('then', [
      (dynamic result) {
        if (completer.isCompleted) return;
        if (result == null) {
          completer.complete(null);
          return;
        }
        try {
          final jsObj = js.JsObject.fromBrowserObject(result);
          final errorCode = jsObj['error']?.toString();
          if (errorCode != null && errorCode.isNotEmpty) {
            completer.complete({
              'error': errorCode,
              'message': jsObj['message']?.toString() ?? '',
            });
            return;
          }
          final name = jsObj['name']?.toString() ?? 'foto_kamera.jpg';
          final dataUrl = jsObj['dataUrl']?.toString() ?? '';
          completer.complete({
            'name': name,
            'dataUrl': dataUrl,
          });
        } catch (e) {
          debugPrint('[WebCamera] Gagal memparsing hasil kamera: $e');
          if (!completer.isCompleted) completer.complete(null);
        }
      }
    ]);

    promise.callMethod('catch', [
      (dynamic err) {
        debugPrint('[WebCamera] Error tangkapan kamera: $err');
        if (!completer.isCompleted) completer.complete(null);
      }
    ]);

    return await completer.future;
  } catch (e) {
    debugPrint('[WebCamera] Exception: $e');
    return null;
  }
}
