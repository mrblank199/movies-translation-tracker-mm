import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'export_file.dart';

Future<String> exportTranslationTablePng({
  required String title,
  required String dateRange,
  required String rate,
  required List<List<String>> rows,
  required String total,
}) async {
  const double width = 1440;
  const double left = 44;
  const double tableWidth = 1352;
  const List<double> columnWidths = [170, 470, 150, 220, 342];
  const List<String> headers = ['နေ့ရက်', 'ဇာတ်ကားအမည်', 'Lines', 'ကျသင့်ငွေ', 'Trans Name'];
  const double padX = 14;
  const double padY = 13;

  TextPainter painter(String text, double size, ui.Color color, {bool bold = false, double maxWidth = 300}) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
  }

  final preparedRows = <List<TextPainter>>[];
  final rowHeights = <double>[];
  for (final row in rows) {
    final cells = <TextPainter>[];
    double maxHeight = 0;
    for (var i = 0; i < headers.length; i++) {
      final value = i < row.length ? row[i] : '';
      final p = painter(value, 25, const ui.Color(0xFF202B3C), maxWidth: columnWidths[i] - padX * 2);
      cells.add(p);
      if (p.height > maxHeight) maxHeight = p.height;
    }
    preparedRows.add(cells);
    rowHeights.add(maxHeight + padY * 2);
  }

  const double headerHeight = 68;
  const double titleHeight = 150;
  final double tableHeight = headerHeight + rowHeights.fold<double>(0, (a, b) => a + b);
  final double height = titleHeight + tableHeight + 140;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(ui.Rect.fromLTWH(0, 0, width, height), ui.Paint()..color = const ui.Color(0xFFF4F7FC));

  painter(title, 42, const ui.Color(0xFF1E3A63), bold: true, maxWidth: tableWidth)
      .paint(canvas, const ui.Offset(left, 30));
  painter('ရက်စွဲ - $dateRange', 24, const ui.Color(0xFF52627A), maxWidth: tableWidth)
      .paint(canvas, const ui.Offset(left, 88));
  painter('တစ်ကြောင်းနှုန်း - $rate Ks', 22, const ui.Color(0xFF52627A), maxWidth: tableWidth)
      .paint(canvas, const ui.Offset(left, 119));

  double y = titleHeight;
  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(left, y, tableWidth, headerHeight), const ui.Radius.circular(12)),
    ui.Paint()..color = const ui.Color(0xFF345D9D),
  );
  double x = left;
  for (var i = 0; i < headers.length; i++) {
    painter(headers[i], 23, const ui.Color(0xFFFFFFFF), bold: true, maxWidth: columnWidths[i] - padX * 2)
        .paint(canvas, ui.Offset(x + padX, y + 21));
    x += columnWidths[i];
  }
  y += headerHeight;

  for (var r = 0; r < preparedRows.length; r++) {
    final h = rowHeights[r];
    canvas.drawRect(
      ui.Rect.fromLTWH(left, y, tableWidth, h),
      ui.Paint()..color = r.isEven ? const ui.Color(0xFFFFFFFF) : const ui.Color(0xFFEAF1FC),
    );
    x = left;
    for (var c = 0; c < headers.length; c++) {
      preparedRows[r][c].paint(canvas, ui.Offset(x + padX, y + padY));
      x += columnWidths[c];
    }
    canvas.drawLine(
      ui.Offset(left, y + h),
      ui.Offset(left + tableWidth, y + h),
      ui.Paint()..color = const ui.Color(0xFFD8E1EF)..strokeWidth = 1,
    );
    y += h;
  }

  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(left, y + 18, tableWidth, 66), const ui.Radius.circular(12)),
    ui.Paint()..color = const ui.Color(0xFFDCE8F8),
  );
  painter('ရွေးချယ်ထားသောကာလ စုစုပေါင်း ကျသင့်ငွေ: $total', 27, const ui.Color(0xFF1E3A63), bold: true, maxWidth: tableWidth - 36)
      .paint(canvas, ui.Offset(left + 18, y + 37));

  final picture = recorder.endRecording();
  final image = await picture.toImage(width.toInt(), height.ceil());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (data == null) throw StateError('PNG image encoding failed');
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final safeRange = dateRange.replaceAll(RegExp(r'[^0-9A-Za-z_-]+'), '_');
  return saveAndSharePngFile('translation_table_$safeRange.png', Uint8List.fromList(bytes));
}
