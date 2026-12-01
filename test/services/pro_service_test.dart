import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:finance_manager_app/services/app_data_service.dart';
import 'package:finance_manager_app/services/pro/pro_service.dart';
import 'package:finance_manager_app/services/uid_service.dart';
import 'package:finance_manager_app/views/pro_view/pro_upgrade_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _number = '01712345678';

http.Response _status(String code, [String? subscription]) => http.Response(
  jsonEncode({
    'httpCode': 200,
    'bdappsResponse': {'statusCode': code, 'subscriptionStatus': ?subscription},
  }),
  200,
);

final _registered = _status('S1000', 'REGISTERED');
final _unregistered = _status('S1000', 'UNREGISTERED');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pro = ProService.instance;
  late List<http.Request> calls;
  late int effects;
  late List<String> launched;

  void respondWith(http.Response Function(http.Request) handler) {
    pro.httpClient = MockClient((request) async {
      calls.add(request);
      return handler(request);
    });
  }

  Future<void> start(Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    await pro.load();
  }

  setUp(() async {
    calls = [];
    effects = 0;
    launched = [];
    pro.internetCheck = () async => true;
    pro.freeTierEffects = () async => effects++;
    pro.paymentLauncher = (msisdn) async {
      launched.add(msisdn);
      return true;
    };
    respondWith((_) => _registered);
    await start({});
  });

  group('splash check', () {
    test('a new user with no number stays free and calls nothing', () async {
      await pro.refreshFromServer();
      expect(pro.isPro, isFalse);
      expect(calls, isEmpty);
    });

    test('a registered number unlocks Premium', () async {
      await start({'MOBILE_NUMBER': _number});
      await pro.refreshFromServer();
      expect(pro.isPro, isTrue);
      expect(jsonDecode(calls.single.body)['subscriberId'], 'tel:88$_number');
    });

    for (final status in [
      'INITIAL CHARGING PENDING',
      'PENDING CHARGE',
      'TEMPORARY BLOCKED',
      '',
    ]) {
      test('"$status" does not unlock Premium', () async {
        await start({'MOBILE_NUMBER': _number});
        respondWith((_) => _status('S1000', status));
        await pro.refreshFromServer();
        expect(pro.isPro, isFalse);
      });

      test('"$status" removes Premium that was wrongly unlocked', () async {
        await start({'MOBILE_NUMBER': _number, 'IS_SUBSCRIBED': true});
        respondWith((_) => _status('S1000', status));
        await pro.refreshFromServer();
        expect(pro.isPro, isFalse);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('IS_SUBSCRIBED'), isFalse);
      });
    }

    test('unsubscribed outside the app loses Premium when online', () async {
      await start({'MOBILE_NUMBER': _number, 'IS_SUBSCRIBED': true});
      respondWith((_) => _unregistered);
      await pro.refreshFromServer();
      expect(pro.isPro, isFalse);
      expect(effects, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('IS_SUBSCRIBED'), isFalse);
    });

    test('offline keeps the cached Premium', () async {
      await start({'MOBILE_NUMBER': _number, 'IS_SUBSCRIBED': true});
      pro.httpClient = MockClient((_) async {
        throw const SocketException('offline');
      });
      await pro.refreshFromServer();
      expect(pro.isPro, isTrue);
      expect(effects, 0);
    });

    test('an empty or broken answer keeps the cached Premium', () async {
      await start({'MOBILE_NUMBER': _number, 'IS_SUBSCRIBED': true});
      for (final response in [
        http.Response('{"httpCode":500}', 200),
        http.Response('<html>bad gateway</html>', 200),
        http.Response('oops', 502),
      ]) {
        respondWith((_) => response);
        await pro.refreshFromServer();
        expect(pro.isPro, isTrue);
      }
    });

    test('the demo account never asks BDApps', () async {
      await start({
        'MOBILE_NUMBER': ProService.testNumber,
        'IS_SUBSCRIBED': true,
      });
      await pro.refreshFromServer();
      expect(pro.isPro, isTrue);
      expect(calls, isEmpty);
    });
  });

  group('purchase', () {
    test('an active number is unlocked without paying', () async {
      expect(await pro.checkNumber(_number), ProStatus.subscribed);
      expect(pro.isPro, isTrue);
      expect(launched, isEmpty);
    });

    Future<PurchaseCheck> comeBack() =>
        pro.confirmPurchaseOnReturn(retryDelay: Duration.zero);

    Future<void> goToBkash() async {
      respondWith((_) => _unregistered);
      expect(await pro.checkNumber(_number), ProStatus.notSubscribed);
      expect(await pro.startPurchase(_number), isTrue);
      expect(launched, [_number]);
      calls.clear();
    }

    test('coming back after paying turns Premium on once', () async {
      await goToBkash();
      respondWith((_) => _registered);
      expect(await comeBack(), PurchaseCheck.activated);
      expect(pro.isPro, isTrue);
      expect(await comeBack(), PurchaseCheck.nothingPending);
    });

    test('coming back calls the status API for that number', () async {
      await goToBkash();
      respondWith((_) => _registered);
      await comeBack();
      expect(jsonDecode(calls.single.body)['subscriberId'], 'tel:88$_number');
    });

    test('still unregistered is retried, then stays free', () async {
      await goToBkash();
      expect(await comeBack(), PurchaseCheck.notActivated);
      expect(calls, hasLength(3));
      expect(pro.isPro, isFalse);

      // Answered: the next return doesn't check or show anything again.
      calls.clear();
      expect(await comeBack(), PurchaseCheck.nothingPending);
      expect(calls, isEmpty);
    });

    test('a payment that shows up on a retry still unlocks', () async {
      await goToBkash();
      var call = 0;
      respondWith((_) => ++call == 1 ? _unregistered : _registered);
      expect(await comeBack(), PurchaseCheck.activated);
      expect(pro.isPro, isTrue);
    });

    test('coming back with the first charge pending stays free', () async {
      await goToBkash();
      respondWith((_) => _status('S1000', 'INITIAL CHARGING PENDING'));
      expect(await comeBack(), PurchaseCheck.chargingPending);
      expect(pro.isPro, isFalse);
      expect(await pro.hasPendingPurchase(), isFalse);
    });

    test('a pending charge that goes through during a retry unlocks', () async {
      await goToBkash();
      var call = 0;
      respondWith(
        (_) => ++call == 1
            ? _status('S1000', 'INITIAL CHARGING PENDING')
            : _registered,
      );
      expect(await comeBack(), PurchaseCheck.activated);
      expect(pro.isPro, isTrue);
    });

    test('no connection stays free but keeps the purchase pending', () async {
      await goToBkash();
      pro.httpClient = MockClient((_) async {
        throw const SocketException('offline');
      });
      expect(await comeBack(), PurchaseCheck.noConnection);
      expect(pro.isPro, isFalse);
      expect(await pro.hasPendingPurchase(), isTrue);

      respondWith((_) => _registered);
      expect(await comeBack(), PurchaseCheck.activated);
    });

    test('returning with no purchase in progress calls nothing', () async {
      await start({'MOBILE_NUMBER': _number});
      expect(await comeBack(), PurchaseCheck.nothingPending);
      expect(calls, isEmpty);
    });

    test('a purchase started long ago stops being checked', () async {
      final old = DateTime.now().subtract(const Duration(hours: 2));
      await start({
        'MOBILE_NUMBER': _number,
        'PRO_PURCHASE_PENDING_SINCE': old.millisecondsSinceEpoch,
      });
      expect(await comeBack(), PurchaseCheck.nothingPending);
      expect(calls, isEmpty);
    });

    test('bKash failing to open leaves nothing pending', () async {
      pro.paymentLauncher = (_) async => false;
      expect(await pro.startPurchase(_number), isFalse);
      expect(await comeBack(), PurchaseCheck.nothingPending);
      expect(calls, isEmpty);
    });

    test('typing a number with the first charge pending stays free', () async {
      respondWith((_) => _status('S1000', 'INITIAL CHARGING PENDING'));
      expect(await pro.checkNumber(_number), ProStatus.chargingPending);
      expect(pro.isPro, isFalse);
      expect(launched, isEmpty);

      // Unlocks by itself at the next app start once the charge goes through.
      respondWith((_) => _registered);
      await pro.refreshFromServer();
      expect(pro.isPro, isTrue);
    });

    test('the demo account needs the right code', () async {
      expect(
        await pro.checkNumber(ProService.testNumber),
        ProStatus.demoAccount,
      );
      expect(await pro.activateDemo('000000'), isFalse);
      expect(pro.isPro, isFalse);
      expect(await pro.activateDemo(ProService.testOtp), isTrue);
      expect(pro.isPro, isTrue);
    });
  });

  group('unsubscribe', () {
    Future<void> subscribed() =>
        start({'MOBILE_NUMBER': _number, 'IS_SUBSCRIBED': true});

    test('offline shows the internet message and keeps Premium', () async {
      await subscribed();
      pro.internetCheck = () async => false;
      expect(await pro.unsubscribe(), UnsubscribeResult.noInternet);
      expect(pro.isPro, isTrue);
      expect(calls, isEmpty);
    });

    test('connection lost during the call keeps Premium', () async {
      await subscribed();
      pro.httpClient = MockClient((_) async {
        throw http.ClientException('lost');
      });
      expect(await pro.unsubscribe(), UnsubscribeResult.noInternet);
      expect(pro.isPro, isTrue);
    });

    test('success ends Premium, forgets the number, keeps data', () async {
      await subscribed();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('USER_PHONE', _number);
      await prefs.setString('user_uid', _number);
      await prefs.setString('themeMode', 'dark');
      respondWith((_) => http.Response('{"statusCode":"S1000"}', 200));

      expect(await pro.unsubscribe(), UnsubscribeResult.success);

      expect(pro.isPro, isFalse);
      expect(effects, 1);
      expect(prefs.getString('MOBILE_NUMBER'), isNull);
      expect(prefs.getString('USER_PHONE'), isNull);
      // Rows are stored under this id; losing it would hide the user's data.
      expect(prefs.getString('user_uid'), _number);
      expect(prefs.getString('themeMode'), 'dark');

      // A lagging "registered" answer can't bring Premium back on restart.
      calls.clear();
      respondWith((_) => _registered);
      await pro.refreshFromServer();
      expect(pro.isPro, isFalse);
      expect(calls, isEmpty);
    });

    test('a success wrapped in bdappsResponse also ends Premium', () async {
      await subscribed();
      respondWith((_) => _status('S1000'));
      expect(await pro.unsubscribe(), UnsubscribeResult.success);
      expect(pro.isPro, isFalse);
    });

    test('already unsubscribed at BDApps ends Premium here too', () async {
      await subscribed();
      respondWith((_) => http.Response('{"statusCode":"E1356"}', 200));
      expect(await pro.unsubscribe(), UnsubscribeResult.notSubscribed);
      expect(pro.isPro, isFalse);
    });

    test(
      'a BDApps error keeps Premium: they are still being charged',
      () async {
        await subscribed();
        respondWith((_) => http.Response('{"statusCode":"E1601"}', 200));
        expect(await pro.unsubscribe(), UnsubscribeResult.failed);
        expect(pro.isPro, isTrue);

        respondWith((_) => http.Response('down', 500));
        expect(await pro.unsubscribe(), UnsubscribeResult.failed);
        expect(pro.isPro, isTrue);
      },
    );
  });

  group('delete data', () {
    test('clears saved user values but never the subscription', () async {
      await start({
        'IS_SUBSCRIBED': true,
        'MOBILE_NUMBER': _number,
        'USER_PHONE': _number,
        'user_uid': _number,
        'themeMode': 'dark',
        'languageCode': 'bn',
        'weeklySummary': false,
        'parser_learned_words': '{}',
        'cash_out_rate_bkash': 1.85,
        'zakat_cash': '5000',
        'overspend_warned_2026_11': true,
      });

      await AppDataService.clearDataPrefs();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {
        'IS_SUBSCRIBED',
        'MOBILE_NUMBER',
        'USER_PHONE',
        'user_uid',
        'themeMode',
        'languageCode',
        'weeklySummary',
      });

      await pro.refreshFromServer();
      expect(pro.isPro, isTrue);
    });
  });

  group('uid', () {
    test('a new install gets a local id instead of needing login', () async {
      SharedPreferences.setMockInitialValues({});
      await UidService.instance.initialize();
      expect(UidService.instance.getUidOrThrow(), 'local_user');
    });

    test('someone who used the old login keeps their rows', () async {
      SharedPreferences.setMockInitialValues({'USER_PHONE': _number});
      await UidService.instance.initialize();
      expect(UidService.instance.getUidOrThrow(), _number);
    });

    test('buying Premium does not change the id', () async {
      SharedPreferences.setMockInitialValues({});
      await UidService.instance.initialize();
      await pro.load();
      await pro.checkNumber(_number);
      await UidService.instance.initialize();
      expect(UidService.instance.getUidOrThrow(), 'local_user');
    });
  });

  group('loader on return', () {
    Future<void> pumpApp(WidgetTester tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const Scaffold(body: Text('home')),
        ),
      );
    }

    Future<void> finishSnackbar(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    // A few rounds: the answer, the dialog closing and the snackbar each take
    // their own frames, and a queued snackbar opens on a later one.
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> startPending(WidgetTester tester) => tester.runAsync(() async {
      await start({
        'MOBILE_NUMBER': _number,
        'PRO_PURCHASE_PENDING_SINCE': DateTime.now().millisecondsSinceEpoch,
      });
    });

    testWidgets('shows while the API answers, then unlocks', (tester) async {
      await startPending(tester);
      final answer = Completer<http.Response>();
      pro.httpClient = MockClient((_) => answer.future);
      await pumpApp(tester);

      ProPurchaseReturn.confirm();
      await settle(tester);
      expect(find.text('pro_checking'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(pro.isPro, isFalse);

      // The back button can't skip the check.
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('pro_checking'), findsOneWidget);

      answer.complete(_registered);
      await settle(tester);
      expect(find.text('pro_checking'), findsNothing);
      expect(find.text('home'), findsOneWidget);
      expect(find.text('pro_activated'), findsOneWidget);
      expect(pro.isPro, isTrue);
      await finishSnackbar(tester);
    });

    testWidgets('nothing in progress shows no loader', (tester) async {
      await pumpApp(tester);
      await tester.runAsync(() => ProPurchaseReturn.confirm());
      await tester.pump();
      expect(find.text('pro_checking'), findsNothing);
      expect(calls, isEmpty);
    });

    testWidgets('a pending charge shows the balance message', (tester) async {
      await startPending(tester);
      respondWith((_) => _status('S1000', 'INITIAL CHARGING PENDING'));
      await pumpApp(tester);

      ProPurchaseReturn.confirm();
      // The retries wait in fake time.
      await settle(tester);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);

      expect(find.text('pro_checking'), findsNothing);
      expect(find.text('pro_charge_pending'), findsOneWidget);
      expect(pro.isPro, isFalse);
      await finishSnackbar(tester);
    });

    testWidgets('offline asks to turn on internet', (tester) async {
      await startPending(tester);
      pro.httpClient = MockClient((_) async {
        throw const SocketException('offline');
      });
      await pumpApp(tester);

      ProPurchaseReturn.confirm();
      await settle(tester);
      expect(find.text('pro_checking'), findsNothing);
      expect(find.text('pro_turn_on_internet'), findsOneWidget);
      expect(pro.isPro, isFalse);
      await finishSnackbar(tester);
    });
  });

  group('gate and popup', () {
    late bool opened;

    Future<void> pumpGate(WidgetTester tester) async {
      opened = false;
      await tester.pumpWidget(
        GetMaterialApp(
          // The badge loops forever otherwise, and pumpAndSettle never ends.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (_) => TextButton(
                onPressed: () => ProGate.run(() => opened = true),
                child: const Text('feature'),
              ),
            ),
          ),
        ),
      );
    }

    Future<void> tapFeature(WidgetTester tester) async {
      await tester.tap(find.text('feature'));
      await tester.pumpAndSettle();
    }

    Future<void> closePopup(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(ProUpgradeDialog), findsNothing);
    }

    Future<void> submit(WidgetTester tester, String number) async {
      await tester.enterText(find.byType(TextField), number);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    testWidgets('Premium users go straight in', (tester) async {
      await tester.runAsync(() async {
        await start({'IS_SUBSCRIBED': true});
      });
      await pumpGate(tester);
      await tapFeature(tester);
      expect(opened, isTrue);
      expect(find.byType(ProUpgradeDialog), findsNothing);
    });

    testWidgets('free users get the popup; dismissing stays locked', (
      tester,
    ) async {
      await pumpGate(tester);
      await tapFeature(tester);
      expect(find.byType(ProUpgradeDialog), findsOneWidget);

      await closePopup(tester);
      expect(opened, isFalse);
    });

    testWidgets('a wrong number shows an error without calling BDApps', (
      tester,
    ) async {
      await pumpGate(tester);
      await tapFeature(tester);
      await submit(tester, '123');
      expect(find.byType(ProUpgradeDialog), findsOneWidget);
      expect(calls, isEmpty);
      expect(launched, isEmpty);
      await closePopup(tester);
    });

    testWidgets('a subscribed number is told so, then the feature opens', (
      tester,
    ) async {
      await pumpGate(tester);
      await tapFeature(tester);
      await submit(tester, _number);

      expect(find.text('pro_already_title'), findsOneWidget);
      expect(launched, isEmpty);

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
    });

    testWidgets('a pending number gets the balance message, not bKash', (
      tester,
    ) async {
      respondWith((_) => _status('S1000', 'INITIAL CHARGING PENDING'));
      await pumpGate(tester);
      await tapFeature(tester);
      await submit(tester, _number);

      expect(find.text('pro_charge_pending'), findsOneWidget);
      expect(find.text('pro_already_title'), findsNothing);
      expect(find.byType(ProUpgradeDialog), findsOneWidget);
      expect(launched, isEmpty);
      expect(pro.isPro, isFalse);

      await closePopup(tester);
      expect(opened, isFalse);
    });

    group('Pay with bKash', () {
      Future<void> showPending(WidgetTester tester) async {
        respondWith((_) => _status('S1000', 'INITIAL CHARGING PENDING'));
        await pumpGate(tester);
        await tapFeature(tester);
        await submit(tester, _number);
        expect(find.text('pro_pay_bkash'), findsOneWidget);
        expect(find.text('pro_continue'), findsNothing);
      }

      testWidgets('opens bKash for that number and stays locked', (
        tester,
      ) async {
        await showPending(tester);
        calls.clear();
        await tester.tap(find.text('pro_pay_bkash'));
        await tester.pumpAndSettle();

        expect(launched, [_number]);
        expect(calls, isEmpty);
        expect(find.byType(ProUpgradeDialog), findsNothing);
        expect(pro.isPro, isFalse);
        expect(opened, isFalse);
      });

      testWidgets('editing the number goes back to Continue', (tester) async {
        await showPending(tester);
        await tester.enterText(find.byType(TextField), '0171234567');
        await tester.pumpAndSettle();

        expect(find.text('pro_continue'), findsOneWidget);
        expect(find.text('pro_pay_bkash'), findsNothing);
        expect(find.text('pro_charge_pending'), findsNothing);
        expect(launched, isEmpty);
        await closePopup(tester);
      });

      testWidgets('tells the user if bKash could not open', (tester) async {
        pro.paymentLauncher = (_) async => false;
        await showPending(tester);
        await tester.tap(find.text('pro_pay_bkash'));
        await tester.pumpAndSettle();

        expect(find.text('pro_payment_open_failed'), findsOneWidget);
        expect(find.text('pro_pay_bkash'), findsOneWidget);
        expect(find.byType(ProUpgradeDialog), findsOneWidget);
        await closePopup(tester);
      });
    });

    testWidgets('a new number goes straight to bKash', (tester) async {
      respondWith((_) => _unregistered);
      await pumpGate(tester);
      await tapFeature(tester);
      await submit(tester, _number);

      expect(launched, [_number]);
      expect(find.byType(ProUpgradeDialog), findsNothing);
      expect(opened, isFalse);
    });

    group('demo account', () {
      Future<void> openOtp(WidgetTester tester) async {
        await pumpGate(tester);
        await tapFeature(tester);
        await submit(tester, ProService.testNumber);
        expect(find.text('enter_otp_title'), findsOneWidget);
        expect(calls, isEmpty);
      }

      Future<void> enterOtp(WidgetTester tester, String code) async {
        await tester.enterText(find.byType(TextField).last, code);
        await tester.tap(find.byType(FilledButton).last);
        await tester.pumpAndSettle();
      }

      testWidgets('the right code unlocks Premium', (tester) async {
        await openOtp(tester);
        await enterOtp(tester, ProService.testOtp);

        expect(find.text('enter_otp_title'), findsNothing);
        expect(find.text('pro_already_title'), findsOneWidget);
        expect(pro.isPro, isTrue);

        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(opened, isTrue);
      });

      testWidgets('wrong or short codes show an error and stay locked', (
        tester,
      ) async {
        await openOtp(tester);
        await enterOtp(tester, '111');
        expect(find.text('otp_must_be_6_digits'), findsOneWidget);

        await enterOtp(tester, '000000');
        expect(find.text('wrong_otp'), findsOneWidget);
        expect(pro.isPro, isFalse);

        // Typing clears the message.
        await tester.enterText(find.byType(TextField).last, '1');
        await tester.pumpAndSettle();
        expect(find.text('wrong_otp'), findsNothing);

        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();
        await closePopup(tester);
      });

      testWidgets('closing returns to a working number popup', (tester) async {
        await openOtp(tester);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        expect(find.text('enter_otp_title'), findsNothing);
        expect(find.byType(ProUpgradeDialog), findsOneWidget);
        expect(pro.isPro, isFalse);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull,
        );
        await closePopup(tester);
        expect(opened, isFalse);
      });
    });

    testWidgets('offline in the popup asks to turn on internet', (
      tester,
    ) async {
      pro.internetCheck = () async => false;
      pro.httpClient = MockClient((_) async {
        throw const SocketException('offline');
      });
      await pumpGate(tester);
      await tapFeature(tester);
      await submit(tester, _number);

      expect(find.text('pro_turn_on_internet'), findsOneWidget);
      expect(launched, isEmpty);
      await closePopup(tester);
      expect(opened, isFalse);
    });

    testWidgets('the popup can be opened again after closing it', (
      tester,
    ) async {
      await pumpGate(tester);
      await tapFeature(tester);
      await closePopup(tester);
      await tapFeature(tester);
      expect(find.byType(ProUpgradeDialog), findsOneWidget);
      await closePopup(tester);
    });
  });
}
