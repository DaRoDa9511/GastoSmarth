import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/currencies.dart';
import '../../../core/utils/formatters.dart';
import '../../categories/data/category.dart';
import '../../dashboard/application/insights.dart';
import '../data/expense.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Extracto de gastos: los gastos que el usuario tiene filtrados en pantalla
/// (mes, categoría y búsqueda), listos para exportar en PDF o CSV.
class Statement {
  Statement({
    required List<Expense> expenses,
    required this.categories,
    required this.month,
    required this.currency,
    this.categoryName,
    this.query,
    DateTime? generatedAt,
    S? strings,
  }) : expenses = [...expenses]..sort((a, b) => a.spentAt.compareTo(b.spentAt)),
       generatedAt = generatedAt ?? DateTime.now(),
       s = strings ?? S.current;

  /// Gastos en orden cronológico.
  final List<Expense> expenses;
  final Map<String, Category> categories;
  final DateTime month;
  final String currency;

  /// Filtros aplicados (null = sin filtro).
  final String? categoryName;
  final String? query;
  final DateTime generatedAt;

  /// Textos en el idioma de la app.
  final S s;

  double get total => Insights.total(expenses);

  String get period => Fmt.monthName(month);

  /// `gastosmart-extracto-2026-12`
  String get fileName =>
      'gastosmart-${s.statementFile}-${month.year}-${month.month.toString().padLeft(2, '0')}';

  String categoryOf(Expense e) =>
      categories[e.categoryId]?.label ?? s.noCategory;

  /// Filtros en una línea, p. ej. «Comida · "éxito"».
  String get filtersLabel {
    final parts = [
      ?categoryName,
      if (query?.trim().isNotEmpty ?? false) '"${query!.trim()}"',
    ];
    return parts.isEmpty ? s.allCategories : parts.join(' · ');
  }

  // ---------------------------------------------------------------- CSV

