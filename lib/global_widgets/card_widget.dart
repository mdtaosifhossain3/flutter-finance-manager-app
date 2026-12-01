import 'package:finance_manager_app/providers/category/transaction_provider.dart';
import 'package:finance_manager_app/providers/theme_provider.dart';
import 'package:finance_manager_app/views/category_view/pages/transaction_form_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:finance_manager_app/core/domain/transaction_type.dart';
import 'package:finance_manager_app/app/theme/app_colors.dart';
import '../models/category_model/transaction_model.dart';
import '../utils/helper_functions.dart';

class CardWidget extends StatefulWidget {
  final TransactionModel transaction;
  final bool isTitle;
  const CardWidget({
    super.key,
    required this.transaction,
    this.isTitle = false,
  });

  @override
  State<CardWidget> createState() => _CardWidgetState();
}

class _CardWidgetState extends State<CardWidget> {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: InkWell(
        onTap: () {
          _showTransactionDetails(widget.transaction);
        },
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    context.watch<ThemeProvider>().themeMode == ThemeMode.dark
                    ? Color(
                        widget.transaction.iconBgColor,
                      ).withValues(alpha: 0.35)
                    : Color(widget.transaction.iconBgColor),
                //  borderRadius: BorderRadius.circular(12),
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                "assets/functional_icons/${widget.transaction.icon}.svg",
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(
                  Color(0xFFFFFFFF),
                  BlendMode.srcIn,
                ),
              ),
            ),

            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isTitle
                        ? widget.transaction.title
                        : widget.transaction.categoryKey.tr,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SizedBox(height: 4),
                  Text(
                    HelperFunctions.getFormattedDateTime(
                      widget.transaction.date,
                    ),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            Text(
              '${widget.transaction.type == TransactionType.expense ? "-" : ""}৳${HelperFunctions.convertToBanglaDigits(widget.transaction.amount.toString())}',
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                color: widget.transaction.type == TransactionType.expense
                    ? AppColors.error
                    : Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetails(TransactionModel transaction) {
    showModalBottomSheet(
      context: context,

      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSecondary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            SizedBox(height: 24),

            // Transaction details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'transactionDetails'.tr,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Row(
                  children: [
                    InkWell(
                      onTap: () async {
                        Navigator.pop(context); // closes bottom sheet

                        Get.to(
                          TransactionFormPage(transactionModel: transaction),
                          transition: Transition.rightToLeft,
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.edit,
                          color: Theme.of(context).colorScheme.onPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                    InkWell(
                      onTap: () async {
                        final navigator = Navigator.of(context);
                        await context
                            .read<AddExpenseProvider>()
                            .deleteTransaction(transaction.id!);
                        navigator.pop(); // closes bottom sheet
                      },
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.delete,
                          color: Theme.of(context).colorScheme.error,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 20),
            _buildDetailRow('category'.tr, transaction.categoryKey.tr),

            _buildDetailRow('title'.tr, transaction.title),
            _buildDetailRow(
              'amount'.tr,
              '৳ ${HelperFunctions.convertToBanglaDigits(transaction.amount.toString())}',
            ),
            _buildDetailRow(
              'date'.tr,
              HelperFunctions.getFormattedDateTime(transaction.date),
            ),
            if (transaction.notes != null)
              _buildDetailRow('notes'.tr, transaction.notes!),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$label:",
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
