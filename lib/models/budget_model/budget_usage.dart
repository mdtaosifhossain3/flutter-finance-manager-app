import 'budget_category_model.dart';

/// How much of a budget has been used. Groups the numbers the budget
/// widgets always pass around together.
class BudgetUsage {
  const BudgetUsage({required this.totalAmount, required this.totalSpent});

  factory BudgetUsage.of(
    int totalAmount,
    List<BudgetCategoryModel>? categories,
  ) => BudgetUsage(
    totalAmount: totalAmount,
    totalSpent: (categories ?? const []).fold(0, (sum, c) => sum + c.spent),
  );

  final int totalAmount;
  final int totalSpent;

  bool get isOverspent => totalSpent > totalAmount;

  /// Share of the budget used, from 0.0 to 1.0.
  double get usedFraction => (totalSpent / totalAmount).clamp(0.0, 1.0);

  bool get isNearLimit => usedFraction > 0.8;
}
