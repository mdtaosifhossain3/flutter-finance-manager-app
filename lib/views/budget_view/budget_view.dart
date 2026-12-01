import 'package:finance_manager_app/global_widgets/custom_appbar.dart';
import 'package:finance_manager_app/models/budget_model/budget_model.dart';
import 'package:finance_manager_app/views/budget_view/pages/add_budget_view.dart';
import 'package:finance_manager_app/views/budget_view/widgets/budget_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../providers/budget/budget_provider.dart';

class BudgetView extends StatelessWidget {
  const BudgetView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar(
        title: 'budgetOverview'.tr,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(
              right: MediaQuery.of(context).size.width * 0.03,
            ),
            child: IconButton(
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).cardColor,
                foregroundColor: Theme.of(context).primaryColor,
                padding: const EdgeInsets.all(8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 1,
              ),
              onPressed: () {
                Get.to(const AddBudgetView());
              },
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Consumer<BudgetProvider>(
          builder: (context, provider, child) {
            return provider.budgets.isEmpty
                ? Center(child: Text("noBudgetsYet".tr))
                : ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: MediaQuery.of(context).size.width * 0.04,
                      vertical: 10,
                    ),

                    physics: const BouncingScrollPhysics(),
                    itemCount: provider.budgets.length,
                    itemBuilder: (context, index) {
                      final BudgetModel budget = provider.budgets[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: BudgetCardWidget(
                          provider: provider,
                          budget: budget,
                        ),
                      );
                    },
                  );
          },
        ),
      ),
    );
  }
}
