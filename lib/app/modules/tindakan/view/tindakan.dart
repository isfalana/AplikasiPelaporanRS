import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/tindakan_controller.dart';
import '../../../core/theme/app_buttons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../global_widgets/bukti_preview.dart';
import '../../../global_widgets/filter_menu_button.dart';
import '../../../global_widgets/image_upload_field.dart';
import '../../../global_widgets/main_layout_widget.dart';
import '../../../global_widgets/report_style_card.dart';

class TindakanView extends GetView<TindakanController> {
  const TindakanView({super.key});

  @override
  Widget build(BuildContext context) {
    return MainLayoutWidget(title: 'Tindakan', child: const _TindakanContent());
  }
}

class _TindakanContent extends GetView<TindakanController> {
  const _TindakanContent();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final contentWidth = constraints.maxWidth - 40;
        final formWidth = isWide ? (contentWidth - 20) * 0.6 : contentWidth;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tindakan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textStrong,
                ),
              ),
              const Text(
                'Pesan tindakan dan tindak lanjut laporan.',
                style: TextStyle(fontSize: 13, color: AppColors.textWeak),
              ),
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: formWidth, child: _buildActionForm()),
                    const SizedBox(width: 20),
                    const Expanded(child: _ReportList()),
                  ],
                )
              else ...[
                _buildActionForm(),
                const SizedBox(height: 24),
                const _ReportList(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionForm() {
    return Obx(() {
      final report = controller.selectedReport.value;
      if (report == null) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: _decoration(),
          child: const Text(
            'Pilih laporan pada daftar untuk mengisi tindak lanjut.',
            style: TextStyle(color: AppColors.textWeak),
          ),
        );
      }

      final details = <(String, String)>[
        // [MODIFIKASI] Tampilkan nomor_laporan ringkas (lap01-tanggalbuat), fallback ke id_laporan
        ('ID laporan', _reportValue(report, ['nomor_laporan', 'id_laporan'])),
        (
          'Tanggal laporan',
          _displayDate(
            _reportValue(report, [
              'tgl_laporan',
              'tanggal_laporan',
              'created_at',
            ]),
          ),
        ),
        (
          'Tanggal kejadian',
          _displayDate(
            _reportValue(report, ['tgl_kejadian', 'tanggal_kejadian']),
          ),
        ),
        (
          'Tenggat Penyelesaian',
          _displayDate(
            _reportValue(report, [
              'deadline',
              'tgl_deadline',
              'tanggal_deadline',
            ]),
          ),
        ),
        ('ID tindak lanjut', _value(report, 'id_tindak_lanjut')),
        ('Perihal', _value(report, 'perihal')),
        ('Pelapor', controller.reporterLabel(report)),
        ('Kategori', controller.kategoriLabel(report)),
        // [MODIFIKASI] Tampilkan nama karyawan PIC berdasarkan NIK, bukan hanya kode NIK
        ('PIC', controller.picLabel(report)),
        ('Prioritas', _value(report, 'prioritas')),
        // [MODIFIKASI] Tampilkan ketepatan waktu tindak lanjut awal
        ('Ketepatan waktu', _lateStatusLabel(report)),
      ];

      // Satu-satunya bukti pada form ini adalah bukti dari pelapor.
      final buktiName =
          (report['bukti'] ?? report['file_lampiran'])?.toString().trim() ?? '';
      final buktiBytes = report['bukti_bytes'] is Uint8List
          ? report['bukti_bytes'] as Uint8List
          : null;
      // [MODIFIKASI] Ambil bukti_url dari report untuk pratinjau gambar bukti storage backend
      final buktiUrl = report['bukti_url']?.toString().trim();
      final hasBukti = (buktiName.isNotEmpty && buktiName != '-') ||
          buktiBytes != null ||
          (buktiUrl != null && buktiUrl.isNotEmpty);
      // Laporan Done bersifat final: seluruh kontrol tindak lanjut dikunci.
      final isLocked = controller.isReportDone(report);

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: _decoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Laporan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textStrong,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final spacing = constraints.maxWidth < 360 ? 10.0 : 16.0;
                final itemWidth = (constraints.maxWidth - spacing) / 2;
                return Wrap(
                  spacing: spacing,
                  runSpacing: 12,
                  children: details
                      .map(
                        (detail) => SizedBox(
                          width: itemWidth,
                          child: _ReadOnlyInfo(
                            label: detail.$1,
                            value: detail.$2,
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            if (hasBukti) ...[
              const SizedBox(height: 12),
              const Text(
                'Bukti laporan pelapor',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textWeak,
                ),
              ),
              const SizedBox(height: 6),
              // [MODIFIKASI] Kirimkan imageUrl, idEvidence, dan idLaporan agar berkas bukti pelapor dari backend dapat ditampilkan & diunduh
              BuktiPreviewTile(
                fileName: buktiName,
                bytes: buktiBytes,
                imageUrl: buktiUrl,
                idEvidence: report['id_evidence']?.toString(),
                idLaporan: report['id_laporan']?.toString(),
              ),
            ],
            if (isLocked) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: AppColors.success,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Laporan ini sudah Done / disetujui oleh Pelapor. Data tindak lanjut tidak dapat diubah lagi.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textStrong,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (report['status']?.toString().toUpperCase() == 'PENDING_APPROVAL') ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.purple.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.rate_review_outlined,
                      size: 18,
                      color: Colors.purple,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Seluruh checklist tindakan telah diselesaikan. Laporan sedang menunggu review dan persetujuan (approval) dari Pelapor.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textStrong,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (report['status']?.toString().toUpperCase() == 'RETURNED' ||
                (report['approval_note'] != null &&
                    report['approval_note'].toString().trim().isNotEmpty &&
                    !isLocked)) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.assignment_return_outlined,
                      size: 18,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Catatan Pelapor (Laporan Dikembalikan untuk Perbaikan):',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report['approval_note']?.toString() ??
                                'Silakan periksa dan perbaiki tindakan.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textStrong,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 28),
            // [MODIFIKASI] Header Tindak Lanjut dilengkapi tombol segarkan agar data kolaborasi antar PIC selalu sinkron
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tindak Lanjut',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textStrong,
                    ),
                  ),
                ),
                Obx(
                  () => TextButton.icon(
                    onPressed: controller.isSyncing.value
                        ? null
                        : () => controller.refreshCurrentReport(),
                    icon: controller.isSyncing.value
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded, size: 16),
                    label: Text(
                      controller.isSyncing.value ? 'Menyegarkan...' : 'Segarkan',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih template untuk mengisi daftar tindak lanjut secara '
              'otomatis, atau tulis langkah sendiri pada kolom di bawah.',
              style: TextStyle(fontSize: 12, color: AppColors.textWeak),
            ),
            const SizedBox(height: 8),
            Obx(() {
              final templates = controller.actionTemplates;
              if (controller.isLoadingTemplates.value && templates.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'Memuat template tindakan...',
                    style: TextStyle(fontSize: 12, color: AppColors.textWeak),
                  ),
                );
              }
              if (templates.isEmpty) return const SizedBox.shrink();

              final selectedId = controller.selectedTemplateId.value;
              Map<String, dynamic>? selected;
              for (final template in templates) {
                if (template['id_template']?.toString() == selectedId) {
                  selected = template;
                  break;
                }
              }
              final stepCount = selected == null
                  ? 0
                  : (selected['list_tindakan'] is List
                        ? (selected['list_tindakan'] as List).length
                        : 0);

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.design_services_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Template Tindakan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textStrong,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Opsional',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('template-$selectedId'),
                            initialValue: selectedId,
                            isExpanded: true,
                            decoration: _inputDecoration(
                              hint: 'Pilih template tindak lanjut',
                            ),
                            items: templates
                                .map(
                                  (template) => DropdownMenuItem<String>(
                                    value: template['id_template']?.toString(),
                                    child: Text(
                                      _templateLabel(template),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .where((item) => item.value != null)
                                .toList(),
                            onChanged: isLocked
                                ? null
                                : (value) {
                                    controller.selectedTemplateId.value = value;
                                  },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isLocked || selectedId == null
                              ? null
                              : _applyTemplate,
                          style: AppButtons.primary,
                          child: const Text('Terapkan'),
                        ),
                      ],
                    ),
                    if (selected != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '$stepCount langkah pada template ini akan ditambahkan '
                        'ke daftar. Anda tetap bisa menambah, mengubah, atau '
                        'menghapusnya.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textWeak,
                        ),
                      ),
                    ],
                    if (controller.usingDemoTemplates.value) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Server belum terhubung, template contoh ditampilkan.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
            const SizedBox(height: 10),
            const Text(
              'Tulis sendiri',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textStrong,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.actionInputController,
                    enabled: !isLocked,
                    onSubmitted: (_) => _addActionItem(),
                    decoration: _inputDecoration(
                      hint: 'Tuliskan langkah tindak lanjut...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Obx(
                  () => OutlinedButton.icon(
                    onPressed: isLocked || controller.isAddingAction.value
                        ? null
                        : _addActionItem,
                    icon: controller.isAddingAction.value
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add, size: 18),
                    label: const Text('Tambah'),
                    style: AppButtons.outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Obx(() {
              if (controller.actionItems.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Belum ada tindak lanjut.',
                    style: TextStyle(color: AppColors.textWeak, fontSize: 12),
                  ),
                );
              }
              return Column(
                children: controller.actionItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final isDone = item['selesai'] == true;
                  final creatorNik =
                      item['created_by']?.toString().trim() ?? '';
                  var creatorName =
                      item['created_by_name']?.toString().trim() ?? '';
                  if (creatorName.isEmpty && creatorNik.isNotEmpty) {
                    creatorName =
                        controller.laporanController.userName(creatorNik);
                  }
                  final isTemplate =
                      item['sumber']?.toString().toUpperCase() == 'TEMPLATE';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Checkbox(
                          value: isDone,
                          activeColor: AppColors.primary,
                          onChanged: isLocked
                              ? null
                              : (value) => controller.toggleActionItem(
                                  index,
                                  value,
                                ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['deskripsi_tindakan']?.toString() ?? '-',
                                style: TextStyle(
                                  fontSize: 13,
                                  decoration: isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: isDone
                                      ? AppColors.textWeak
                                      : AppColors.textStrong,
                                ),
                              ),
                              // [MODIFIKASI] Tampilkan nama penginput dan sumber template pada setiap item tindakan
                              if (creatorName.isNotEmpty || isTemplate) ...[
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (creatorName.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.08),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.person_outline_rounded,
                                              size: 11,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              creatorName,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (isTemplate)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEDE9FE),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          'Template',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF6D28D9),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus tindak lanjut',
                          onPressed: isLocked
                              ? null
                              : () => controller.removeActionItem(index),
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: AppColors.textWeak,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            }),
            const SizedBox(height: 12),
            // [MODIFIKASI] Bagian Keterangan dipisah per user agar kolaborasi antar PIC tidak saling menimpa
            const Text(
              'Keterangan',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textStrong,
              ),
            ),
            const SizedBox(height: 2),
            // const Text(
            //   'Setiap PIC memiliki catatan keterangan masing-masing sehingga tidak saling menimpa.',
            //   style: TextStyle(fontSize: 11, color: AppColors.textWeak),
            // ),
            const SizedBox(height: 8),
            Obx(() {
              final myNik = controller.activeNik.value.trim().toLowerCase();
              final otherNotes = controller.keteranganList
                  .where(
                    (n) =>
                        (n['id_nik']?.toString().trim().toLowerCase() ?? '') !=
                            myNik &&
                        (n['keterangan']?.toString().trim().isNotEmpty ??
                            false),
                  )
                  .toList();
              final myName = controller.activeName.value.trim().isNotEmpty
                  ? controller.activeName.value.trim()
                  : 'Anda';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (otherNotes.isNotEmpty) ...[
                    ...otherNotes.map((noteItem) {
                      final author =
                          noteItem['nama_user']?.toString().trim() ?? '-';
                      final unit =
                          noteItem['nama_unit']?.toString().trim() ?? '';
                      final headerLabel =
                          unit.isNotEmpty ? '$author · $unit' : author;
                      final timeText = _formatTimestamp(
                        noteItem['updated_at'] ?? noteItem['created_at'],
                      );
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_pin_outlined,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    headerLabel,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textStrong,
                                    ),
                                  ),
                                ),
                                if (timeText.isNotEmpty)
                                  Text(
                                    timeText,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.textWeak,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              noteItem['keterangan']?.toString() ?? '-',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textStrong,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    'Keterangan Anda ($myName)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textStrong,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: controller.noteController,
                    enabled: !isLocked,
                    maxLines: 3,
                    onChanged: (_) => controller.markNoteDirty(),
                    decoration: _inputDecoration(
                      hint: 'Tuliskan keterangan tindak lanjut Anda...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: isLocked ||
                              !controller.canUpdate ||
                              controller.isSavingNote.value
                          ? null
                          : _saveUserNote,
                      icon: controller.isSavingNote.value
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined, size: 16),
                      label: Text(
                        controller.isSavingNote.value
                            ? 'Menyimpan...'
                            : 'Simpan Keterangan',
                      ),
                      style: AppButtons.outlined,
                    ),
                  ),
                ],
              );
            }),
            const SizedBox(height: 14),
            // [MODIFIKASI] Tampilkan daftar bukti tindak lanjut tersimpan di atas uploader (terbaru paling atas)
            Obx(() {
              final allFiles = controller.buktiTindakanList;
              if (allFiles.isEmpty) {
                return const SizedBox.shrink();
              }

              final retCount = controller.returnCount.value;
              final previousFiles =
                  allFiles.where((f) => f['is_previous'] == true).toList();
              final currentFiles =
                  allFiles.where((f) => f['is_previous'] != true).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (retCount > 0 && currentFiles.isNotEmpty) ...[
                    const Text(
                      'Bukti Tindak Lanjut Revisi Tersimpan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textStrong,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...currentFiles.map(
                      (f) => _buildSavedEvidenceCard(
                        f,
                        badgeLabel: _revisionBadgeText(
                          f['revision_round'],
                          isPrev: false,
                        ),
                        badgeColor: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (retCount > 0 && previousFiles.isNotEmpty) ...[
                    const Text(
                      'Bukti Tindak Lanjut Sebelumnya (Dipertahankan)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textStrong,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...previousFiles.map(
                      (f) => _buildSavedEvidenceCard(
                        f,
                        badgeLabel: _revisionBadgeText(
                          f['revision_round'],
                          isPrev: true,
                        ),
                        badgeColor: AppColors.textWeak,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (retCount == 0) ...[
                    const Text(
                      'Daftar Bukti Tindak Lanjut Tersimpan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textStrong,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...allFiles.map(
                      (f) => _buildSavedEvidenceCard(
                        f,
                        badgeLabel: 'Tersimpan',
                        badgeColor: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            }),
            IgnorePointer(
              ignoring: isLocked,
              child: Opacity(
                opacity: isLocked ? 0.6 : 1,
                // [MODIFIKASI] Field upload default kosong; hanya tampilkan pratinjau jika ada file baru yang belum tersimpan
                child: Obx(() {
                  final hasLocalDraft =
                      controller.buktiTindakanBytes.value != null;
                  return ImageUploadField(
                    label: controller.returnCount.value > 0
                        ? 'Upload bukti tindak lanjut revisi (Wajib)'
                        : 'Upload bukti tindak lanjut (Wajib)',
                    fileName: hasLocalDraft
                        ? controller.buktiTindakanName.value
                        : '',
                    bytes: controller.buktiTindakanBytes.value,
                    imageUrl: null,
                    onChanged: (name, bytes) {
                      controller.buktiTindakanName.value =
                          bytes != null ? name : '';
                      controller.buktiTindakanBytes.value = bytes;
                      controller.buktiTindakanUrl.value = '';
                    },
                  );
                }),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Status Laporan:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(report['status']?.toString())
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _statusLabel(report['status']?.toString()),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _statusColor(report['status']?.toString()),
                            ),
                          ),
                        ),
                        // [MODIFIKASI] Tampilkan badge Terlambat bila submit awal melebihi deadline
                        if (_isLateReport(report))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Terlambat',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Status otomatis menjadi "Menunggu Approval" saat seluruh checklist selesai. Approval dilakukan oleh Pelapor.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textWeak,
                        ),
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: controller.canUpdate && !isLocked
                      ? _saveAction
                      : null,
                  style: AppButtons.primary,
                  child: const Text('Simpan & Sinkron'),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  void _addActionItem() async {
    final text = controller.actionInputController.text.trim();
    if (text.isEmpty) {
      Get.snackbar(
        'Perhatian',
        'Isi tindak lanjut terlebih dahulu.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.warning,
        colorText: AppColors.white,
        margin: const EdgeInsets.all(16),
      );
      return;
    }
    final added = await controller.addActionItem(text);
    if (!added) {
      Get.snackbar(
        'Perhatian',
        'Gagal menambah tindak lanjut.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.warning,
        colorText: AppColors.white,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  /// Terapkan template terpilih ke daftar tindak lanjut.
  void _applyTemplate() async {
    final error = await controller.applyTemplateById(
      controller.selectedTemplateId.value,
    );
    if (error == null) {
      controller.selectedTemplateId.value = null;
      Get.snackbar(
        'Berhasil',
        'Langkah dari template ditambahkan ke daftar tindak lanjut.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.success,
        colorText: AppColors.white,
        margin: const EdgeInsets.all(16),
      );
      return;
    }
    Get.snackbar(
      'Perhatian',
      error,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.warning,
      colorText: AppColors.white,
      margin: const EdgeInsets.all(16),
    );
  }

  String _templateLabel(Map<String, dynamic> template) {
    final name = template['nama_template']?.toString().trim() ?? '';
    if (name.isNotEmpty) return name;
    return template['id_template']?.toString() ?? '-';
  }

  void _saveAction() async {
    final error = await controller.saveAction();
    Get.snackbar(
      error == null ? 'Berhasil' : 'Perhatian',
      error ?? 'Tindak lanjut berhasil disimpan.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: error == null ? AppColors.success : AppColors.warning,
      colorText: AppColors.white,
      margin: const EdgeInsets.all(16),
    );
  }

  void _saveUserNote() async {
    final error = await controller.saveUserNote();
    Get.snackbar(
      error == null ? 'Berhasil' : 'Perhatian',
      error ?? 'Keterangan Anda berhasil disimpan.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: error == null ? AppColors.success : AppColors.warning,
      colorText: AppColors.white,
      margin: const EdgeInsets.all(16),
    );
  }

  String _revisionBadgeText(dynamic roundVal, {required bool isPrev}) {
    final round = int.tryParse((roundVal ?? 0).toString()) ?? 0;
    if (round <= 0) return 'Pengajuan Awal';
    return isPrev ? 'Revisi #$round' : 'Revisi #$round (Baru)';
  }

  String _formatTimestamp(dynamic raw) {
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return '';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd-$mm-${dt.year} $hh:$min';
  }

  Widget _buildSavedEvidenceCard(
    Map<String, dynamic> fileData, {
    required String badgeLabel,
    required Color badgeColor,
  }) {
    final fileName = fileData['original_name']?.toString() ?? 'bukti_tindakan';
    final uploader = fileData['uploaded_by_name']?.toString().trim() ?? '';
    final dateText = _formatTimestamp(fileData['created_at']);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
              if (uploader.isNotEmpty)
                Text(
                  'Oleh $uploader',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textWeak,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              if (dateText.isNotEmpty)
                Text(
                  dateText,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textWeak,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          BuktiPreviewTile(
            fileName: fileName,
            imageUrl: fileData['url']?.toString(),
            idEvidence: fileData['id_evidence']?.toString(),
            idLaporan: controller.selectedReport.value?['id_laporan']?.toString(),
            thumbnailSize: 64,
          ),
        ],
      ),
    );
  }

  String _value(Map<String, dynamic> report, String key, [String? fallback]) {
    final value = report[key] ?? (fallback == null ? null : report[fallback]);
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }
}

class _ReportList extends GetView<TindakanController> {
  const _ReportList();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Daftar Tindakan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textStrong,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Obx(
              () => MultiFilterMenuButton(
                selectedValues: controller.listFilters.toSet(),
                entries: reportFilterEntries(),
                onSelected: (values) {
                  controller.listFilters
                    ..clear()
                    ..addAll(values);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Obx(() {
          final reports = controller.reportsForCurrentUser
              .where(
                (report) => matchesReportFilters(
                  report,
                  controller.listFilters.toSet(),
                ),
              )
              .toList();
          if (reports.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: _decoration(),
              child: const Center(
                child: Text(
                  'Belum ada pesan tindakan untuk akun ini.',
                  style: TextStyle(color: AppColors.textWeak),
                ),
              ),
            );
          }

          return Column(
            children: reports
                .map(
                  (report) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ReportCard(
                      report: report,
                      reporter: controller.reporterLabel(report),
                      pic: controller.picLabel(report),
                      lastUpdatedBy: controller.lastUpdateByDisplay(report),
                      kategori: controller.kategoriLabel(report),
                      onTap: () => controller.selectReport(report),
                    ),
                  ),
                )
                .toList(),
          );
        }),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.reporter,
    required this.pic,
    required this.lastUpdatedBy,
    required this.kategori,
    required this.onTap,
  });

  final Map<String, dynamic> report;
  final String reporter;
  final String pic;
  final String lastUpdatedBy;
  final String kategori;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = _statusLabel(report['status']?.toString());
    final priority = report['prioritas']?.toString().trim();
    final priorityColor = switch (priority) {
      'Tinggi' => AppColors.error,
      'Sedang' => AppColors.warning,
      'Rendah' => AppColors.success,
      _ => AppColors.textWeak,
    };
    final reportDate = _displayDate(
      _reportValue(report, ['tgl_laporan', 'tanggal_laporan', 'created_at']),
    );
    final deadline = _displayDate(
      _reportValue(report, ['deadline', 'tgl_deadline', 'tanggal_deadline']),
    );

    return ReportStyleCard(
      // [MODIFIKASI] Tampilkan nomor_laporan ringkas (lap01-tanggalbuat), fallback ke id_laporan
      reportId: (report['nomor_laporan'] ?? report['id_laporan'])?.toString() ?? '-',
      title: report['perihal']?.toString() ?? '-',
      status: status,
      onTap: onTap,
      metaChips: [
        if (kategori.isNotEmpty && kategori != '-')
          ReportMetaChip(icon: Icons.folder_outlined, label: kategori),
        if (priority != null && priority.isNotEmpty && priority != '-')
          ReportMetaChip(
            icon: Icons.flag_outlined,
            label: priority,
            color: priorityColor,
          ),
        if (status == 'Done')
          const ReportMetaChip(
            icon: Icons.verified_outlined,
            label: 'Laporan Selesai & Disetujui',
            color: AppColors.success,
          ),
        if (status == 'Menunggu Approval')
          const ReportMetaChip(
            icon: Icons.rate_review_outlined,
            label: 'Menunggu Approval Pelapor',
            color: Colors.purple,
          ),
        if (status == 'Dikembalikan')
          ReportMetaChip(
            icon: Icons.assignment_return_outlined,
            label: report['approval_note'] != null &&
                    report['approval_note'].toString().trim().isNotEmpty
                ? 'Dikembalikan: ${report['approval_note']}'
                : 'Dikembalikan untuk Perbaikan',
            color: Colors.redAccent,
          ),
        // [MODIFIKASI] Tampilkan penanda terlambat pada card daftar tindakan
        if (_isLateReport(report))
          const ReportMetaChip(
            icon: Icons.schedule_rounded,
            label: 'Terlambat',
            color: AppColors.error,
          ),
      ],
      infoItems: [
        ReportInfoItem(
          icon: Icons.calendar_today_outlined,
          label: 'Tanggal laporan',
          value: reportDate,
        ),
        ReportInfoItem(
          icon: Icons.event_outlined,
          // [MODIFIKASI] Ubah label UI Deadline menjadi Tenggat Penyelesaian
          label: 'Tenggat Penyelesaian',
          value: deadline.isEmpty ? '-' : deadline,
        ),
        // [MODIFIKASI] Tampilkan Last update by pada info card (sama persis dengan daftar laporan)
        ReportInfoItem(
          icon: Icons.history_outlined,
          label: 'Last update by',
          value: lastUpdatedBy,
        ),
        if (status == 'Done' || status == 'Menunggu Approval' || status == 'Dikembalikan')
          ReportInfoItem(
            icon: Icons.how_to_reg_outlined,
            label: 'Status Approval',
            value: status,
          ),
      ],
      people: [
        ReportPersonRow(
          icon: Icons.account_circle_outlined,
          label: 'Pelapor',
          value: reporter,
        ),
        ReportPersonRow(
          icon: Icons.assignment_ind_outlined,
          label: 'PIC',
          value: pic,
        ),
      ],
    );
  }
}

class _ReadOnlyInfo extends StatelessWidget {
  const _ReadOnlyInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textWeak,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: AppColors.divider),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(color: AppColors.textStrong, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

/// Ambil nilai pertama yang tidak kosong dari [keys] pada [report].
String _reportValue(Map<String, dynamic> report, List<String> keys) {
  for (final key in keys) {
    final text = report[key]?.toString().trim() ?? '';
    if (text.isNotEmpty) return text;
  }
  return '-';
}

/// [MODIFIKASI] Tampilkan tanggal sebagai `DD-MM-YYYY` bila bisa diparse.
String _displayDate(String value) {
  final text = value.trim();
  if (text.isEmpty || text == '-') return '-';

  final iso = DateTime.tryParse(text);
  if (iso != null) {
    return '${iso.day.toString().padLeft(2, '0')}-'
        '${iso.month.toString().padLeft(2, '0')}-${iso.year}';
  }

  final clean = text.replaceAll('/', '-');
  final parts = clean.split('-');
  if (parts.length != 3) return text;
  if (parts[0].length == 4) {
    return '${parts[2].padLeft(2, '0')}-${parts[1].padLeft(2, '0')}-${parts[0]}';
  }
  if (parts[2].length == 4) {
    return '${parts[0].padLeft(2, '0')}-${parts[1].padLeft(2, '0')}-${parts[2]}';
  }
  return text;
}

InputDecoration _inputDecoration({required String hint}) {
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppColors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.divider),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.divider),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
  );
}

BoxDecoration _decoration() {
  return BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: AppColors.divider),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

String _statusLabel(String? status) {
  return switch (status?.trim().toUpperCase()) {
    'COMPLETED' || 'DONE' || 'SELESAI' => 'Done',
    'PENDING_APPROVAL' || 'PENDING APPROVAL' => 'Menunggu Approval',
    'RETURNED' || 'DIKEMBALIKAN' => 'Dikembalikan',
    'IN_PROGRESS' || 'ON PROGRESS' || 'PROSES' => 'On Progress',
    _ => 'Open',
  };
}

Color _statusColor(String? status) {
  return switch (_statusLabel(status)) {
    'Done' => AppColors.success,
    'Menunggu Approval' => Colors.purple,
    'Dikembalikan' => Colors.redAccent,
    'On Progress' => AppColors.info,
    _ => AppColors.warning,
  };
}

// [MODIFIKASI] Helper status keterlambatan submit tindakan awal
bool _isLateReport(Map<String, dynamic> report) {
  final raw = report['is_terlambat'];
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  if (raw is String) {
    final normalized = raw.trim().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }
  return false;
}

String _lateStatusLabel(Map<String, dynamic> report) {
  if (_isLateReport(report)) return 'Terlambat';
  final firstSubmit = report['first_submitted_at']?.toString().trim();
  if (firstSubmit != null && firstSubmit.isNotEmpty) {
    return 'Tepat Waktu';
  }
  return '-';
}
