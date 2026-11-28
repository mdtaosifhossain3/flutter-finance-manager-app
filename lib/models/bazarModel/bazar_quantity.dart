import 'package:finance_manager_app/utils/helper_functions.dart';
import 'package:get/get.dart';

enum BazarUnit { kg, gm }

/// Quantity of a bazar item, kept in [BazarItem.quantity] as "5 kg" or
/// "500 gm" so older free-text quantities still load.
class BazarQuantity {
  final String amount;
  final BazarUnit unit;

  const BazarQuantity(this.amount, this.unit);

  static const _bnDigits = '০১২৩৪৫৬৭৮৯';
  static final _re = RegExp(
    r'^\s*([\d০-৯]+(?:[.,][\d০-৯]+)?)\s*(kg|kgs|কেজি|g|gm|gms|gram|grams|গ্রাম)?\s*$',
    caseSensitive: false,
  );

  /// "5 kg", "৫ কেজি", "500gm" → quantity; null for anything else
  /// ("1 dozen") so the caller can keep that text as it is.
  static BazarQuantity? tryParse(String text) {
    final m = _re.firstMatch(text);
    if (m == null) return null;
    final amount = m.group(1)!.split('').map((c) {
      final i = _bnDigits.indexOf(c);
      return i >= 0 ? '$i' : (c == ',' ? '.' : c);
    }).join();
    final u = m.group(2)?.toLowerCase();
    final unit = u == null || u.startsWith('k') || u == 'কেজি'
        ? BazarUnit.kg
        : BazarUnit.gm;
    return BazarQuantity(amount, unit);
  }

  /// What is saved: "5 kg", "500 gm".
  String get stored => '$amount ${unit.name}';

  /// What is shown: "5 kg" / "৫ কেজি".
  String get label =>
      '${HelperFunctions.convertToBanglaDigits(amount)} ${unit.labelKey.tr}';

  /// Shows a saved quantity in the app language; other text as it is.
  static String display(String stored) => tryParse(stored)?.label ?? stored;
}

extension BazarUnitLabel on BazarUnit {
  String get labelKey =>
      this == BazarUnit.kg ? 'bazar_unit_kg' : 'bazar_unit_gm';
}
