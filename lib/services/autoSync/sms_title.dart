import 'package:finance_manager_app/utils/helper_functions.dart';
import 'package:get/get.dart';

/// Short word for what happened, by the parser's title key.
const _actionKeys = {
  'sms_received_from': 'mb_received',
  'sms_sent_to': 'mb_sent',
  'sms_payment_to': 'mb_payment',
  'sms_recharge': 'sms_recharge',
  'sms_bill': 'sms_bill',
  'sms_cash_out': 'sms_cash_out',
  'sms_cash_in': 'sms_cash_in',
  'sms_atm': 'sms_atm',
  'sms_add_money': 'sms_add_money',
  'sms_debit': 'sms_debit',
};

/// Wallet name: bKash, Nagad, Bank…
String smsWalletName(String wallet) =>
    wallet == 'bankTransfer' || wallet == 'debitCard'
    ? 'auto_sync_bank'.tr
    : wallet.tr;

/// "bKash (Rahim): ৳500 (Received)". [name] is the phone-book name of
/// [party]; without either it is "bKash: ৳100 (Mobile recharge)".
String smsTitle({
  required String wallet,
  required String titleKey,
  required int amount,
  String? party,
  String? name,
}) {
  final who = name ?? party;
  final action = (_actionKeys[titleKey] ?? titleKey).tr;
  final taka = '৳${HelperFunctions.convertToBanglaDigits('$amount')}';
  final head = who == null
      ? smsWalletName(wallet)
      : '${smsWalletName(wallet)} ($who)';
  return '$head: $taka ($action)';
}
