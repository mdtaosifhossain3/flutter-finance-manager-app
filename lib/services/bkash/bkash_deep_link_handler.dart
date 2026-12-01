import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:finance_manager_app/services/analytics/analytics_service.dart';
import 'package:finance_manager_app/services/pro/pro_service.dart';
import 'package:finance_manager_app/views/pro_view/pro_upgrade_dialog.dart';
import 'package:flutter/material.dart';

/// Handles the deep link redirect from BDApps bKash subscription flow.
///
/// After the user completes/cancels bKash subscription in the browser,
/// BDApps redirects to [finzycash://bkash/callback?StatusCode=Sxxxx].
///
/// Any app can open this link, so its StatusCode never unlocks Premium by
/// itself: Premium only turns on after BDApps confirms the saved number.
class BkashDeepLinkHandler {
  static final BkashDeepLinkHandler _instance =
      BkashDeepLinkHandler._internal();
  factory BkashDeepLinkHandler() => _instance;
  BkashDeepLinkHandler._internal();

  static BkashDeepLinkHandler get instance => _instance;

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _subscription;

  bool _initialized = false;

  /// Initialize the handler. Call once from [main.dart] after app builds.
  Future<void> initialize(BuildContext context) async {
    if (_initialized) return;
    _initialized = true;

    // Handle cold-start link (app was not running when link tapped)
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleUri(initialUri);
      }
    } catch (_) {}

    // Handle warm/hot link (app already running in background)
    _subscription = _appLinks.uriLinkStream.listen(_handleUri);
  }

  /// Cancel stream subscription
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _initialized = false;
  }

  void _handleUri(Uri uri) {
    // Only handle our bKash callback
    if (uri.scheme != 'finzycash' ||
        uri.host != 'bkash' ||
        !uri.path.startsWith('/callback')) {
      return;
    }

    debugPrint('=== bKash Deep Link Received ===');
    _onCallback(uri.queryParameters['StatusCode'] ?? '');
  }

  Future<void> _onCallback(String statusCode) async {
    final result = await ProPurchaseReturn.confirm(
      ignoreWindow: true,
      reportedSuccess: statusCode == 'S1000',
    );
    if (result == PurchaseCheck.activated) {
      await AnalyticsService.instance.logLogin(method: 'bKash');
    }
  }
}
