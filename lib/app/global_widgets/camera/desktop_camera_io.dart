import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// [MODIFIKASI] Dialog kamera desktop native (Windows/macOS/Linux) tanpa package camera eksternal.
/// Membuka aplikasi kamera bawaan OS, memantau folder Camera Roll untuk foto baru secara real-time,
/// serta menyediakan opsi pemilihan file manual sebagai cadangan.
class DesktopCameraDialog extends StatefulWidget {
  const DesktopCameraDialog({super.key});

  @override
  State<DesktopCameraDialog> createState() => _DesktopCameraDialogState();
}

class _DesktopCameraDialogState extends State<DesktopCameraDialog> {
  static const _allowedExt = <String>{'.jpg', '.jpeg', '.png', '.webp'};

  final ImagePicker _picker = ImagePicker();
  Timer? _pollTimer;
  DateTime _sessionStartedAt = DateTime.now();
  DateTime? _latestCaptureTime;
  final Set<String> _baselineFiles = <String>{};

  bool _isLaunching = false;
  bool _isScanning = false;
  String? _statusMessage;
  String? _errorMessage;
  String? _capturedName;
  Uint8List? _capturedBytes;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  List<Directory> _candidateCameraDirs() {
    final home = Platform.environment['USERPROFILE'] ??
        Platform.environment['HOME'] ??
        '';
    if (home.isEmpty) return const [];

    final sep = Platform.pathSeparator;
    final rawPaths = <String>[
      '$home${sep}Pictures${sep}Camera Roll',
      '$home${sep}OneDrive${sep}Pictures${sep}Camera Roll',
      '$home${sep}Pictures${sep}Saved Pictures',
      '$home${sep}Pictures',
    ];
    return rawPaths
        .map((p) => Directory(p))
        .where((d) => d.existsSync())
        .toList();
  }

  void _captureBaseline(List<Directory> dirs) {
    _baselineFiles.clear();
    for (final dir in dirs) {
      try {
        for (final entity in dir.listSync(followLinks: false)) {
          if (entity is File && _isImageFile(entity.path)) {
            _baselineFiles.add(entity.path);
          }
        }
      } catch (_) {}
    }
  }

  bool _isImageFile(String path) {
    final lower = path.toLowerCase();
    for (final ext in _allowedExt) {
      if (lower.endsWith(ext)) return true;
    }
    return false;
  }

  Future<void> _initSession() async {
    _sessionStartedAt = DateTime.now().subtract(const Duration(seconds: 1));
    _captureBaseline(_candidateCameraDirs());
    await _launchOsCamera();
    _startPolling();
  }

  Future<void> _launchOsCamera() async {
    if (!mounted) return;
    setState(() {
      _isLaunching = true;
      _errorMessage = null;
      _statusMessage = 'Membuka aplikasi kamera perangkat...';
    });

    try {
      if (Platform.isWindows) {
        await Process.start(
          'cmd',
          const ['/c', 'start', '', 'microsoft.windows.camera:'],
          runInShell: false,
        );
        if (!mounted) return;
        setState(() {
          _isLaunching = false;
          _statusMessage =
              'Ambil foto di aplikasi Kamera Windows. Foto baru di Camera Roll akan muncul otomatis, atau gunakan "Pilih Manual".';
        });
      } else if (Platform.isMacOS) {
        await Process.start('open', const ['-a', 'Photo Booth']);
        if (!mounted) return;
        setState(() {
          _isLaunching = false;
          _statusMessage =
              'Ambil foto di Photo Booth lalu pilih foto tersebut melalui tombol "Pilih Manual".';
        });
      } else {
        if (!mounted) return;
        setState(() {
          _isLaunching = false;
          _statusMessage =
              'Silakan ambil foto dari aplikasi kamera perangkat, lalu pilih melalui tombol "Pilih Manual".';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLaunching = false;
        _errorMessage = 'Gagal membuka aplikasi kamera OS ($e).';
        _statusMessage =
            'Gunakan tombol "Pilih Manual" untuk memilih foto dari perangkat.';
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 900),
      (_) => _scanCameraRoll(),
    );
  }

  Future<void> _scanCameraRoll() async {
    if (_isScanning || !mounted) return;
    _isScanning = true;
    try {
      File? newestFile;
      DateTime? newestModified;

      for (final dir in _candidateCameraDirs()) {
        List<FileSystemEntity> entries;
        try {
          entries = dir.listSync(followLinks: false);
        } catch (_) {
          continue;
        }
        for (final entity in entries) {
          if (entity is! File || !_isImageFile(entity.path)) continue;
          try {
            final stat = await entity.stat();
            final isNew = !_baselineFiles.contains(entity.path) ||
                stat.modified.isAfter(_sessionStartedAt);
            if (!isNew || stat.size <= 0) continue;
            if (newestModified == null ||
                stat.modified.isAfter(newestModified)) {
              newestFile = entity;
              newestModified = stat.modified;
            }
          } catch (_) {}
        }
      }

      if (newestFile != null && newestModified != null) {
        final alreadyShown = _latestCaptureTime != null &&
            !newestModified.isAfter(_latestCaptureTime!);
        if (!alreadyShown) {
          final bytes = await newestFile.readAsBytes();
          if (bytes.isNotEmpty && mounted) {
            final fileName =
                newestFile.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
            setState(() {
              _capturedName = fileName;
              _capturedBytes = bytes;
              _latestCaptureTime = newestModified;
              _errorMessage = null;
              _statusMessage = 'Foto berhasil ditangkap: $fileName';
            });
          }
        }
      }
    } catch (_) {
      // Abaikan file yang sedang dikunci saat proses penyimpanan OS
    } finally {
      _isScanning = false;
    }
  }

  Future<void> _pickManual() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 78,
        maxWidth: 1280,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted || bytes.isEmpty) return;
      setState(() {
        _capturedName = picked.name;
        _capturedBytes = bytes;
        _latestCaptureTime = DateTime.now();
        _errorMessage = null;
        _statusMessage = 'Foto dipilih: ${picked.name}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memilih foto: $e';
      });
    }
  }

  void _confirmSelection() {
    if (_capturedBytes == null || _capturedName == null) return;
    Navigator.of(context).pop(<String, dynamic>{
      'name': _capturedName!,
      'bytes': _capturedBytes!,
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.photo_camera_outlined),
          SizedBox(width: 10),
          Text('Ambil Foto Kamera'),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 240,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: _capturedBytes != null
                  ? Image.memory(
                      _capturedBytes!,
                      fit: BoxFit.contain,
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isLaunching)
                              const CircularProgressIndicator()
                            else
                              Icon(
                                Icons.camera_alt_outlined,
                                size: 48,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            const SizedBox(height: 12),
                            Text(
                              _capturedBytes == null
                                  ? 'Menunggu hasil jepretan kamera...'
                                  : '',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            if (_statusMessage != null)
              Text(
                _statusMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _isLaunching ? null : _launchOsCamera,
                  icon: const Icon(Icons.videocam_outlined, size: 18),
                  label: const Text('Buka Kamera'),
                ),
                OutlinedButton.icon(
                  onPressed: _pickManual,
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                  label: const Text('Pilih Manual'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton.icon(
          onPressed: _capturedBytes == null ? null : _confirmSelection,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Gunakan Foto'),
        ),
      ],
    );
  }
}
