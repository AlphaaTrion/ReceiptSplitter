import 'dart:convert';
import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../services/group_split_service.dart';

class GroupSplitShareService {
  static pw.Widget _tableCell(
    String text, {
    bool bold = false,
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor color = PdfColors.black,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
          fontSize: 10,
        ),
      ),
    );
  }

  /// Generate a PDF summary of a group split and share it.
  static Future<void> sharePdf({
    required GroupSplit groupSplit,
    required List<GroupSplitTransaction> transactions,
    required List<String> members,
    required String profileName,
    required String currencySymbol,
  }) async {
    final balances = GroupSplitService.getBalances(transactions);
    final settlements = GroupSplitService.getSettlementPlan(transactions);

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          // Title
          pw.Center(
            child: pw.Text(
              groupSplit.name,
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'Profile: $profileName  |  ${members.length} members',
              style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'Generated ${DateFormat.yMMMd().format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey500),
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Divider(),
          pw.SizedBox(height: 12),

          // Balances section
          pw.Text(
            'Balances',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1.5),
              2: const pw.FlexColumnWidth(1.5),
              3: const pw.FlexColumnWidth(1.5),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _tableCell('Member', bold: true),
                  _tableCell('Paid', bold: true, align: pw.TextAlign.right),
                  _tableCell('Owes', bold: true, align: pw.TextAlign.right),
                  _tableCell('Net', bold: true, align: pw.TextAlign.right),
                ],
              ),
              ...members.map((member) {
                final balance = balances[member];
                final net = balance?.netBalance ?? 0;
                final paid = balance?.totalPaid ?? 0;
                final owed = balance?.totalOwed ?? 0;
                return pw.TableRow(
                  children: [
                    _tableCell(member),
                    _tableCell('$currencySymbol${paid.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                    _tableCell('$currencySymbol${owed.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                    _tableCell(
                      '${net > 0 ? '+' : ''}$currencySymbol${net.toStringAsFixed(2)}',
                      align: pw.TextAlign.right,
                      color: net > 0.005
                          ? PdfColors.green700
                          : net < -0.005
                              ? PdfColors.red700
                              : PdfColors.black,
                    ),
                  ],
                );
              }),
            ],
          ),

          // Settlements section
          if (settlements.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'Who Owes Who',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.orange300),
                borderRadius: pw.BorderRadius.circular(8),
                color: PdfColors.orange50,
              ),
              child: pw.Column(
                children: settlements.map((s) {
                  return pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4),
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.RichText(
                            text: pw.TextSpan(
                              children: [
                                pw.TextSpan(
                                  text: s.fromPerson,
                                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                                ),
                                const pw.TextSpan(text: ' pays '),
                                pw.TextSpan(
                                  text: s.toPerson,
                                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                        pw.Text(
                          '$currencySymbol${s.amount.toStringAsFixed(2)}',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          // Transactions section
          if (transactions.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'Transactions (${transactions.length})',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            ...transactions.map((txn) {
              final dateStr = DateFormat.yMMMd()
                  .format(DateTime.fromMillisecondsSinceEpoch(txn.createdAt));
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(txn.description,
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.Text('$currencySymbol${txn.totalAmount.toStringAsFixed(2)}',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text('Paid by ${txn.payerPersonName}  |  $dateStr',
                        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                    if (txn.shares.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Wrap(
                        spacing: 8,
                        children: txn.shares.map((share) {
                          return pw.Text(
                            '${share.personName}: $currencySymbol${share.owedAmount.toStringAsFixed(2)}',
                            style: const pw.TextStyle(fontSize: 9),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],

          pw.SizedBox(height: 20),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'Generated by Bill Split',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey400),
            ),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${groupSplit.name.replaceAll(RegExp(r'[^\w\s-]'), '')}_summary.pdf');
    await file.writeAsBytes(await pdf.save());

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '${groupSplit.name} - Group Split Summary',
    );
  }

  /// Export group split data as JSON for another user to import.
  static Future<void> exportGroupSplit({
    required GroupSplit groupSplit,
    required List<GroupSplitTransaction> transactions,
    required List<String> members,
    required String profileName,
  }) async {
    final exportData = {
      'version': 1,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'groupSplit': {
        'name': groupSplit.name,
        'profileName': profileName,
        'members': members,
        'createdAt': groupSplit.createdAt,
      },
      'transactions': transactions.map((txn) => {
        'description': txn.description,
        'totalAmount': txn.totalAmount,
        'payerPersonName': txn.payerPersonName,
        'createdAt': txn.createdAt,
        'sourceType': txn.sourceType == TransactionSourceType.receipt ? 'RECEIPT' : 'MANUAL',
        'shares': txn.shares.map((share) => {
          'personName': share.personName,
          'owedAmount': share.owedAmount,
          'paidAmount': share.paidAmount,
        }).toList(),
      }).toList(),
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(exportData);
    final dir = await getTemporaryDirectory();
    final safeName = groupSplit.name.replaceAll(RegExp(r'[^\w\s-]'), '');
    final file = File('${dir.path}/${safeName}_export.billsplit');
    await file.writeAsString(jsonStr);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: '${groupSplit.name} - Bill Split Export',
    );
  }

  /// Parse an imported file and return the data needed to create a group split.
  /// Returns null if the file is invalid.
  static Map<String, dynamic>? parseImportFile(String jsonStr) {
    try {
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      if (data['version'] != 1) return null;
      if (data['groupSplit'] == null) return null;
      if (data['transactions'] == null) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Generate a deduplicated name for an imported group split.
  /// Format: {name}-import, {name}-import-2, {name}-import-3, etc.
  static String getDeduplicatedName(String baseName, List<String> existingNames) {
    final importName = '$baseName-import';
    if (!existingNames.contains(importName)) return importName;

    int counter = 2;
    while (existingNames.contains('$importName-$counter')) {
      counter++;
    }
    return '$importName-$counter';
  }
}
