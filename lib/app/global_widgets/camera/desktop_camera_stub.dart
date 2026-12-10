import 'package:flutter/material.dart';

/// [MODIFIKASI] Stub dialog kamera desktop untuk platform non-IO (Web)
class DesktopCameraDialog extends StatelessWidget {
  const DesktopCameraDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kamera Desktop'),
      content: const Text(
        'Dialog kamera desktop hanya tersedia pada aplikasi desktop native.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}
