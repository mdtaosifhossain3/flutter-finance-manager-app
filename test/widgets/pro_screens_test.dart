import 'package:finance_manager_app/config/routes/routes_name.dart';
import 'package:finance_manager_app/config/translator/app_translator.dart';
import 'package:finance_manager_app/services/pro/pro_service.dart';
import 'package:finance_manager_app/views/proView/pro_features.dart';
import 'package:finance_manager_app/views/proView/pro_upgrade_dialog.dart';
import 'package:finance_manager_app/views/settingView/pages/features_view.dart';
import 'package:finance_manager_app/views/settingView/pages/unsubscirbe_view.dart';
import 'package:finance_manager_app/views/settingView/setting_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _locales = [Locale('en', 'US'), Locale('bn', 'BD')];

Widget _app(Widget home, Locale locale) => GetMaterialApp(
  translations: AppTranslations(),
  locale: locale,
  fallbackLocale: const Locale('en', 'US'),
  // The badge loops forever otherwise, and pumpAndSettle would never finish.
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  ),
  home: home,
);

Future<void> _setPro(WidgetTester tester, bool isPro) async {
  await tester.runAsync(() async {
    SharedPreferences.setMockInitialValues({'IS_SUBSCRIBED': isPro});
    await ProService.instance.load();
  });
}

