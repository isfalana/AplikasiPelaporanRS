import 'package:aplikasilaporan/app/modules/report/controllers/report_controller.dart';
import 'package:aplikasilaporan/app/modules/report/views/report_view.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

String _cellText(Sheet sheet, int column, int row) {
  final value = sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row))
      .value;
  if (value is TextCellValue) {
    return value.value.text ?? value.value.toString();
  }
  return value?.toString() ?? '';
}

void main() {
  group('buildReportExcelBytes', () {
    test('menghasilkan bytes XLSX valid dengan sheet Report dan data sesuai', () {
      const rows = <List<String>>[
        <String>[
          '15-12-2026',
          '15-12-2026',
          'Perbaikan',
          'AC Ruang Poli Mati',
          'Dede - Umum',
          'Lana - IT-Dev',
          'Pengecekan unit AC',
          'Done',
          '15-12-2026 09:00',
          '15-12-2026 11:30',
          'Tepat Waktu',
        ],
        <String>[
          '16-12-2026',
          '16-12-2026',
          'Informasi',
          'Kabel LAN Terputus',
          'Muhammad - IT-Dev',
          'Lana - IT-Dev',
          'Penggantian konektor RJ45',
          'In Progress',
          '16-12-2026 08:15',
          '-',
          'Terlambat',
        ],
      ];

      final bytes = buildReportExcelBytes(
        headers: ReportController.exportHeaders,
        rows: rows,
        periodLabel: 'Desember 2026',
        type: 'Semua',
        status: 'Semua',
        timeliness: 'Semua',
        unit: 'Semua',
        printedAt: DateTime(2026, 12, 16, 15, 30),
      );

      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(100));
      // File XLSX adalah arsip ZIP yang diawali signature 'PK'.
      expect(bytes.sublist(0, 2), equals(<int>[0x50, 0x4B]));

      final decoded = Excel.decodeBytes(bytes);
      expect(decoded.sheets.keys.toList(), equals(<String>['Report']));

      final sheet = decoded.sheets['Report'];
      expect(sheet, isNotNull);
      expect(_cellText(sheet!, 0, 0), equals('MYPERMATA HELPDESK'));
      expect(_cellText(sheet, 0, 2), contains('Periode: Desember 2026'));

      for (var col = 0; col < ReportController.exportHeaders.length; col++) {
        expect(
          _cellText(sheet, col, 4),
          equals(ReportController.exportHeaders[col]),
        );
      }

      expect(_cellText(sheet, 2, 5), equals('Perbaikan'));
      expect(_cellText(sheet, 3, 5), equals('AC Ruang Poli Mati'));
      expect(_cellText(sheet, 10, 5), equals('Tepat Waktu'));
      expect(_cellText(sheet, 3, 6), equals('Kabel LAN Terputus'));
      expect(_cellText(sheet, 10, 6), equals('Terlambat'));

      expect(_cellText(sheet, 0, 8), equals('Jumlah data: 2'));
      expect(_cellText(sheet, 0, 9), equals('Dicetak: 16/12/2026 15:30'));
    });

    test('tetap menghasilkan XLSX valid saat data laporan kosong', () {
      final bytes = buildReportExcelBytes(
        headers: ReportController.exportHeaders,
        rows: const <List<String>>[],
        periodLabel: 'Semua Periode',
        type: 'Semua',
        status: 'Semua',
        timeliness: 'Semua',
        unit: 'Semua',
        printedAt: DateTime(2026, 12, 16, 8, 5),
      );

      expect(bytes.sublist(0, 2), equals(<int>[0x50, 0x4B]));
      final decoded = Excel.decodeBytes(bytes);
      final sheet = decoded.sheets['Report']!;
      expect(_cellText(sheet, 0, 6), equals('Jumlah data: 0'));
      expect(_cellText(sheet, 0, 7), equals('Dicetak: 16/12/2026 08:05'));
    });
  });
}
