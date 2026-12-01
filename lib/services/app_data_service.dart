import 'package:finance_manager_app/config/db/local/notification_db/notification_db_helper.dart';
import 'package:finance_manager_app/providers/bazar_provider/bazar_provider.dart';
import 'package:finance_manager_app/providers/budget/budget_provider.dart';
import 'package:finance_manager_app/providers/category/transaction_provider.dart';
import 'package:finance_manager_app/providers/given_taken_provider/given_taken_provider.dart';
import 'package:finance_manager_app/providers/notes_provider/notes_provider.dart';
import 'package:finance_manager_app/providers/recurring_provider/recurring_provider.dart';
import 'package:finance_manager_app/providers/reminder_provider/reminder_provider.dart';
import 'package:finance_manager_app/providers/savings_provider/savings_provider.dart';
import 'package:finance_manager_app/providers/wallet_provider/wallet_provider.dart';
import 'package:finance_manager_app/services/auto_sync/auto_sync_service.dart';
import 'package:finance_manager_app/services/home_widget_service.dart';
import 'package:finance_manager_app/services/reminder_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backs the "Delete data" button: returns the app to a fresh start.
///
/// The subscription and the app's settings (theme, language, notification
/// switches) are left alone. A user who paid must stay Premium after a reset.
class AppDataService {
  /// Saved values that are the user's data rather than a setting. Listing these
  /// instead of clearing everything is what keeps the subscription safe.
  static const List<String> _dataPrefPrefixes = [
    'parser_learned_words',
    'cash_out_rate_',
    'zakat_',
    'overspend_warned_',
  ];

  /// Deletes everything. Every step is tried even if an earlier one fails, so
  /// a failure leaves as little behind as possible; the first error is then
  /// rethrown for the caller to report.
  static Future<void> deleteAll(BuildContext context) async {
    // Read before the first await: the context may not outlive this call.
    final transactions = context.read<AddExpenseProvider>();
    final budgets = context.read<BudgetProvider>();
    final savings = context.read<SavingsProvider>();
    final givenTaken = context.read<GivenTakenProvider>();
    final notes = context.read<NotesProvider>();
    final reminders = context.read<ReminderProvider>();
    final bazar = context.read<BazarProvider>();
    final wallets = context.read<WalletProvider>();
    final recurring = context.read<RecurringProvider>();

    final steps = <Future<void> Function()>[
      // Notifications first: a deleted reminder must not still fire.
      ReminderHelper.cancelProNotifications,
      transactions.deleteFullTransaction,
      budgets.deleteFullBudget,
      savings.deleteFullSavings,
      givenTaken.deleteFullData,
      notes.clearAllNotes,
      reminders.deleteFullReminders,
      bazar.deleteFull,
      wallets.deleteFull,
      recurring.deleteFull,
      NotificationDbHelper().deleteFull,
      () async => AutoSyncService.remove([
        for (final item in await AutoSyncService.pending()) item.id,
      ]),
      clearDataPrefs,
      HomeWidgetService.refresh,
    ];

    Object? firstError;
    for (final step in steps) {
      try {
        await step();
      } catch (e) {
        debugPrint('Delete data step failed: $e');
        firstError ??= e;
      }
    }
    if (firstError != null) throw firstError;
  }

  @visibleForTesting
  static Future<void> clearDataPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (_dataPrefPrefixes.any(key.startsWith)) await prefs.remove(key);
    }
  }
}
