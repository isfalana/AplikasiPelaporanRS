import 'dart:typed_data';

import 'file_export_stub.dart'
    if (dart.library.html) 'file_export_web.dart' as platform;

// [MODIFIKASI] Helper lintas platform untuk menyimpan dan membagikan file export (Excel/PDF/dll)
class FileExportHelper {
  FileExportHelper._();

  static Future<String> saveAndShareFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    bool shareOnMobile = true,
  }) {
    return platform.saveAndSharePlatformFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
      shareOnMobile: shareOnMobile,
    );
  }
}