void main() {
  test('every new string exists in English and Bangla', () {
    final keys = AppTranslations().keys;
    const extra = [
      'premium',
      'get_premium',
      'app_features',
      'pro_popup_title',
      'pro_popup_amount',
      'pro_popup_period',
      'pro_popup_number',
      'pro_continue',
      'delete_data',
      'delete_data_title',
      'delete_data_message',
      'delete_data_pro_note',
      'delete_data_done',
      'delete_data_failed',
      'pro_pay_bkash',
      'pro_charge_pending',
      'pro_checking',
      'pro_see_features',
      'pro_ok',
      'pro_already_title',
      'pro_turn_on_internet',
      'pro_payment_open_failed',
      'pro_payment_processing',
      'pro_payment_failed',
      'pro_activated',
      'pro_unsubscribe_failed',
      'pro_no_number',
      'features_free',
      'features_premium',
      'features_is_active',
      'features_upgrade_desc',
      'feature_manual_desc',
      'feature_home_desc',
      'feature_report_desc',
      'feature_csv_desc',
      'feature_theme_desc',
    ];
    for (final map in keys.values) {
      for (final key in [
        ...extra,
        for (final f in proFeatures) ...[f.titleKey, f.descKey],
      ]) {
        expect(map.containsKey(key), isTrue, reason: 'missing $key');
      }
    }
  });

  testWidgets('the popup badge animates unless the phone asks for less', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(home: const Scaffold(body: AnimatedPremiumBadge())),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(_app(const AnimatedPremiumBadge(), _locales.first));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('tapping the number field lights it up', (tester) async {
    await _setPro(tester, false);
    await tester.pumpWidget(_app(const ProUpgradeDialog(), _locales.first));
    await tester.pumpAndSettle();

    BoxDecoration box() =>
        tester
                .widget<AnimatedContainer>(
                  find.byKey(const ValueKey('pro-number-field')),
                )
                .decoration!
            as BoxDecoration;

    expect(box().boxShadow, isEmpty);
    expect((box().border! as Border).top.width, 1);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    expect(box().boxShadow, isNotEmpty);
    expect((box().border! as Border).top.width, 2);
  });

  testWidgets('typing clears the error', (tester) async {
    await _setPro(tester, false);
    await tester.pumpWidget(_app(const ProUpgradeDialog(), _locales.first));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('please_enter_number'.tr), findsOneWidget);

    await tester.enterText(find.byType(TextField), '0');
    await tester.pumpAndSettle();
    expect(find.text('please_enter_number'.tr), findsNothing);
  });

  group('See all features', () {
    Future<void> pumpApp(WidgetTester tester) async {
      await _setPro(tester, false);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: _locales.first,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          getPages: [
            GetPage(
              name: RoutesName.featuresView,
              page: () => const FeaturesView(),
            ),
          ],
          home: Scaffold(
            body: TextButton(
              onPressed: ProGate.showUpgrade,
              child: const Text('open popup'),
            ),
          ),
        ),
      );
    }

    Future<void> tapSeeFeatures(WidgetTester tester) async {
      await tester.tap(find.text('pro_see_features'.tr));
      await tester.pumpAndSettle();
    }

    testWidgets('closes the popup and opens the Features page', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('open popup'));
      await tester.pumpAndSettle();

      await tapSeeFeatures(tester);

      expect(find.byType(ProUpgradeDialog), findsNothing);
      expect(find.byType(FeaturesView), findsOneWidget);
      expect(Get.currentRoute, RoutesName.featuresView);
    });

    testWidgets('from the Features page it does not open a second one', (
      tester,
    ) async {
      await pumpApp(tester);
      Get.toNamed(RoutesName.featuresView);
      await tester.pumpAndSettle();

      await tester.tap(find.text('pro_continue'.tr));
      await tester.pumpAndSettle();
      expect(find.byType(ProUpgradeDialog), findsOneWidget);

      await tapSeeFeatures(tester);

      expect(find.byType(ProUpgradeDialog), findsNothing);
      expect(find.byType(FeaturesView, skipOffstage: false), findsOneWidget);
    });
  });

  test('the Pro sheet keeps its features; SMS import sits in the add menu', () {
    final sheet = proFeatures.where((f) => f.inProSheet);
    expect(sheet.length, 14);
    expect(sheet.map((f) => f.titleKey), isNot(contains('sms_import')));
    expect(proFeatures.map((f) => f.titleKey), contains('sms_import'));
    expect(sheet.map((f) => f.titleKey), isNot(contains('export_csv')));
    expect(proFeatures.map((f) => f.titleKey), contains('export_csv'));
  });

  for (final locale in _locales) {
    group('${locale.languageCode}:', () {
      for (final isPro in [false, true]) {
        final who = isPro ? 'Premium' : 'free';

        testWidgets('Features page fits a small phone for $who users', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await _setPro(tester, isPro);

          await tester.pumpWidget(_app(const FeaturesView(), locale));
          await tester.pumpAndSettle();

          await tester.drag(find.byType(ListView), const Offset(0, -900));
          await tester.pumpAndSettle();
          expect(find.byType(ProBadge), isPro ? findsNothing : findsWidgets);

          await tester.drag(find.byType(ListView), const Offset(0, -3000));
          await tester.pumpAndSettle();
        });
      }

      testWidgets('the popup fits a small phone with an error showing', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await _setPro(tester, false);

        await tester.pumpWidget(_app(const ProUpgradeDialog(), locale));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(find.text('please_enter_number'.tr), findsOneWidget);
      });

      Future<void> scrollTo(WidgetTester tester, Finder finder) =>
          tester.scrollUntilVisible(
            finder,
            200,
            scrollable: find.byType(Scrollable).first,
          );

      testWidgets('Unsubscribe always shows; only subscribers can tap it', (
        tester,
      ) async {
        await _setPro(tester, false);
        await tester.pumpWidget(_app(const SettingsPage(), locale));
        await tester.pumpAndSettle();
        expect(find.text('app_features'.tr), findsOneWidget);
        expect(find.text('get_premium'.tr), findsOneWidget);

        final row = find.text('unsubscribe'.tr);
        await scrollTo(tester, row);
        expect(row, findsOneWidget);
        final dimmed = find.ancestor(of: row, matching: find.byType(Opacity));
        expect(tester.widget<Opacity>(dimmed).opacity, lessThan(1));

        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byType(UnsubscirbeView), findsNothing);

        // Flips live, without leaving the screen.
        await _setPro(tester, true);
        await tester.pumpAndSettle();
        expect(find.text('get_premium'.tr), findsNothing);
        expect(
          find.ancestor(of: row, matching: find.byType(Opacity)),
          findsNothing,
        );
      });

      for (final isPro in [false, true]) {
        testWidgets('Delete data asks first (Premium: $isPro)', (tester) async {
          await _setPro(tester, isPro);
          await tester.pumpWidget(_app(const SettingsPage(), locale));
          await tester.pumpAndSettle();

          final row = find.text('delete_data'.tr);
          await scrollTo(tester, row);
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.tap(row);
          await tester.pumpAndSettle();

          expect(find.text('delete_data_title'.tr), findsOneWidget);
          expect(
            find.textContaining('delete_data_pro_note'.tr),
            isPro ? findsOneWidget : findsNothing,
          );

          await tester.tap(find.text('cancel'.tr));
          await tester.pumpAndSettle();
          expect(find.text('delete_data_title'.tr), findsNothing);
        });
      }
    });
  }

  testWidgets('offline unsubscribe stays on the screen and keeps Premium', (
    tester,
  ) async {
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'IS_SUBSCRIBED': true,
        'MOBILE_NUMBER': '01712345678',
      });
      await ProService.instance.load();
    });
    ProService.instance.internetCheck = () async => false;

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => const UnsubscirbeView().unsubscribe(context),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('pro_turn_on_internet'.tr), findsOneWidget);
    expect(find.text('go'), findsOneWidget);
    expect(ProService.instance.isPro, isTrue);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
