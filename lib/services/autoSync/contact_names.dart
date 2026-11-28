import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

/// Finds the phone-book name for a number in an SMS ("01712345678" →
/// "Rahim"). Read on the phone only and only after the user allows
/// Contacts; nothing is saved or sent anywhere.
class ContactNames {
  ContactNames._();

  /// Last 10 digits of each number → contact name.
  static Map<String, String>? _byNumber;

  static Future<bool> granted() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      return await Permission.contacts.isGranted;
    } catch (e) {
      debugPrint('ContactNames.granted: $e');
      return false;
    }
  }

  /// Asks for Contacts. Opens app settings if it was denied for good.
  static Future<bool> request() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final status = await Permission.contacts.request();
      if (status.isPermanentlyDenied) await openAppSettings();
      if (status.isGranted) _byNumber = null;
      return status.isGranted;
    } catch (e) {
      debugPrint('ContactNames.request: $e');
      return false;
    }
  }

  /// Names for these numbers, for the ones that are in the phone book.
  static Future<Map<String, String>> namesFor(Iterable<String?> numbers) async {
    final wanted = {
      for (final n in numbers)
        if (n != null && _key(n) != null) n,
    };
    if (wanted.isEmpty || !await granted()) return {};
    final book = await _load();
    return {
      for (final n in wanted)
        if (book[_key(n)] case final name?) n: name,
    };
  }

  static Future<Map<String, String>> _load() async {
    if (_byNumber case final cached?) return cached;
    final map = <String, String>{};
    try {
      final contacts = await FlutterContacts.getAll(
        properties: {ContactProperty.phone},
      );
      for (final c in contacts) {
        final name = c.displayName?.trim();
        if (name == null || name.isEmpty) continue;
        for (final p in c.phones) {
          final k = _key(p.normalizedNumber ?? p.number) ?? _key(p.number);
          if (k != null) map.putIfAbsent(k, () => name);
        }
      }
    } catch (e) {
      debugPrint('ContactNames: $e');
    }
    return _byNumber = map;
  }

  /// "+880 1712-345678" and "01712345678" both → "1712345678".
  static String? _key(String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    return digits.length < 10 ? null : digits.substring(digits.length - 10);
  }
}
