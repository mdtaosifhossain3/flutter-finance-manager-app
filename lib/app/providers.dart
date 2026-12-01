import 'package:finance_manager_app/config/db/local/category_db/add_transaction_db_helper.dart';
import 'package:finance_manager_app/providers/ai_provider/ai_provider.dart';
import 'package:finance_manager_app/providers/bazar_provider/bazar_provider.dart';
import 'package:finance_manager_app/providers/budget/budget_provider.dart';
import 'package:finance_manager_app/providers/category/category_item_provider.dart';
import 'package:finance_manager_app/providers/category/category_provider.dart';
import 'package:finance_manager_app/providers/category/transaction_provider.dart';
import 'package:finance_manager_app/providers/given_taken_provider/given_taken_provider.dart';
import 'package:finance_manager_app/providers/home_provider/home_provider.dart';
import 'package:finance_manager_app/providers/language_provider/language_translator_provider.dart';
import 'package:finance_manager_app/providers/notes_provider/notes_provider.dart';
import 'package:finance_manager_app/providers/notification_provider.dart';
import 'package:finance_manager_app/providers/recurring_provider/recurring_provider.dart';
import 'package:finance_manager_app/providers/reminder_provider/reminder_provider.dart';
import 'package:finance_manager_app/providers/report_provider/report_provider.dart';
import 'package:finance_manager_app/providers/savings_provider/savings_provider.dart';
import 'package:finance_manager_app/providers/speech_provider/speech_provider.dart';
import 'package:finance_manager_app/providers/theme_provider.dart';
import 'package:finance_manager_app/providers/wallet_provider/wallet_provider.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

/// Every app-wide ChangeNotifier, in one list for [MultiProvider].
///
/// Only controllers/providers belong here. Services and repositories will
/// move to get_it (core/di/injection.dart) later.
List<SingleChildWidget> appProviders() => [
  ChangeNotifierProvider(create: (_) => LanguageTranslatorProvider()),
  ChangeNotifierProvider(
    create: (_) => AddExpenseProvider(
      addTransactionDbHelper: AddTransactionDbHelper.getInstance,
    ),
  ),

  ChangeNotifierProxyProvider<AddExpenseProvider, HomeViewProvider>(
    lazy: true,
    create: (context) => HomeViewProvider(
      transactionProvider: context.read<AddExpenseProvider>(),
    ),
    update: (context, txProvider, previous) {
      previous!.transactionProvider = txProvider; // <- update dependency
      return previous; // <- return the SAME instance
    },
  ),
  ChangeNotifierProxyProvider<AddExpenseProvider, CategoryItemProvider>(
    lazy: true,
    create: (context) => CategoryItemProvider(
      transactionProvider: context.read<AddExpenseProvider>(),
    ),
    update: (context, txProvider, previous) =>
        CategoryItemProvider(transactionProvider: txProvider),
  ),
  ChangeNotifierProxyProvider<AddExpenseProvider, ReportProvider>(
    lazy: true,
    create: (context) => ReportProvider(
      transactionProvider: context.read<AddExpenseProvider>(),
    ),
    update: (context, txProvider, previous) {
      previous!.transactionProvider = txProvider; // <- update dependency
      return previous; // <- return the SAME instance
    },
  ),
  ChangeNotifierProvider(create: (_) => ThemeProvider()),
  ChangeNotifierProvider(create: (_) => CategoryProvider()),
  ChangeNotifierProvider(create: (_) => ReminderProvider()),
  ChangeNotifierProvider(create: (_) => SavingsProvider()),
  ChangeNotifierProxyProvider<AddExpenseProvider, BudgetProvider>(
    lazy: true,
    create: (context) => BudgetProvider(
      transactionProvider: context.read<AddExpenseProvider>(),
    ),
    update: (_, txProvider, budgetProvider) {
      if (budgetProvider == null) {
        return BudgetProvider(transactionProvider: txProvider);
      }
      return budgetProvider;
    },
  ),
  ChangeNotifierProvider(create: (_) => AiProvider()),
  ChangeNotifierProvider(create: (_) => SpeechProvider()),
  ChangeNotifierProvider(create: (_) => GivenTakenProvider()),
  ChangeNotifierProvider(create: (_) => NotesProvider()),
  ChangeNotifierProvider(create: (_) => BazarProvider()),
  ChangeNotifierProvider(create: (_) => NotificationProvider()),
  ChangeNotifierProvider(create: (_) => WalletProvider()),
  ChangeNotifierProvider(create: (_) => RecurringProvider()),
];
