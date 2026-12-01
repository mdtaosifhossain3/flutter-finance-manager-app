import 'package:finance_manager_app/app/l10n/app_translator.dart';
import 'package:finance_manager_app/app/routes/routes.dart';
import 'package:finance_manager_app/app/theme/app_theme.dart';
import 'package:finance_manager_app/providers/language_provider/language_translator_provider.dart';
import 'package:finance_manager_app/providers/theme_provider.dart';
import 'package:finance_manager_app/services/bkash/bkash_deep_link_handler.dart';
import 'package:finance_manager_app/views/splash_view/splash_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<LanguageTranslatorProvider, ThemeProvider>(
      builder: (context, provider, themeProvider, child) {
        return GetMaterialApp(
          title: 'Finance Manager',
          debugShowCheckedModeBanner: false,
          theme: AppThemes.getTheme(
            Brightness.light,
            provider.locale.languageCode,
          ),
          darkTheme: AppThemes.getTheme(
            Brightness.dark,
            provider.locale.languageCode,
          ),
          themeMode: themeProvider.themeMode, // system / light / dark
          getPages: Routes.views,
          translations: AppTranslations(),
          locale: provider.locale,
          fallbackLocale: const Locale('en', 'US'),
          home: _AppHome(),
        );
      },
    );
  }
}

/// Wrapper home widget that initialises deep link handling once
/// a valid [BuildContext] is available after the first frame.
class _AppHome extends StatefulWidget {
  const _AppHome();

  @override
  State<_AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<_AppHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      BkashDeepLinkHandler.instance.initialize(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SplashView();
  }
}
