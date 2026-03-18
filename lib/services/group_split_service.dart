import '../models/group_split_transaction.dart';

class PersonBalance {
  final String personName;
  final double totalPaid;
  final double totalOwed;
  double get netBalance => totalPaid - totalOwed;

  PersonBalance({
    required this.personName,
    this.totalPaid = 0,
    this.totalOwed = 0,
  });
}

class SettlementPayment {
  final String fromPerson;
  final String toPerson;
  final double amount;

  SettlementPayment({
    required this.fromPerson,
    required this.toPerson,
    required this.amount,
  });
}

class GroupSplitService {
  /// Calculate net balance per person across all transactions in a group split.
  /// Positive balance = person is owed money (overpaid).
  /// Negative balance = person owes money (underpaid).
  static Map<String, PersonBalance> getBalances(List<GroupSplitTransaction> transactions) {
    final balances = <String, double>{};
    final totalPaid = <String, double>{};
    final totalOwed = <String, double>{};

    for (final txn in transactions) {
      // The payer paid the total amount
      totalPaid[txn.payerPersonName] =
          (totalPaid[txn.payerPersonName] ?? 0) + txn.totalAmount;

      // Each person owes their share
      for (final share in txn.shares) {
        totalOwed[share.personName] =
            (totalOwed[share.personName] ?? 0) + share.owedAmount;
      }
    }

    // Collect all person names
    final allPersons = <String>{};
    allPersons.addAll(totalPaid.keys);
    allPersons.addAll(totalOwed.keys);

    final result = <String, PersonBalance>{};
    for (final person in allPersons) {
      result[person] = PersonBalance(
        personName: person,
        totalPaid: totalPaid[person] ?? 0,
        totalOwed: totalOwed[person] ?? 0,
      );
    }

    return result;
  }

  /// Compute minimal settlement payments using greedy algorithm.
  /// Returns a list of payments that settle all debts.
  static List<SettlementPayment> getSettlementPlan(List<GroupSplitTransaction> transactions) {
    final balances = getBalances(transactions);
    
    // Build list of net balances (positive = owed money, negative = owes money)
    final nets = <String, double>{};
    for (final entry in balances.entries) {
      final net = entry.value.netBalance;
      if (net.abs() > 0.005) {
        nets[entry.key] = net;
      }
    }

    final payments = <SettlementPayment>[];

    // Separate into debtors (negative balance) and creditors (positive balance)
    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];

    for (final entry in nets.entries) {
      if (entry.value < -0.005) {
        debtors.add(MapEntry(entry.key, -entry.value)); // Make positive for easier math
      } else if (entry.value > 0.005) {
        creditors.add(MapEntry(entry.key, entry.value));
      }
    }

    // Sort by amount descending for greedy matching
    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    // Greedy settlement: match largest debtor with largest creditor
    int di = 0;
    int ci = 0;
    final debtAmounts = debtors.map((e) => e.value).toList();
    final creditAmounts = creditors.map((e) => e.value).toList();

    while (di < debtors.length && ci < creditors.length) {
      final amount = debtAmounts[di] < creditAmounts[ci]
          ? debtAmounts[di]
          : creditAmounts[ci];

      if (amount > 0.005) {
        payments.add(SettlementPayment(
          fromPerson: debtors[di].key,
          toPerson: creditors[ci].key,
          amount: double.parse(amount.toStringAsFixed(2)),
        ));
      }

      debtAmounts[di] -= amount;
      creditAmounts[ci] -= amount;

      if (debtAmounts[di] < 0.005) di++;
      if (creditAmounts[ci] < 0.005) ci++;
    }

    return payments;
  }
}
