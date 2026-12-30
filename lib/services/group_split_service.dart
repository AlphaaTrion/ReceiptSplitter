import '../models/group_split_transaction.dart';

class PersonBalance {
  final String personName;
  final double totalPaid;
  final double totalOwed;
  final double settledNet;
  double get netBalance => (totalPaid - totalOwed) + settledNet;

  PersonBalance({
    required this.personName,
    this.totalPaid = 0,
    this.totalOwed = 0,
    this.settledNet = 0,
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
  /// Settlement transactions adjust [settledNet] without inflating expense [totalPaid]/[totalOwed].
  static Map<String, PersonBalance> getBalances(List<GroupSplitTransaction> transactions) {
    final totalPaid = <String, double>{};
    final totalOwed = <String, double>{};
    final settledNet = <String, double>{};

    for (final txn in transactions) {
      if (txn.isSettlement) {
        settledNet[txn.payerPersonName] =
            (settledNet[txn.payerPersonName] ?? 0) + txn.totalAmount;
        for (final share in txn.shares) {
          settledNet[share.personName] =
              (settledNet[share.personName] ?? 0) - share.owedAmount;
        }
      } else {
        // The payer paid the total expense amount
        totalPaid[txn.payerPersonName] =
            (totalPaid[txn.payerPersonName] ?? 0) + txn.totalAmount;

        // Each person owes their expense share
        for (final share in txn.shares) {
          totalOwed[share.personName] =
              (totalOwed[share.personName] ?? 0) + share.owedAmount;
        }
      }
    }

    // Collect all person names
    final allPersons = <String>{};
    allPersons.addAll(totalPaid.keys);
    allPersons.addAll(totalOwed.keys);
    allPersons.addAll(settledNet.keys);

    final result = <String, PersonBalance>{};
    for (final person in allPersons) {
      result[person] = PersonBalance(
        personName: person,
        totalPaid: totalPaid[person] ?? 0,
        totalOwed: totalOwed[person] ?? 0,
        settledNet: settledNet[person] ?? 0,
      );
    }

    return result;
  }

  /// True only when there are transactions, no transfers remain, and every
  /// member's net balance is within 1-cent rounding tolerance.
  static bool isAllSettled(List<GroupSplitTransaction> transactions) {
    if (transactions.isEmpty) return false;
    final balances = getBalances(transactions);
    return isAllSettledFromBalances(balances);
  }

  static bool isAllSettledFromBalances(Map<String, PersonBalance> balances) {
    if (balances.isEmpty) return false;
    return getSettlementPlanFromBalances(balances).isEmpty &&
        balances.values.every((b) => b.netBalance.abs() <= 0.015);
  }

  /// Combine merged groups (Couples Mode) into single [PersonBalance] entries.
  static Map<String, PersonBalance> applyMerges(
    Map<String, PersonBalance> balances,
    List<String> allMembers,
    Map<String, List<String>> mergedGroups,
  ) {
    final mergedMembers = <String>{};
    for (final group in mergedGroups.values) {
      mergedMembers.addAll(group);
    }

    final result = <String, PersonBalance>{};
    final orderedKeys = <String>{...allMembers, ...balances.keys};
    for (final member in orderedKeys) {
      if (!mergedMembers.contains(member)) {
        result[member] = balances[member] ?? PersonBalance(personName: member);
      }
    }

    for (final entry in mergedGroups.entries) {
      double paid = 0;
      double owed = 0;
      double settled = 0;
      for (final m in entry.value) {
        final b = balances[m];
        if (b != null) {
          paid += b.totalPaid;
          owed += b.totalOwed;
          settled += b.settledNet;
        }
      }
      result[entry.key] = PersonBalance(
        personName: entry.key,
        totalPaid: paid,
        totalOwed: owed,
        settledNet: settled,
      );
    }
    return result;
  }

  /// Compute minimal settlement payments from a precomputed balance map.
  static List<SettlementPayment> getSettlementPlanFromBalances(
    Map<String, PersonBalance> balances,
  ) {
    final nets = <String, double>{};
    for (final entry in balances.entries) {
      final net = entry.value.netBalance;
      if (net.abs() > 0.005) {
        nets[entry.key] = net;
      }
    }

    final payments = <SettlementPayment>[];
    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];

    for (final entry in nets.entries) {
      if (entry.value < -0.005) {
        debtors.add(MapEntry(entry.key, -entry.value));
      } else if (entry.value > 0.005) {
        creditors.add(MapEntry(entry.key, entry.value));
      }
    }

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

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

  /// Compute minimal settlement payments using greedy algorithm.
  /// Returns a list of payments that settle all debts.
  static List<SettlementPayment> getSettlementPlan(List<GroupSplitTransaction> transactions) {
    return getSettlementPlanFromBalances(getBalances(transactions));
  }
}
