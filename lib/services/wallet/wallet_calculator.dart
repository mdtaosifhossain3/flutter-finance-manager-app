import 'package:finance_manager_app/core/domain/transaction_type.dart';
import 'package:finance_manager_app/models/category_model/transaction_model.dart';
import 'package:finance_manager_app/models/wallet_model/wallet_models.dart';

class WalletCalculator {
  /// Cash-out charge (percent) suggested per wallet. Users can change it,
  /// since providers change their rates.
  static const Map<String, double> defaultCashOutRates = {
    'bkash': 1.85,
    'nagad': 1.49,
    'rocket': 1.8,
    'upay': 1.4,
  };

  static int cashOutFee(int amount, double ratePercent) =>
      (amount * ratePercent / 100).round();

  /// Balances for the wallets in [openings] plus any wallet that has
  /// activity, in the order of [allWallets].
  ///
  /// A wallet only counts entries from its start date on, so months before
  /// the user started tracking it don't pull the balance down. [since]
  /// gives the start of wallets without a saved one; null counts all time.
  static List<WalletBalance> balances({
    required Map<String, int> openings,
    required List<TransactionModel> transactions,
    required List<WalletTransfer> transfers,
    Map<String, DateTime> starts = const {},
    DateTime? since,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final monthStart = DateTime(today.year, today.month);
    DateTime? startOf(String m) => starts[m] ?? since;
    bool counts(String m, DateTime d) {
      final s = startOf(m);
      return s == null || !d.isBefore(s);
    }

    final income = <String, int>{};
    final expense = <String, int>{};
    final tIn = <String, int>{};
    final tOut = <String, int>{};
    final monthIn = <String, int>{};
    final monthOut = <String, int>{};
    void add(Map<String, int> map, String m, int v) =>
        map[m] = (map[m] ?? 0) + v;

    for (final t in transactions) {
      final m = t.paymentMethod;
      final isIncome = t.type == TransactionType.income;
      if (counts(m, t.date)) add(isIncome ? income : expense, m, t.amount);
      if (!t.date.isBefore(monthStart)) {
        add(isIncome ? monthIn : monthOut, m, t.amount);
      }
    }
    for (final t in transfers) {
      if (counts(t.fromMethod, t.date)) add(tOut, t.fromMethod, t.amount);
      if (counts(t.toMethod, t.date)) add(tIn, t.toMethod, t.amount);
      if (!t.date.isBefore(monthStart)) {
        add(monthOut, t.fromMethod, t.amount);
        add(monthIn, t.toMethod, t.amount);
      }
    }

    final used = {
      ...openings.keys,
      ...income.keys,
      ...expense.keys,
      ...tIn.keys,
      ...tOut.keys,
    };
    if (used.isEmpty) used.addAll(defaultWalletMethods);

    final known = allWallets.map((w) => w.method).toList();
    final ordered = used.toList()
      ..sort((a, b) {
        final ia = known.indexOf(a), ib = known.indexOf(b);
        return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
      });

    return [
      for (final m in ordered)
        WalletBalance(
          info: walletInfo(m),
          opening: openings[m] ?? 0,
          income: income[m] ?? 0,
          expense: expense[m] ?? 0,
          transferIn: tIn[m] ?? 0,
          transferOut: tOut[m] ?? 0,
          monthIn: monthIn[m] ?? 0,
          monthOut: monthOut[m] ?? 0,
          since: startOf(m),
        ),
    ];
  }
}
