import 'package:finance_manager_app/models/bazar_model/bazar_quantity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads kg and gm in English and Bangla', () {
    expect(BazarQuantity.tryParse('5 kg')?.stored, '5 kg');
    expect(BazarQuantity.tryParse('500gm')?.stored, '500 gm');
    expect(BazarQuantity.tryParse('৫ কেজি')?.stored, '5 kg');
    expect(BazarQuantity.tryParse('২৫০ গ্রাম')?.stored, '250 gm');
    expect(BazarQuantity.tryParse('1.5')?.stored, '1.5 kg');
  });

  test('other text is kept as it is', () {
    expect(BazarQuantity.tryParse('1 dozen'), isNull);
    expect(BazarQuantity.display('1 dozen'), '1 dozen');
  });
}
