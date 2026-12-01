import 'package:finance_manager_app/app/app.dart';
import 'package:finance_manager_app/app/providers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Everything that must happen before the first frame.
///
/// Later this is where UidService, get_it registrations (core/di) and
/// global error handlers get initialised.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // await AnalyticsService.instance.initialize();

  runApp(MultiProvider(providers: appProviders(), child: const MainApp()));
}
