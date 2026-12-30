import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:bill_split/models/group_split.dart';
import 'package:bill_split/models/group_split_transaction.dart';
import 'package:bill_split/services/group_split_service.dart';
import 'package:bill_split/services/group_split_share_service.dart';
import 'package:bill_split/services/payment_service.dart';

void main() {
  group('PaymentService URL & Zelle builders', () {
    test('buildVenmoAppUri and buildVenmoWebUri format recipient, amount, and memo', () {
      expect(
        PaymentService.buildVenmoAppUri(
          handle: '@alice',
          amount: 50,
          memo: 'Lake Tahoe Trip',
        ).toString(),
        'venmo://paycharge?txn=pay&recipients=alice&amount=50.00&note=Lake+Tahoe+Trip',
      );
      expect(
        PaymentService.buildVenmoAppUri(
          handle: 'https://venmo.com/u/alice',
          amount: 40,
          currencyCode: 'EUR',
        ).toString(),
        'venmo://paycharge?txn=pay&recipients=alice',
      );
      expect(
        PaymentService.buildVenmoWebUri(
          handle: 'alice',
          amount: 25.5,
          memo: 'Dinner',
        ).toString(),
        'https://venmo.com/alice?txn=pay&amount=25.50&note=Dinner',
      );
    });

    test('ZelleBankApp maps ids to bank entries', () {
      expect(ZelleBankApp.fromId('chase'), ZelleBankApp.chase);
      expect(ZelleBankApp.chase.androidPackage, 'com.chase.sig.android');
      expect(ZelleBankApp.fromId('unknown'), ZelleBankApp.none);
    });

    test('buildCashAppUri normalizes cashtags and includes amount', () {
      expect(
        PaymentService.buildCashAppUri(handle: 'alice', amount: 42.5).toString(),
        'https://cash.app/\$alice/42.50',
      );
      expect(
        PaymentService.buildCashAppUri(handle: '\$alice', amount: 12).toString(),
        'https://cash.app/\$alice/12.00',
      );
      expect(
        PaymentService.buildCashAppUri(
          handle: 'https://cash.app/\$alice',
          amount: 19.99,
        ).toString(),
        'https://cash.app/\$alice/19.99',
      );
      expect(
        PaymentService.buildCashAppUri(
          handle: 'alice',
          amount: 40,
          currencyCode: 'EUR',
        ).toString(),
        'https://cash.app/\$alice',
      );
      expect(
        PaymentService.buildCashAppUri(
          handle: 'https://cash.app/\$alice/25',
          amount: 40,
          currencyCode: 'EUR',
        ).toString(),
        'https://cash.app/\$alice',
      );
      expect(
        PaymentService.buildCashAppUri(handle: null, amount: 10).toString(),
        'https://cash.app/',
      );
    });

    test('buildPayPalUri normalizes handles and includes amount', () {
      expect(
        PaymentService.buildPayPalUri(handle: 'bobpay', amount: 80).toString(),
        'https://www.paypal.com/paypalme/bobpay/80.00',
      );
      expect(
        PaymentService.buildPayPalUri(
          handle: 'bobpay',
          amount: 40,
          currencyCode: 'EUR',
        ).toString(),
        'https://www.paypal.com/paypalme/bobpay/40.00EUR',
      );
      expect(
        PaymentService.buildPayPalUri(
          handle: 'bobpay',
          amount: 1250.6,
          currencyCode: 'JPY',
        ).toString(),
        'https://www.paypal.com/paypalme/bobpay/1251JPY',
      );
      expect(
        PaymentService.buildPayPalUri(
          handle: 'bobpay',
          amount: 40,
          currencyCode: 'QAR',
        ).toString(),
        'https://www.paypal.com/paypalme/bobpay',
      );
      expect(
        PaymentService.buildPayPalUri(
          handle: 'https://paypal.me/bobpay/25',
          amount: 33.4,
        ).toString(),
        'https://www.paypal.com/paypalme/bobpay/33.40',
      );
      expect(
        PaymentService.buildPayPalUri(handle: '', amount: 15).toString(),
        'https://www.paypal.com/myaccount/transfer/homepage',
      );
    });

    test('buildZelleCopyText formats recipient, amount, and optional memo', () {
      expect(
        PaymentService.buildZelleCopyText(
          recipientName: 'Alice',
          handle: 'alice@example.com',
          amount: 55.25,
          currencySymbol: '\$',
          memo: 'Lake Tahoe Trip',
        ),
        'alice@example.com — \$55.25 (Lake Tahoe Trip)',
      );
      expect(
        PaymentService.buildZelleCopyText(
          recipientName: 'Alice',
          amount: 10,
          currencySymbol: '\$',
        ),
        'Alice — \$10.00',
      );
    });

    test('PersonPaymentHandles serializes and formats summary', () {
      const handles = PersonPaymentHandles(
        cashApp: 'alice',
        paypal: '@alicepay',
        zelle: 'alice@example.com',
      );
      final roundTrip = PersonPaymentHandles.fromJson(handles.toJson());
      expect(roundTrip.cashApp, 'alice');
      expect(roundTrip.paypal, '@alicepay');
      expect(roundTrip.zelle, 'alice@example.com');
      expect(
        roundTrip.formattedSummary(),
        'Cash App: \$alice  •  PayPal: alicepay  •  Zelle: alice@example.com',
      );
    });
  });

  group('GroupSplitShareService enhanced exports', () {
    final groupSplit = GroupSplit(
      id: 1,
      name: 'Lake Tahoe Trip',
      profileId: 1,
      createdAt: DateTime(2026, 12, 20).millisecondsSinceEpoch,
    );
    const members = ['Alice', 'Bob', 'Charlie'];
    final transactions = [
      GroupSplitTransaction(
        id: 1,
        groupSplitId: 1,
        description: 'Cabin Rental',
        totalAmount: 300.0,
        payerPersonName: 'Alice',
        createdAt: DateTime(2026, 12, 20).millisecondsSinceEpoch,
        sourceType: TransactionSourceType.manual,
        shares: [
          GroupSplitTransactionShare(
            transactionId: 1,
            personName: 'Alice',
            owedAmount: 100.0,
            paidAmount: 300.0,
          ),
          GroupSplitTransactionShare(
            transactionId: 1,
            personName: 'Bob',
            owedAmount: 100.0,
            paidAmount: 0.0,
          ),
          GroupSplitTransactionShare(
            transactionId: 1,
            personName: 'Charlie',
            owedAmount: 100.0,
            paidAmount: 0.0,
          ),
        ],
      ),
    ];
    final paymentHandles = {
      'alice': const PersonPaymentHandles(
        cashApp: '\$alice',
        zelle: 'alice@example.com',
      ),
    };

    test('buildFormattedText includes totals, settlements, handles, and balances', () {
      final text = GroupSplitShareService.buildFormattedText(
        groupSplit: groupSplit,
        transactions: transactions,
        members: members,
        profileName: 'Weekend Crew',
        currencySymbol: '\$',
        paymentHandles: paymentHandles,
      );

      expect(text, contains('Lake Tahoe Trip — Bill Split Summary'));
      expect(text, contains('Total Spent: \$300.00'));
      expect(text, contains('How to Settle Up:'));
      expect(text, contains('Bob pays Alice \$100.00'));
      expect(text, contains('Cash App: \$alice  •  Zelle: alice@example.com'));
      expect(text, contains('• Alice: +\$200.00'));
    });

    test('settlement transactions clear balances without inflating total spend', () {
      final settledTxns = [
        ...transactions,
        GroupSplitTransaction(
          id: 2,
          groupSplitId: 1,
          description: 'Settled: Bob → Alice',
          totalAmount: 100.0,
          payerPersonName: 'Bob',
          sourceType: TransactionSourceType.settlement,
          shares: [
            GroupSplitTransactionShare(
              transactionId: 2,
              personName: 'Alice',
              owedAmount: 100.0,
              paidAmount: 0.0,
            ),
          ],
        ),
        GroupSplitTransaction(
          id: 3,
          groupSplitId: 1,
          description: 'Settled: Charlie → Alice',
          totalAmount: 100.0,
          payerPersonName: 'Charlie',
          sourceType: TransactionSourceType.settlement,
          shares: [
            GroupSplitTransactionShare(
              transactionId: 3,
              personName: 'Alice',
              owedAmount: 100.0,
              paidAmount: 0.0,
            ),
          ],
        ),
      ];

      final text = GroupSplitShareService.buildFormattedText(
        groupSplit: groupSplit,
        transactions: settledTxns,
        members: members,
        profileName: 'Weekend Crew',
        currencySymbol: '\$',
      );

      expect(text, contains('Total Spent: \$300.00'));
      expect(text, contains('1 expenses'));
      expect(text, contains('Status: All settled!'));
      expect(text, isNot(contains('How to Settle Up:')));

      // Verify settlement transfers don't inflate expense shares
      final balances = GroupSplitService.getBalances(settledTxns);
      expect(balances['Alice']!.totalPaid, 300.0);
      expect(balances['Alice']!.totalOwed, 100.0);
      expect(balances['Alice']!.netBalance, 0.0);
      expect(GroupSplitService.isAllSettled(settledTxns), isTrue);
    });

    test('Couples Mode applyMerges combines balances and settlements cleanly', () {
      final raw = GroupSplitService.getBalances(transactions);
      final merged = GroupSplitService.applyMerges(
        raw,
        members,
        {'Bob & Charlie': ['Bob', 'Charlie']},
      );
      expect(merged['Bob & Charlie']!.netBalance, -200.0);
      expect(merged['Alice']!.netBalance, 200.0);

      final plan = GroupSplitService.getSettlementPlanFromBalances(merged);
      expect(plan.length, 1);
      expect(plan.first.fromPerson, 'Bob & Charlie');
      expect(plan.first.toPerson, 'Alice');
      expect(plan.first.amount, 200.0);
    });

    test('buildPdfBytes generates a valid PDF document', () async {
      final bytes = await GroupSplitShareService.buildPdfBytes(
        groupSplit: groupSplit,
        transactions: transactions,
        members: members,
        profileName: 'Weekend Crew',
        currencySymbol: '\$',
        paymentHandles: paymentHandles,
      );

      expect(bytes.length, greaterThan(1000));
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });

    test('buildPdfBytes paginates large groups without overflow', () async {
      final largeMembers = List.generate(40, (i) => 'Member ${i + 1}');
      final largeTransactions = [
        GroupSplitTransaction(
          id: 1,
          groupSplitId: 1,
          description: 'Group Resort Booking',
          totalAmount: 4000.0,
          payerPersonName: largeMembers.first,
          createdAt: DateTime(2026, 12, 20).millisecondsSinceEpoch,
          sourceType: TransactionSourceType.manual,
          shares: [
            for (var i = 0; i < largeMembers.length; i++)
              GroupSplitTransactionShare(
                transactionId: 1,
                personName: largeMembers[i],
                owedAmount: 100.0,
                paidAmount: i == 0 ? 4000.0 : 0.0,
              ),
          ],
        ),
      ];

      final bytes = await GroupSplitShareService.buildPdfBytes(
        groupSplit: groupSplit,
        transactions: largeTransactions,
        members: largeMembers,
        profileName: 'Big Trip',
        currencySymbol: '\$',
        paymentHandles: const {},
      );

      expect(bytes.length, greaterThan(2000));
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });
}
