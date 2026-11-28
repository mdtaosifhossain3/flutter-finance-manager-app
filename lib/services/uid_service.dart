import 'package:shared_preferences/shared_preferences.dart';

/// Owner id of the rows in the local databases.
///
/// The app has no accounts, so this never changes once set: subscribing or
/// unsubscribing must not hide the user's data. People who used the old login
/// keep their phone number as the id, which is how their rows are stored.
class UidService {
  UidService._();

  static final UidService instance = UidService._();

  static const String _localUid = 'local_user';

  String? _cachedUid;

  /// Should be called early in app startup.
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _cachedUid =
        prefs.getString('user_uid') ??
        prefs.getString('USER_PHONE') ??
        prefs.getString('MOBILE_NUMBER') ??
        _localUid;
    await prefs.setString('user_uid', _cachedUid!);
  }

  String? get uid => _cachedUid;

  /// Use this in database helpers to ensure UID is always available
  String getUidOrThrow() {
    if (_cachedUid == null || _cachedUid!.isEmpty) {
      throw Exception('User UID not available. Call initialize() first.');
    }
    return _cachedUid!;
  }
}
