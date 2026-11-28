import 'package:finance_manager_app/config/routes/routes_name.dart';
import 'package:finance_manager_app/services/csv_export_service.dart';
import 'package:finance_manager_app/views/aiVIew/add_with_ai.dart';
import 'package:finance_manager_app/views/smsImportView/sms_import_view.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';

/// One Premium feature. [open] goes straight to its screen, so callers must
/// wrap it in `ProGate.run`.
class ProFeature {
  /// An [IconData] or a [FaIconData].
  final Object icon;
  final String titleKey;
  final String descKey;
  final Color color;
  final VoidCallback open;

  /// SMS import lives in the add menu and CSV export in Settings, rather than
  /// the Pro sheet.
  final bool inProSheet;

  const ProFeature({
    required this.icon,
    required this.titleKey,
    required this.descKey,
    required this.color,
    required this.open,
    this.inProSheet = true,
  });
}

/// Shown by the Pro sheet and the Features page.
final List<ProFeature> proFeatures = [
  ProFeature(
    icon: Icons.auto_awesome_rounded,
    titleKey: 'add_with_ai',
    descKey: 'feature_ai_desc',
    color: Colors.indigo,
    open: () => Get.to(() => const AddWithAiScreen()),
  ),
  ProFeature(
    icon: Icons.sms_outlined,
    titleKey: 'sms_import',
    descKey: 'feature_sms_desc',
    color: Colors.deepPurple,
    open: () => Get.to(() => const SmsImportView()),
    inProSheet: false,
  ),
  ProFeature(
    icon: FontAwesomeIcons.arrowsSpin,
    titleKey: 'auto_sync_short',
    descKey: 'feature_auto_sync_desc',
    color: const Color(0xFF0EA5E9),
    open: () => Get.toNamed(RoutesName.autoSyncView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.receipt,
    titleKey: 'receipt_short',
    descKey: 'feature_receipt_desc',
    color: Colors.blueGrey,
    open: () => Get.toNamed(RoutesName.receiptScanView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.handshake,
    titleKey: 'given_taken',
    descKey: 'feature_given_taken_desc',
    color: Colors.blue,
    open: () => Get.toNamed(RoutesName.givenTakenView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.wallet,
    titleKey: 'budget',
    descKey: 'feature_budget_desc',
    color: Colors.green,
    open: () => Get.toNamed(RoutesName.budgetView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.bell,
    titleKey: 'reminder',
    descKey: 'feature_reminder_desc',
    color: Colors.orange,
    open: () => Get.toNamed(RoutesName.reminderView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.piggyBank,
    titleKey: 'savings',
    descKey: 'feature_savings_desc',
    color: Colors.purple,
    open: () => Get.toNamed(RoutesName.savingsView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.noteSticky,
    titleKey: 'note',
    descKey: 'feature_note_desc',
    color: Colors.teal,
    open: () => Get.toNamed(RoutesName.noteView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.moneyBillTransfer,
    titleKey: 'wallets',
    descKey: 'feature_wallet_desc',
    color: const Color(0xFFE2136E),
    open: () => Get.toNamed(RoutesName.walletView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.arrowsRotate,
    titleKey: 'recurring_short',
    descKey: 'feature_recurring_desc',
    color: Colors.brown,
    open: () => Get.toNamed(RoutesName.recurringView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.chartLine,
    titleKey: 'insights',
    descKey: 'feature_insights_desc',
    color: Colors.deepOrange,
    open: () => Get.toNamed(RoutesName.insightsView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.basketShopping,
    titleKey: 'bazar_short',
    descKey: 'feature_bazar_desc',
    color: Colors.lightGreen,
    open: () => Get.toNamed(RoutesName.bazarListView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.gift,
    titleKey: 'festival_short',
    descKey: 'feature_festival_desc',
    color: Colors.pink,
    open: () => Get.toNamed(RoutesName.festivalPlannerView),
  ),
  ProFeature(
    icon: FontAwesomeIcons.mosque,
    titleKey: 'zakat_short',
    descKey: 'feature_zakat_desc',
    color: Colors.cyan,
    open: () => Get.toNamed(RoutesName.zakatView),
  ),
  ProFeature(
    icon: Icons.table_view_outlined,
    titleKey: 'export_csv',
    descKey: 'feature_csv_desc',
    color: Colors.green,
    open: CsvExportService.exportAllTransactions,
    inProSheet: false,
  ),
];
