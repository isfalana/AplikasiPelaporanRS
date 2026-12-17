import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const MethodChannel _fileExportChannel = MethodChannel(
  'com.example.aplikasilaporan/file_export',
);

// [MODIFIKASI] Implementasi simpan & bagikan file export untuk Android, iOS, dan Desktop
Future<String> saveAndSharePlatformFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
  bool shareOnMobile = true,
}) async {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    final savedPath = await _fileExportChannel.invokeMethod<String>(
      'saveAndShareFile',
      <String, dynamic>{
        'file_name': fileName,
        'bytes': bytes,
        'mime_type': mimeType,
        'share': shareOnMobile,
      },
    );
    if (savedPath != null && savedPath.trim().isNotEmpty) {
      return savedPath.trim();
    }
    return defaultTargetPlatform == TargetPlatform.android
        ? 'Folder Download ($fileName)'
        : 'Dokumen ($fileName)';
  }

  final dotIndex = fileName.lastIndexOf('.');
  final baseName = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
  final ext = dotIndex > 0 && dotIndex < fileName.length - 1
      ? fileName.substring(dotIndex + 1)
      : '';

  final resolvedMimeType = ext.toLowerCase() == 'xlsx'
      ? MimeType.microsoftExcel
      : MimeType.other;

  final path = await FileSaver.instance.saveFile(
    name: baseName,
    bytes: bytes,
    ext: ext,
    mimeType: resolvedMimeType,
  );
  return path.trim().isNotEmpty ? path.trim() : fileName;
}
