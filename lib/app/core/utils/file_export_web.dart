// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

// [MODIFIKASI] Implementasi download file Web menggunakan Blob dan AnchorElement DOM
Future<String> saveAndSharePlatformFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
  bool shareOnMobile = true,
}) async {
  final blob = html.Blob(<dynamic>[bytes], mimeType);
  final objectUrl = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: objectUrl)
    ..download = fileName
    ..style.display = 'none';

  final body = html.document.body;
  if (body != null) {
    body.append(anchor);
  } else {
    html.document.documentElement?.append(anchor);
  }

  try {
    anchor.click();
  } finally {
    anchor.remove();
    unawaited(
      Future<void>.delayed(
        const Duration(seconds: 2),
        () => html.Url.revokeObjectUrl(objectUrl),
      ),
    );
  }

  return 'Unduhan Browser ($fileName)';
}
