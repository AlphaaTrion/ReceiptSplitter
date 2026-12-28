import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bill_split/models/group_split.dart';
import 'package:bill_split/models/group_split_transaction.dart';
import 'package:bill_split/providers/group_split_provider.dart';
import 'package:bill_split/widgets/animated_charts.dart';
import 'package:bill_split/widgets/motion_widgets.dart';

void main() {
  group('Animated Charts', () {
    testWidgets('AnimatedRingChart displays total and switches readout on pill tap',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AnimatedRingChart(
                title: 'Spending Share',
                currencySymbol: '\$',
                segments: const [
                  ChartSegment(label: 'Alice', value: 60.0, color: Color(0xFF10B981)),
                  ChartSegment(label: 'Bob', value: 40.0, color: Color(0xFF06B6D4)),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Spending Share'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('\$100.00'), findsOneWidget);
      expect(find.text('Alice 60%'), findsOneWidget);
      expect(find.text('Bob 40%'), findsOneWidget);

      // Tap Alice legend pill to inspect her share
      await tester.tap(find.text('Alice 60%'));
      await tester.pumpAndSettle();

      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('\$60.00'), findsOneWidget);
      expect(find.text('60.0%'), findsOneWidget);

      // Tap replay button resets selection back to Total
      await tester.tap(find.byIcon(Icons.replay_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Total'), findsOneWidget);
      expect(find.text('\$100.00'), findsOneWidget);
    });

    testWidgets('AnimatedAreaTrendChart renders points and supports scrub tap',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnimatedAreaTrendChart(
              title: 'Spending Trend',
              subtitle: '3 splits',
              currencySymbol: '\$',
              points: const [
                TrendPoint(label: 'Mar 1', value: 45.0),
                TrendPoint(label: 'Mar 5', value: 82.5),
                TrendPoint(label: 'Mar 10', value: 60.0),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Spending Trend'), findsOneWidget);
      expect(find.text('Mar 1'), findsOneWidget);
      expect(find.text('Mar 10'), findsOneWidget);
      expect(find.text('3 splits'), findsOneWidget);
    });

    testWidgets('AnimatedBalanceDivergingChart displays positive and negative balances',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnimatedBalanceDivergingChart(
              currencySymbol: '\$',
              entries: const [
                BalanceBarEntry(name: 'Alice', netBalance: 25.0),
                BalanceBarEntry(name: 'Bob', netBalance: -25.0),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Balance Overview'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('+\$25.00'), findsOneWidget);
      expect(find.text('\$-25.00'), findsOneWidget);
    });
  });

  group('Motion Widgets', () {
    testWidgets('TactileMotionCard triggers onTap and AnimatedCountUp settles',
        (WidgetTester tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TactileMotionCard(
              onTap: () => tapped = true,
              child: const AnimatedCountUp(value: 42.5, prefix: '\$'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('\$42.50'), findsOneWidget);

      await tester.tap(find.byType(TactileMotionCard));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });
  });

  group('Group Split Undo Snapshot', () {
    test('DeletedGroupSplitSnapshot preserves group split and transaction shares', () {
      final gs = GroupSplit(id: 1, name: 'Austin Trip', profileId: 2);
      final txn = GroupSplitTransaction(
        id: 10,
        groupSplitId: 1,
        description: 'BBQ Dinner',
        totalAmount: 120.0,
        payerPersonName: 'Alice',
        sourceType: TransactionSourceType.manual,
        shares: [
          GroupSplitTransactionShare(
            transactionId: 10,
            personName: 'Alice',
            owedAmount: 60.0,
            paidAmount: 120.0,
          ),
          GroupSplitTransactionShare(
            transactionId: 10,
            personName: 'Bob',
            owedAmount: 60.0,
            paidAmount: 0.0,
          ),
        ],
      );

      final snapshot = DeletedGroupSplitSnapshot(
        groupSplit: gs,
        transactions: [txn],
      );

      expect(snapshot.groupSplit.name, 'Austin Trip');
      expect(snapshot.transactions.length, 1);
      expect(snapshot.transactions.first.description, 'BBQ Dinner');
      expect(snapshot.transactions.first.shares.length, 2);
      expect(snapshot.transactions.first.shares.last.owedAmount, 60.0);
    });
  });
}
