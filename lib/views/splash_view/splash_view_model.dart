import 'package:finance_manager_app/services/pro/pro_service.dart';
import 'package:finance_manager_app/services/reminder_helper.dart';

import 'package:finance_manager_app/services/uid_service.dart';
import 'package:finance_manager_app/views/main_view/main_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_navigation/get_navigation.dart';

class SplashViewModel {
  static Future<void> initApp(BuildContext context) async {
    // Run everything in parallel
    await Future.wait([
      _initEnv(),
      _initUid(),
      _initReminder(),
      _checkSubscription(),
    ]);
    Get.offAll(() => const MainView());
    // Open the screen for a notification tapped while the app was closed
    ReminderHelper.handleLaunchNotification();
  }

  static Future<void> _initEnv() async {
    await dotenv.load(fileName: '.env');
  }

  static Future<void> _initUid() async {
    await UidService.instance.initialize();
  }

  static Future<void> _initReminder() async {
    try {
      await ReminderHelper.initializeReminderNoti();
    } catch (_) {}
  }

  /// Everyone reaches the app; this only decides if Premium is unlocked.
  static Future<void> _checkSubscription() async {
    try {
      await ProService.instance.refreshFromServer();
    } catch (_) {}
  }
}
