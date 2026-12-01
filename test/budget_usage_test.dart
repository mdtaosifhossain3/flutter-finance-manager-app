import 'package:finance_manager_app/models/budget_model/budget_category_model.dart';
import 'package:finance_manager_app/models/budget_model/budget_usage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BudgetCategoryModel category(int spent) => BudgetCategoryModel(
    budgetId: 1,
    categoryName: 'food',
    spent: spent,
    icon: '',
    iconBgColor: 0,
  );

  test('sums spent across categories', () {
    final usage = BudgetUsage.of(1000, [category(300), category(200)]);
    expect(usage.totalSpent, 500);
    expect(usage.usedFraction, 0.5);
    expect(usage.isOverspent, isFalse);
    expect(usage.isNearLimit, isFalse);
  });

  test('no categories means nothing spent', () {
    expect(BudgetUsage.of(1000, null).totalSpent, 0);
  });

  test('above 80% is near the limit', () {
    expect(BudgetUsage.of(1000, [category(850)]).isNearLimit, isTrue);
  });

  test('overspent clamps the fraction to 1.0', () {
    final usage = BudgetUsage.of(1000, [category(1500)]);
    expect(usage.isOverspent, isTrue);
    expect(usage.usedFraction, 1.0);
  });
}