  /// CSV para Excel en español: separador `;`, coma decimal y BOM UTF-8
  /// para que las tildes se vean bien al abrirlo.
  Uint8List toCsv() {
    final rows = <List<String>>[
      [
        s.date,
        s.time,
        s.merchant,
        s.category,
        s.note,
        s.amount,
        s.currencyWord,
        s.origin,
      ],
      for (final e in expenses)
        [
          _isoDate(e.spentAt),
          Fmt.time(e.spentAt),
          e.merchant?.trim() ?? '',
          categoryOf(e),
          e.note?.trim() ?? '',
          csvAmount(e.amount),
          currency,
          e.isScanned ? s.scannedReceipt : s.manual,
        ],
    ];
    final text = rows.map((r) => r.map(_csvCell).join(';')).join('\r\n');
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('$text\r\n')]);
  }

  /// 12500 → `12500`, 12.5 → `12,50` (sin separador de miles).
  static String csvAmount(double v) => v == v.roundToDouble()
      ? v.round().toString()
      : v.toStringAsFixed(2).replaceAll('.', ',');

  static String _csvCell(String v) {
    // Evita que Excel interprete el texto como fórmula.
    var s = v;
    if (s.isNotEmpty && '=+-@'.contains(s[0]) && double.tryParse(s) == null) {
      s = "'$s";
    }
    if (s.contains(';') ||
        s.contains('"') ||
        s.contains('\n') ||
        s.contains('\r')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ---------------------------------------------------------------- PDF

  static const _ink = PdfColor.fromInt(0xFF1D1B18);
  static const _soft = PdfColor.fromInt(0xFF5E5A52);
  static const _line = PdfColor.fromInt(0xFFDDD4C4);
  static const _paper = PdfColor.fromInt(0xFFF5F0E6);
  static const _tomato = PdfColor.fromInt(0xFFE2512B);

  /// Las fuentes estándar del PDF solo traen caracteres latinos básicos:
  /// si el símbolo no cabe (₡, ₲), se usa el código ISO (`CRC 12.500`).
  static String pdfMoney(num v, String currency) {
    final text = Fmt.money(v, currency: currency);
    final symbol = Currencies.of(currency).symbol;
    return symbol.codeUnits.every((c) => c <= 0xFF)
        ? text
        : text.replaceFirst(symbol, currency);
  }

  Future<Uint8List> toPdf() async {
    final doc = pw.Document(
      title: 'GastoSmart · ${s.statementTitle} · $period',
      author: 'GastoSmart',
    );
    final mono = pw.Font.courier();
    final monoBold = pw.Font.courierBold();
    String money(num v) => pdfMoney(v, currency);

    final byCategory = Insights.byCategory(expenses, categories);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 36),
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 12),
                child: pw.Text(
                  'GastoSmart · ${s.statementTitle} · $period',
                  style: const pw.TextStyle(fontSize: 9, color: _soft),
                ),
              ),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              s.generatedAt(Fmt.date(generatedAt), Fmt.time(generatedAt)),
              style: const pw.TextStyle(fontSize: 8, color: _soft),
            ),
            pw.Text(
              s.pageOf(ctx.pageNumber, ctx.pagesCount),
              style: const pw.TextStyle(fontSize: 8, color: _soft),
            ),
          ],
        ),
        build: (ctx) => [
          // Encabezado
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'GASTOSMART',
                      style: pw.TextStyle(
                        font: monoBold,
                        fontSize: 10,
                        color: _tomato,
                        letterSpacing: 2,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      s.statementTitle,
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '$period · $filtersLabel',
                      style: const pw.TextStyle(fontSize: 11, color: _soft),
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    s.total,
                    style: const pw.TextStyle(fontSize: 8, color: _soft),
                  ),
                  pw.Text(
                    money(total),
                    style: pw.TextStyle(font: monoBold, fontSize: 18),
                  ),
                  pw.Text(
                    s.expenseCount(expenses.length),
                    style: const pw.TextStyle(fontSize: 9, color: _soft),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Divider(color: _ink, thickness: 1.2),
          pw.SizedBox(height: 10),

          // Resumen por categoría
          if (byCategory.length > 1) ...[
            pw.Text(
              s.byCategory,
              style: pw.TextStyle(
                fontSize: 8,
                color: _soft,
                letterSpacing: 1.5,
              ),
            ),
            pw.SizedBox(height: 6),
            for (final c in byCategory)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        c.category?.label ?? s.noCategory,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.SizedBox(
                      width: 50,
                      child: pw.Text(
                        '${(c.share * 100).toStringAsFixed(0)} %',
                        textAlign: pw.TextAlign.right,
                        style: const pw.TextStyle(fontSize: 10, color: _soft),
                      ),
                    ),
                    pw.SizedBox(
                      width: 110,
                      child: pw.Text(
                        money(c.total),
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(font: mono, fontSize: 10),
                      ),
                    ),
                  ],
                ),
              ),
            pw.SizedBox(height: 14),
          ],

          // Detalle
          if (expenses.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 24),
              child: pw.Text(
                s.noExpensesFilter,
                style: const pw.TextStyle(color: _soft),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: [s.date, s.merchantOrNote, s.category, s.amount],
              data: [
                for (final e in expenses)
                  [
                    '${Fmt.date(e.spentAt)}\n${Fmt.time(e.spentAt)}',
                    [
                      e.title,
                      if (e.merchant != null &&
                          (e.note?.trim().isNotEmpty ?? false))
                        e.note!.trim(),
                    ].join('\n'),
                    categoryOf(e),
                    money(e.amount),
                  ],
              ],
              border: null,
              headerStyle: pw.TextStyle(
                fontSize: 8,
                color: _soft,
                letterSpacing: 1,
              ),
              headerDecoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: _ink, width: 0.8),
                ),
              ),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 6,
              ),
              rowDecoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: _line, width: 0.5),
                ),
              ),
              oddRowDecoration: const pw.BoxDecoration(
                color: _paper,
                border: pw.Border(
                  bottom: pw.BorderSide(color: _line, width: 0.5),
                ),
              ),
              columnWidths: {
                0: const pw.FixedColumnWidth(78),
                1: const pw.FlexColumnWidth(),
                2: const pw.FixedColumnWidth(90),
                3: const pw.FixedColumnWidth(100),
              },
              cellAlignments: {3: pw.Alignment.centerRight},
              headerAlignments: {3: pw.Alignment.centerRight},
              cellFormat: null,
              cellDecoration: (index, data, row) => const pw.BoxDecoration(),
            ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Text(
                '${s.total}  ',
                style: const pw.TextStyle(fontSize: 9, color: _soft),
              ),
              pw.Text(
                money(total),
                style: pw.TextStyle(font: monoBold, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }
}
