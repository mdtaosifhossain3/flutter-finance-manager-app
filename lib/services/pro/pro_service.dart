import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:finance_manager_app/services/auto_sync/auto_sync_service.dart';
import 'package:finance_manager_app/services/bkash/bkash_subscription_service.dart';
import 'package:finance_manager_app/services/reminder_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum ProStatus {
  subscribed,

  /// bKash opened but the first charge hasn't gone through, for example an
  /// empty balance. BDApps also reports this after simply opening the bKash
  /// page, so nothing has been paid and Premium stays locked.
  chargingPending,
  notSubscribed,
  demoAccount,
  error,
}

/// What the status check found when the user came back from bKash.
enum PurchaseCheck {
  nothingPending,
  activated,
  chargingPending,
  notActivated,
  noConnection,
}

enum UnsubscribeResult { success, notSubscribed, noInternet, noNumber, failed }

/// Single source of truth for Premium access.
///
/// There is no login: the app is free for everyone, and a saved phone number
/// is only used to ask BDApps whether that number has an active subscription.
/// The last known answer is cached so Premium keeps working offline.
class ProService {
  ProService._();

  static final ProService instance = ProService._();

  // ── BDApps ──────────────────────────────────────────────────────────────
  static const String _apiHost = 'fluttbizitsolutions.com';
  static const String _statusApiUrl =
      'https://$_apiHost/api/bdapps_get_status.php';
  static const String _unsubscribeApiUrl =
      'https://$_apiHost/api/unsubcribe.php';
  static const String _applicationId = 'APP_140124';
  static const String _password = 'a2e48f4c4513432d2ba1219fc68b9074';

  /// Demo account for app-store reviewers / testers. Skips the BDApps calls
  /// and unlocks Premium after entering [testOtp].
  static const String testNumber = '01124681357';
  static const String testOtp = '739251';

  // ── Saved state ─────────────────────────────────────────────────────────
  static const String _kSubscribed = 'IS_SUBSCRIBED';
  static const String _kNumber = 'MOBILE_NUMBER';
  static const String _kLegacyNumber = 'USER_PHONE';
  static const String _kPendingSince = 'PRO_PURCHASE_PENDING_SINCE';

  /// How long after opening bKash we keep re-checking on app resume. A later
  /// payment is still picked up by the check on the next app start.
  static const Duration _pendingWindow = Duration(minutes: 30);

  // ── Replaceable in tests ────────────────────────────────────────────────
  @visibleForTesting
  http.Client? httpClient;

  @visibleForTesting
  Future<bool> Function() internetCheck = _lookupApiHost;

  @visibleForTesting
  Future<bool> Function(String msisdn) paymentLauncher = _launchBkash;

  /// Stops what keeps running without the user opening a Premium screen.
  @visibleForTesting
  Future<void> Function() freeTierEffects = _stopBackgroundProFeatures;

  // ── Access state ────────────────────────────────────────────────────────
  final ValueNotifier<bool> _isPro = ValueNotifier(false);

  bool get isPro => _isPro.value;
  ValueListenable<bool> get isProListenable => _isPro;

