import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';
import '../services/group_split_service.dart';
import '../services/payment_service.dart';

class GroupSplitShareService {
  static const _emeraldDark = PdfColor.fromInt(0xFF064E3B);
  static const _emerald = PdfColor.fromInt(0xFF10B981);
  static const _emeraldSoft = PdfColor.fromInt(0xFFECFDF5);
  static const _emeraldBorder = PdfColor.fromInt(0xFFA7F3D0);
  static const _rose = PdfColor.fromInt(0xFFE11D48);
  static const _slateDark = PdfColor.fromInt(0xFF0F172A);
  static const _slateMuted = PdfColor.fromInt(0xFF64748B);
  static const _slateBorder = PdfColor.fromInt(0xFFE2E8F0);
  static const _slateLight = PdfColor.fromInt(0xFFF8FAFC);

  static pw.Widget _tableCell(
    String text, {
    bool bold = false,
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor color = _slateDark,
    double fontSize = 9.5,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
          fontSize: fontSize,
        ),
      ),
    );
  }

  static pw.Widget _kpiCard(String label, String value, {PdfColor valueColor = _slateDark}) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: pw.BoxDecoration(
          color: _slateLight,
          border: pw.Border.all(color: _slateBorder),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: _slateMuted,
                letterSpacing: 0.6,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _sectionHeader(String title, {String? trailing}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Row(
            children: [
              pw.Container(
                width: 4,
                height: 15,
                decoration: pw.BoxDecoration(
                  color: _emerald,
                  borderRadius: pw.BorderRadius.circular(2),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 13.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _slateDark,
                ),
              ),
            ],
          ),
          if (trailing != null)
            pw.Text(
              trailing,
              style: const pw.TextStyle(fontSize: 9, color: _slateMuted),
            ),
        ],
      ),
    );
  }

  static pw.Widget _balanceBar(double net, double maxAbs) {
    const halfWidth = 36.0;
    final frac = maxAbs > 0 ? (net.abs() / maxAbs).clamp(0.0, 1.0) : 0.0;
    final barW = (halfWidth * frac).clamp(0.0, halfWidth);
    final barR = barW < 4 ? barW / 2 : 3.0;

    return pw.Container(
      width: halfWidth * 2 + 2,
      height: 10,
      alignment: pw.Alignment.center,
      child: pw.Row(
        children: [
          pw.Container(
            width: halfWidth,
            height: 8,
            alignment: pw.Alignment.centerRight,
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFF1F5F9),
              borderRadius: pw.BorderRadius.only(
                topLeft: pw.Radius.circular(3),
                bottomLeft: pw.Radius.circular(3),
              ),
            ),
            child: net < -0.005
                ? pw.Container(
                    width: barW,
                    height: 8,
                    decoration: pw.BoxDecoration(
                      color: _rose,
                      borderRadius: pw.BorderRadius.only(
                        topLeft: pw.Radius.circular(barR),
                        bottomLeft: pw.Radius.circular(barR),
                      ),
                    ),
                  )
                : null,
          ),
          pw.Container(width: 1.5, height: 10, color: _slateMuted),
          pw.Container(
            width: halfWidth,
            height: 8,
            alignment: pw.Alignment.centerLeft,
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFF1F5F9),
              borderRadius: pw.BorderRadius.only(
                topRight: pw.Radius.circular(3),
                bottomRight: pw.Radius.circular(3),
              ),
            ),
            child: net > 0.005
                ? pw.Container(
                    width: barW,
                    height: 8,
                    decoration: pw.BoxDecoration(
                      color: _emerald,
                      borderRadius: pw.BorderRadius.only(
                        topRight: pw.Radius.circular(barR),
                        bottomRight: pw.Radius.circular(barR),
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }

  /// Build the polished PDF bytes for a group split.
  static Future<Uint8List> buildPdfBytes({
    required GroupSplit groupSplit,
    required List<GroupSplitTransaction> transactions,
    required List<String> members,
    required String profileName,
    required String currencySymbol,
    Map<String, PersonPaymentHandles> paymentHandles = const {},
    Map<String, List<String>> mergedGroups = const {},
  }) async {
    final rawBalances = GroupSplitService.getBalances(transactions);
    final balances = mergedGroups.isEmpty
        ? rawBalances
        : GroupSplitService.applyMerges(rawBalances, members, mergedGroups);
    final displayMembers = mergedGroups.isEmpty ? members : balances.keys.toList();
    final settlements = GroupSplitService.getSettlementPlanFromBalances(balances);
    final expenseTxns = transactions.where((t) => !t.isSettlement).toList();
    final totalSpend = expenseTxns.fold<double>(0, (sum, t) => sum + t.totalAmount);
    final avgPerPerson = members.isNotEmpty ? totalSpend / members.length : 0.0;
    final maxAbsNet = displayMembers.fold<double>(
      0.0,
      (m, name) {
        final v = (balances[name]?.netBalance ?? 0.0).abs();
        return v > m ? v : m;
      },
    );

    final pdf = pw.Document(
      title: '${groupSplit.name} - Bill Split Report',
      author: 'Bill Split',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _slateBorder)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated by Bill Split  |  100% Offline',
                style: const pw.TextStyle(fontSize: 8.5, color: _slateMuted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8.5, color: _slateMuted),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Branded Hero Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: _emeraldDark,
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        groupSplit.name,
                        style: pw.TextStyle(
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        '$profileName  |  ${members.length} members  |  ${DateFormat.yMMMd().format(DateTime.now())}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColor.fromInt(0xFFA7F3D0),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: pw.BoxDecoration(
                    color: _emerald,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    'BILL SPLIT',
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // KPI Summary Strip
          pw.Row(
            children: [
              _kpiCard(
                'Total Spent',
                '$currencySymbol${totalSpend.toStringAsFixed(2)}',
                valueColor: _emeraldDark,
              ),
              pw.SizedBox(width: 10),
              _kpiCard(
                'Expenses',
                '${expenseTxns.length}',
              ),
              pw.SizedBox(width: 10),
              _kpiCard(
                'Avg / Person',
                '$currencySymbol${avgPerPerson.toStringAsFixed(2)}',
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // Balances Table with Visual Diverging Bars (top-level pw.Table so MultiPage splits rows across pages)
          _sectionHeader('Member Balances', trailing: 'Green = owed  |  Red = owes'),
          pw.Table(
            border: pw.TableBorder.all(color: _slateBorder, width: 0.75),
            columnWidths: {
              0: const pw.FlexColumnWidth(2.1),
              1: const pw.FlexColumnWidth(1.3),
              2: const pw.FlexColumnWidth(1.3),
              3: const pw.FixedColumnWidth(84),
              4: const pw.FlexColumnWidth(1.4),
            },
            children: [
              pw.TableRow(
                repeat: true,
                decoration: const pw.BoxDecoration(color: _slateLight),
                children: [
                  _tableCell('Member', bold: true, color: _slateMuted, fontSize: 8.5),
                  _tableCell('Paid', bold: true, align: pw.TextAlign.right, color: _slateMuted, fontSize: 8.5),
                  _tableCell('Share', bold: true, align: pw.TextAlign.right, color: _slateMuted, fontSize: 8.5),
                  _tableCell('Balance', bold: true, align: pw.TextAlign.center, color: _slateMuted, fontSize: 8.5),
                  _tableCell('Net', bold: true, align: pw.TextAlign.right, color: _slateMuted, fontSize: 8.5),
                ],
              ),
              ...displayMembers.asMap().entries.map((entry) {
                final idx = entry.key;
                final member = entry.value;
                final balance = balances[member];
                final net = balance?.netBalance ?? 0;
                final paid = balance?.totalPaid ?? 0;
                final owed = balance?.totalOwed ?? 0;
                final netColor = net > 0.005
                    ? _emeraldDark
                    : net < -0.005
                        ? _rose
                        : _slateMuted;

                return pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: idx.isOdd ? _slateLight : PdfColors.white,
                  ),
                  children: [
                    _tableCell(member, bold: true),
                    _tableCell('$currencySymbol${paid.toStringAsFixed(2)}', align: pw.TextAlign.right),
                    _tableCell('$currencySymbol${owed.toStringAsFixed(2)}', align: pw.TextAlign.right),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                      child: _balanceBar(net, maxAbsNet),
                    ),
                    _tableCell(
                      '${net > 0.005 ? '+' : net < -0.005 ? '-' : ''}$currencySymbol${net.abs().toStringAsFixed(2)}',
                      bold: true,
                      align: pw.TextAlign.right,
                      color: netColor,
                    ),
                  ],
                );
              }),
            ],
          ),

          // Settlement Plan (individual top-level cards so large settlement lists paginate cleanly)
          if (settlements.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            _sectionHeader(
              'How to Settle Up',
              trailing: '${settlements.length} ${settlements.length == 1 ? 'transfer' : 'transfers'}',
            ),
            ...settlements.asMap().entries.map((entry) {
              final i = entry.key;
              final s = entry.value;
              final recipientKey =
                  (mergedGroups[s.toPerson]?.first ?? s.toPerson)
                      .trim()
                      .toLowerCase();
              final recipientHandles = paymentHandles[recipientKey];
              final handleHint = recipientHandles != null && !recipientHandles.isEmpty
                  ? recipientHandles.formattedSummary().replaceAll('•', '|')
                  : null;

              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 6),
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: pw.BoxDecoration(
                  color: _emeraldSoft,
                  border: pw.Border.all(color: _emeraldBorder),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      children: [
                        pw.Container(
                          width: 18,
                          height: 18,
                          alignment: pw.Alignment.center,
                          decoration: pw.BoxDecoration(
                            color: _emerald,
                            borderRadius: pw.BorderRadius.circular(9),
                          ),
                          child: pw.Text(
                            '${i + 1}',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.white,
                            ),
                          ),
                        ),
                        pw.SizedBox(width: 10),
                        pw.Expanded(
                          child: pw.RichText(
                            text: pw.TextSpan(
                              style: const pw.TextStyle(fontSize: 11, color: _slateDark),
                              children: [
                                pw.TextSpan(
                                  text: s.fromPerson,
                                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                                ),
                                const pw.TextSpan(text: '  pays  '),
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
                            fontSize: 13,
                            color: _emeraldDark,
                          ),
                        ),
                      ],
                    ),
                    if (handleHint != null) ...[
                      pw.SizedBox(height: 3),
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(left: 28),
                        child: pw.Text(
                          handleHint,
                          style: const pw.TextStyle(fontSize: 8.5, color: _slateMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],

          // Transactions Ledger
          if (transactions.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            _sectionHeader('Expense Breakdown', trailing: '${transactions.length} items'),
            ...transactions.map((txn) {
              final dateStr = DateFormat.yMMMd()
                  .format(DateTime.fromMillisecondsSinceEpoch(txn.createdAt));
              final sourceTag = txn.sourceType == TransactionSourceType.receipt
                  ? 'RECEIPT'
                  : txn.sourceType == TransactionSourceType.settlement
                      ? 'SETTLED'
                      : 'MANUAL';

              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(11),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  border: pw.Border.all(color: _slateBorder),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            txn.description,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 11,
                              color: _slateDark,
                            ),
                          ),
                        ),
                        pw.Text(
                          '$currencySymbol${txn.totalAmount.toStringAsFixed(2)}',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 11.5,
                            color: _emeraldDark,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      children: [
                        pw.Text(
                          'Paid by ${txn.payerPersonName}  |  $dateStr',
                          style: const pw.TextStyle(fontSize: 8.5, color: _slateMuted),
                        ),
                        pw.SizedBox(width: 8),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: pw.BoxDecoration(
                            color: _slateLight,
                            border: pw.Border.all(color: _slateBorder, width: 0.6),
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            sourceTag,
                            style: pw.TextStyle(
                              fontSize: 7,
                              fontWeight: pw.FontWeight.bold,
                              color: _slateMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (txn.shares.isNotEmpty) ...[
                      pw.SizedBox(height: 6),
                      pw.Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: txn.shares.map((share) {
                          return pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: pw.BoxDecoration(
                              color: _slateLight,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              '${share.personName}: $currencySymbol${share.owedAmount.toStringAsFixed(2)}',
                              style: const pw.TextStyle(fontSize: 8.5, color: _slateDark),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  /// Generate a polished PDF summary of a group split and share it.
  static Future<void> sharePdf({
    required GroupSplit groupSplit,
    required List<GroupSplitTransaction> transactions,
    required List<String> members,
    required String profileName,
    required String currencySymbol,
    Map<String, PersonPaymentHandles> paymentHandles = const {},
    Map<String, List<String>> mergedGroups = const {},
  }) async {
    final bytes = await buildPdfBytes(
      groupSplit: groupSplit,
      transactions: transactions,
      members: members,
      profileName: profileName,
      currencySymbol: currencySymbol,
      paymentHandles: paymentHandles,
      mergedGroups: mergedGroups,
    );

    final dir = await getTemporaryDirectory();
    final safeName = groupSplit.name.replaceAll(RegExp(r'[^\w\s-]'), '').trim();
    final file = File('${dir.path}/${safeName.isEmpty ? 'group_split' : safeName}_summary.pdf');
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '${groupSplit.name} - Group Split Summary',
    );
  }

  /// Build a clean, chat-ready text summary for iMessage, WhatsApp, or SMS.
  static String buildFormattedText({
    required GroupSplit groupSplit,
    required List<GroupSplitTransaction> transactions,
    required List<String> members,
    required String profileName,
    required String currencySymbol,
    Map<String, PersonPaymentHandles> paymentHandles = const {},
    Map<String, List<String>> mergedGroups = const {},
  }) {
    final rawBalances = GroupSplitService.getBalances(transactions);
    final balances = mergedGroups.isEmpty
        ? rawBalances
        : GroupSplitService.applyMerges(rawBalances, members, mergedGroups);
    final displayMembers = mergedGroups.isEmpty ? members : balances.keys.toList();
    final settlements = GroupSplitService.getSettlementPlanFromBalances(balances);
    final expenseTxns = transactions.where((t) => !t.isSettlement).toList();
    final totalSpend = expenseTxns.fold<double>(0, (sum, t) => sum + t.totalAmount);

    final b = StringBuffer();
    b.writeln('${groupSplit.name} — Bill Split Summary');
    b.writeln('$profileName  •  ${members.length} members  •  ${expenseTxns.length} expenses');
    b.writeln('Total Spent: $currencySymbol${totalSpend.toStringAsFixed(2)}');

    if (settlements.isNotEmpty) {
      b.writeln();
      b.writeln('How to Settle Up:');
      for (var i = 0; i < settlements.length; i++) {
        final s = settlements[i];
        b.writeln('${i + 1}. ${s.fromPerson} pays ${s.toPerson} $currencySymbol${s.amount.toStringAsFixed(2)}');
        final recipientKey = (mergedGroups[s.toPerson]?.first ?? s.toPerson)
            .trim()
            .toLowerCase();
        final handles = paymentHandles[recipientKey];
        if (handles != null && !handles.isEmpty) {
          b.writeln('   ${handles.formattedSummary()}');
        }
      }
    } else if (transactions.isNotEmpty &&
        GroupSplitService.isAllSettledFromBalances(balances)) {
      b.writeln();
      b.writeln('Status: All settled!');
    }

    if (displayMembers.isNotEmpty) {
      b.writeln();
      b.writeln('Balances:');
      for (final member in displayMembers) {
        final bal = balances[member];
        final net = bal?.netBalance ?? 0.0;
        final sign = net > 0.005 ? '+' : net < -0.005 ? '-' : '';
        b.writeln('• $member: $sign$currencySymbol${net.abs().toStringAsFixed(2)} '
            '(Paid $currencySymbol${(bal?.totalPaid ?? 0).toStringAsFixed(2)})');
      }
    }

    b.writeln();
    b.write('Shared via Bill Split');
    return b.toString();
  }

  /// Share the chat-ready text summary via the native share sheet.
  static Future<void> shareFormattedText({
    required GroupSplit groupSplit,
    required List<GroupSplitTransaction> transactions,
    required List<String> members,
    required String profileName,
    required String currencySymbol,
    Map<String, PersonPaymentHandles> paymentHandles = const {},
    Map<String, List<String>> mergedGroups = const {},
  }) async {
    final text = buildFormattedText(
      groupSplit: groupSplit,
      transactions: transactions,
      members: members,
      profileName: profileName,
      currencySymbol: currencySymbol,
      paymentHandles: paymentHandles,
      mergedGroups: mergedGroups,
    );
    await Share.share(text, subject: '${groupSplit.name} - Group Split Summary');
  }

  /// Export group split data as JSON for another user to import.
  static Future<void> exportGroupSplit({
    required GroupSplit groupSplit,
    required List<GroupSplitTransaction> transactions,
    required List<String> members,
    required String profileName,
  }) async {
    final hasSettlements = transactions.any((t) => t.isSettlement);
    final exportData = {
      'version': hasSettlements ? 2 : 1,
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
        'sourceType': txn.sourceType.toDbString(),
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
      final version = data['version'];
      if (version != 1 && version != 2) return null;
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
