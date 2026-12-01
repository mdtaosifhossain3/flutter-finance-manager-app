import 'package:finance_manager_app/app/routes/routes_name.dart';
import 'package:finance_manager_app/models/given_taken_model/contact_lend_model.dart';
import 'package:finance_manager_app/models/given_taken_model/lend_transaction_model.dart';
import 'package:finance_manager_app/views/budget_view/pages/add_budget_view.dart';
import 'package:finance_manager_app/views/category_view/category_view.dart';
import 'package:finance_manager_app/views/category_view/pages/transaction_form_view.dart';
import 'package:finance_manager_app/views/home_view/home_view.dart';
import 'package:finance_manager_app/views/main_view/main_view.dart';
import 'package:finance_manager_app/views/note_view/notes_view.dart';
import 'package:finance_manager_app/views/notification_view/notification_view.dart';
import 'package:finance_manager_app/views/reminder_view/reminder_view.dart';
import 'package:finance_manager_app/views/report_view/report_view.dart';
import 'package:finance_manager_app/views/savings_view/savings_view.dart';
import 'package:finance_manager_app/views/setting_view/pages/features_view.dart';
import 'package:finance_manager_app/views/setting_view/setting_view.dart';
import 'package:finance_manager_app/views/splash_view/splash_view.dart';
import 'package:finance_manager_app/views/given_taken_view/given_taken_view.dart';
import 'package:finance_manager_app/views/given_taken_view/pages/add_edit_person_view.dart';
import 'package:finance_manager_app/views/given_taken_view/pages/person_details_view.dart';
import 'package:finance_manager_app/views/given_taken_view/pages/add_edit_transaction_view.dart';
import 'package:finance_manager_app/views/insights_view/insights_view.dart';
import 'package:finance_manager_app/views/zakat_view/zakat_view.dart';
import 'package:finance_manager_app/views/festival_view/festival_planner_view.dart';
import 'package:finance_manager_app/views/bazar_view/bazar_list_view.dart';
import 'package:finance_manager_app/views/wallet_view/wallet_view.dart';
import 'package:finance_manager_app/views/recurring_view/recurring_view.dart';
import 'package:finance_manager_app/views/auto_sync_view/auto_sync_view.dart';
import 'package:finance_manager_app/views/receipt_view/receipt_scan_view.dart';
import 'package:finance_manager_app/views/sms_import_view/sms_import_view.dart';
import 'package:get/get.dart';

import '../../views/budget_view/budget_view.dart';
import '../../views/report_view/pages/expenses_view.dart';

class Routes {
  static var views = [
    GetPage(
      name: RoutesName.splashView,
      page: () => const SplashView(),
      transition: Transition.rightToLeft,
    ),

    GetPage(
      name: RoutesName.mainView,
      page: () => MainView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.homeView,
      page: () => HomeView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.notificationView,
      page: () => NotificationCenterPage(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.reportView,
      page: () => ReportView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.expenseView,
      page: () => ExpensesView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.categoryView,
      page: () => CategoryView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.transactionView,
      page: () => TransactionFormPage(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.budgetView,
      page: () => BudgetView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.addBudgetView,
      page: () => AddBudgetView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.settingView,
      page: () => SettingsPage(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.featuresView,
      page: () => const FeaturesView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.givenTakenView,
      page: () => const GivenTakenView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.addEditPersonView,
      page: () => const AddEditPersonView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.personDetailsView,
      page: () => PersonDetailsView(contact: Get.arguments as ContactLend),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.addEditTransactionView,
      page: () {
        final args = Get.arguments as Map<String, dynamic>;
        return AddEditTransactionView(
          contactId: args['contactId'] as int,
          transaction: args['transaction'] as LendTransaction?,
        );
      },
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.reminderView,
      page: () => ReminderView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.savingsView,
      page: () => SavingsView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.noteView,
      page: () => NotesView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.insightsView,
      page: () => const InsightsView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.zakatView,
      page: () => const ZakatView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.festivalPlannerView,
      page: () => const FestivalPlannerView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.bazarListView,
      page: () => const BazarListView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.walletView,
      page: () => const WalletView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.recurringView,
      page: () => const RecurringView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.smsImportView,
      page: () => const SmsImportView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.receiptScanView,
      page: () => const ReceiptScanView(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: RoutesName.autoSyncView,
      page: () => const AutoSyncView(),
      transition: Transition.rightToLeft,
    ),
  ];
}