  /// Loads the cached answer. Call before reading [isPro].
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _isPro.value = prefs.getBool(_kSubscribed) ?? false;
  }

  /// Splash check: asks BDApps about the saved number, if there is one.
  ///
  /// With no internet the cached answer stays, so the app opens offline.
  Future<void> refreshFromServer({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    await load();
    final number = await _savedNumber();
    if (number == null) {
      if (isPro) await _setFree();
      return;
    }
    if (number == testNumber) return;

    switch (await _fetchStatus(number, timeout)) {
      case ProStatus.subscribed:
        await _activate(number);
      case ProStatus.chargingPending:
      case ProStatus.notSubscribed:
        if (isPro) await _setFree();
      case ProStatus.demoAccount:
      case ProStatus.error:
        break;
    }
  }

  Future<bool> hasInternet() => internetCheck();

  // ── Validation ──────────────────────────────────────────────────────────

  /// Returns null if valid, or a translated error string otherwise.
  static String? validateNumber(String? value) {
    if (value == null || value.isEmpty) return 'please_enter_number'.tr;
    final clean = value.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.length != 11) return 'number_must_be_11_digits'.tr;
    if (!clean.startsWith('01')) return 'enter_valid_bd_number'.tr;
    return null;
  }

  // ── Popup flow ──────────────────────────────────────────────────────────

  /// Checks a number typed in the popup. An active subscription unlocks
  /// Premium right away.
  Future<ProStatus> checkNumber(String raw) async {
    final msisdn = BkashSubscriptionService.normalizeMsisdn(raw);
    if (msisdn == testNumber) return ProStatus.demoAccount;

    final status = await _fetchStatus(msisdn, const Duration(seconds: 15));
    if (status == ProStatus.subscribed) {
      await _activate(msisdn);
    } else if (status == ProStatus.chargingPending) {
      // Kept so the app start check unlocks it once the charge goes through.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kNumber, msisdn);
    }
    return status;
  }

  /// Unlocks the demo account if [otp] matches.
  Future<bool> activateDemo(String otp) async {
    if (otp.trim() != testOtp) return false;
    await _activate(testNumber);
    return true;
  }

  /// Opens bKash and remembers the number, so the purchase is recognised
  /// when the user comes back. False if bKash could not be opened.
  Future<bool> startPurchase(String raw) async {
    final msisdn = BkashSubscriptionService.normalizeMsisdn(raw);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNumber, msisdn);
    await prefs.setInt(_kPendingSince, DateTime.now().millisecondsSinceEpoch);

    final launched = await paymentLauncher(msisdn);
    if (!launched) await prefs.remove(_kPendingSince);
    return launched;
  }

  /// True if the user recently went to bKash and Premium isn't on yet.
  Future<bool> hasPendingPurchase() async {
    if (isPro) return false;
    final prefs = await SharedPreferences.getInstance();
    final since = prefs.getInt(_kPendingSince);
    if (since == null) return false;
    final age = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(since),
    );
    if (age > _pendingWindow) {
      await prefs.remove(_kPendingSince);
      return false;
    }
    return true;
  }

  /// Asks BDApps about the number the user just took to bKash. BDApps can take
  /// a moment to show a fresh payment, so "not subscribed" is tried again
  /// before it is believed. With no connection the purchase stays pending.
  Future<PurchaseCheck> confirmPurchaseOnReturn({
    bool ignoreWindow = false,
    int attempts = 3,
    Duration retryDelay = const Duration(seconds: 2),
  }) async {
    if (isPro) return PurchaseCheck.nothingPending;
    if (!ignoreWindow && !await hasPendingPurchase()) {
      return PurchaseCheck.nothingPending;
    }
    final number = await _savedNumber();
    if (number == null) return PurchaseCheck.nothingPending;

    var last = ProStatus.notSubscribed;
    for (var i = 0; i < attempts; i++) {
      if (i > 0) await Future<void>.delayed(retryDelay);
      last = await _fetchStatus(number, const Duration(seconds: 10));
      if (last == ProStatus.error) return PurchaseCheck.noConnection;
      if (last == ProStatus.subscribed) {
        await _activate(number);
        return PurchaseCheck.activated;
      }
    }
    await _clearPendingPurchase();
    return last == ProStatus.chargingPending
        ? PurchaseCheck.chargingPending
        : PurchaseCheck.notActivated;
  }

  Future<void> _clearPendingPurchase() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPendingSince);
  }

  // ── Unsubscribe ─────────────────────────────────────────────────────────

  /// Cancels the subscription. Needs internet: while offline Premium stays
  /// as it is, because BDApps would keep charging otherwise.
  ///
  /// The user's data is kept; only Premium access ends.
  Future<UnsubscribeResult> unsubscribe() async {
    final number = await _savedNumber();
    if (number == null) return UnsubscribeResult.noNumber;

    // Demo account isn't a real BDApps subscriber → skip the API.
    if (number == testNumber) {
      await _endSubscription();
      return UnsubscribeResult.success;
    }

    if (!await internetCheck()) return UnsubscribeResult.noInternet;

    final client = httpClient ?? http.Client();
    try {
      final response = await client
          .post(
            Uri.parse(_unsubscribeApiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'applicationId': _applicationId,
              'password': _password,
              'version': '1.0',
              'action': 0,
              'subscriberId': 'tel:88$number',
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) return UnsubscribeResult.failed;

      final body = jsonDecode(response.body);
      final code =
          (body['statusCode'] ?? body['bdappsResponse']?['statusCode'] ?? '')
              .toString()
              .trim();

      if (code == 'E1356' || code == 'E1325') {
        await _endSubscription();
        return UnsubscribeResult.notSubscribed;
      }
      if (code.startsWith('E')) return UnsubscribeResult.failed;

      await _endSubscription();
      return UnsubscribeResult.success;
    } on SocketException {
      return UnsubscribeResult.noInternet;
    } on TimeoutException {
      return UnsubscribeResult.noInternet;
    } on http.ClientException {
      return UnsubscribeResult.noInternet;
    } catch (e) {
      debugPrint('unsubscribe error: $e');
      return UnsubscribeResult.failed;
    } finally {
      if (httpClient == null) client.close();
    }
  }

  // ── Internals ───────────────────────────────────────────────────────────

  /// Calls the BDApps get-status API for [msisdn].
  Future<ProStatus> _fetchStatus(String msisdn, Duration timeout) async {
    final client = httpClient ?? http.Client();
    try {
      final response = await client
          .post(
            Uri.parse(_statusApiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'applicationId': _applicationId,
              'password': _password,
              // subscriberId must be in tel:880XXXXXXXXX format
              'subscriberId': 'tel:88$msisdn',
            }),
          )
          .timeout(timeout);

      if (response.statusCode != 200) return ProStatus.error;

      // Response shape: { "httpCode": 200, "bdappsResponse": { "statusCode": "S1000", ... } }
      final json = jsonDecode(response.body);
      final bdappsResponse = json['bdappsResponse'];
      final statusCode = (bdappsResponse?['statusCode'] ?? '')
          .toString()
          .trim();
      final subscriptionStatus = (bdappsResponse?['subscriptionStatus'] ?? '')
          .toString()
          .trim();

      // No answer from BDApps is not the same as "not subscribed": a paying
      // user must not lose Premium because the server had a bad moment.
      if (statusCode.isEmpty) return ProStatus.error;

      debugPrint('BDApps status: $statusCode / $subscriptionStatus');

      if (statusCode != 'S1000') return ProStatus.notSubscribed;
      return switch (subscriptionStatus.toUpperCase()) {
        'REGISTERED' => ProStatus.subscribed,
        'INITIAL CHARGING PENDING' => ProStatus.chargingPending,
        _ => ProStatus.notSubscribed,
      };
    } catch (e) {
      debugPrint('BDApps status check error: $e');
      return ProStatus.error;
    } finally {
      if (httpClient == null) client.close();
    }
  }

  Future<String?> _savedNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final number = prefs.getString(_kNumber) ?? prefs.getString(_kLegacyNumber);
    if (number == null || number.isEmpty) return null;
    return BkashSubscriptionService.normalizeMsisdn(number);
  }

  Future<void> _activate(String msisdn) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNumber, msisdn);
    await prefs.setBool(_kSubscribed, true);
    await prefs.remove(_kPendingSince);
    _isPro.value = true;
  }

  Future<void> _setFree() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSubscribed, false);
    _isPro.value = false;
    await freeTierEffects();
  }

  /// The number goes too: otherwise the next app start could see a lagging
  /// "registered" answer from BDApps and turn Premium back on.
  Future<void> _endSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kNumber);
    await prefs.remove(_kLegacyNumber);
    await prefs.remove(_kPendingSince);
    await _setFree();
  }

  static Future<bool> _lookupApiHost() async {
    try {
      final result = await InternetAddress.lookup(
        _apiHost,
      ).timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _launchBkash(String msisdn) =>
      BkashSubscriptionService.launchSubscription(msisdn: msisdn);

  static Future<void> _stopBackgroundProFeatures() async {
    try {
      await AutoSyncService.setEnabled(false);
      await ReminderHelper.cancelProNotifications();
    } catch (e) {
      debugPrint('Could not stop Premium background features: $e');
    }
  }
}
