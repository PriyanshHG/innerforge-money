import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models.dart';
import '../state.dart';
import '../utils/format.dart';

/// Builds a printable monthly statement. Also used by the screen preview.
class Reports {
  static Future<pw.Document> monthStatement({
    required AppState app,
    required DateTime month,
    required ({double income, double expense}) totals,
    required List<Txn> txns,
  }) async {
    final doc = pw.Document();
    final grouped = <DateTime, List<Txn>>{};
    for (final t in txns) {
      grouped.putIfAbsent(startOfDay(t.date), () => []).add(t);
    }
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final moneyFormat = NumberFormat.currency(
      symbol: app.settings.currencySymbol,
      decimalDigits: app.settings.decimals,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'InnerForge Money',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Statement · ${DateFormat('MMMM yyyy').format(month)}',
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
                  ),
                ],
              ),
              pw.Text(
                DateFormat('d MMM yyyy').format(DateTime.now()),
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _summary('Income', moneyFormat.format(totals.income)),
                _summary('Expense', moneyFormat.format(totals.expense)),
                _summary(
                  'Net',
                  moneyFormat.format(totals.income - totals.expense),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          if (txns.isEmpty)
            pw.Text('No records for this month.')
          else
            for (final day in days) ...[
              pw.SizedBox(height: 10),
              pw.Text(
                DateFormat('EEE, d MMM yyyy').format(day),
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey800,
                ),
              ),
              pw.Divider(thickness: 0.5, color: PdfColors.grey400),
              for (final t in grouped[day]!)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 4,
                        child: pw.Text(
                          app.categoryById(t.categoryId)?.name ?? 'Record',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ),
                      pw.Expanded(
                        flex: 5,
                        child: pw.Text(
                          [
                            t.note,
                            app.accountById(t.accountId)?.name ?? '',
                          ].where((s) => s.isNotEmpty).join(' · '),
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ),
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                          '${t.type == TxnType.income ? '+' : t.type == TxnType.expense ? '-' : ''}'
                          '${moneyFormat.format(t.amount)}',
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: t.type == TxnType.income
                                ? PdfColors.green700
                                : PdfColors.grey900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          pw.SizedBox(height: 24),
          pw.Text(
            'Generated offline by InnerForge Money',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
          ),
        ],
      ),
    );
    return doc;
  }

  static pw.Widget _summary(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 3),
        pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  static Future<void> shareMonthStatement({
    required AppState app,
    required DateTime month,
    required ({double income, double expense}) totals,
    required List<Txn> txns,
  }) async {
    final doc = await monthStatement(
      app: app,
      month: month,
      totals: totals,
      txns: txns,
    );
    final name =
        'innerforge-statement-${DateFormat('yyyy-MM').format(month)}.pdf';
    await Printing.sharePdf(bytes: await doc.save(), filename: name);
  }

  /// Shows the generated PDF inside the app. Handy on emulators without
  /// a share target installed.
  static Future<void> previewMonthStatement({
    required BuildContext context,
    required AppState app,
    required DateTime month,
    required ({double income, double expense}) totals,
    required List<Txn> txns,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('PDF preview')),
          body: PdfPreview(
            build: (format) async {
              final doc = await monthStatement(
                app: app,
                month: month,
                totals: totals,
                txns: txns,
              );
              return doc.save();
            },
          ),
        ),
      ),
    );
  }
}
