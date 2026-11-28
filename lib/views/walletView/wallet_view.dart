import 'package:finance_manager_app/config/myColors/app_colors.dart';
import 'package:finance_manager_app/globalWidgets/custom_appbar.dart';
import 'package:finance_manager_app/models/walletModel/wallet_models.dart';
import 'package:finance_manager_app/providers/category/transaction_provider.dart';
import 'package:finance_manager_app/providers/walletProvider/wallet_provider.dart';
import 'package:finance_manager_app/services/wallet/wallet_calculator.dart';
import 'package:finance_manager_app/utils/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

final _grouped = NumberFormat.decimalPattern('en_IN');

/// "৳12,50,000", "-৳500".
String walletTaka(int v) {
  final sign = v < 0 ? '-' : '';
  return '$sign৳${HelperFunctions.convertToBanglaDigits(_grouped.format(v.abs()))}';
}

class WalletView extends StatefulWidget {
  const WalletView({super.key});

  @override
  State<WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<WalletView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<WalletProvider>().load(),
    );
  }

  Future<void> _editBalance(WalletBalance w) async {
    final provider = context.read<WalletProvider>();
    final result = await showDialog<_BalanceAction>(
      context: context,
      builder: (_) => _BalanceDialog(wallet: w),
    );
    if (result == null) return;
    if (result.remove) {
      await provider.removeWallet(w.info.method);
    } else if (result.balance != null) {
      await provider.setCurrentBalance(w, result.balance!);
    }
  }

  Future<void> _addWallet() async {
    final provider = context.read<WalletProvider>();
    final shown = provider.wallets.map((w) => w.info.method).toSet();
    final available = allWallets
        .where((w) => !shown.contains(w.method))
        .toList();
    if (available.isEmpty) {
      Get.snackbar('wallets'.tr, 'all_wallets_added'.tr);
      return;
    }
    final method = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.7,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(
                    'add_wallet'.tr,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                for (final w in available)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: w.color.withValues(alpha: 0.15),
                      child: Icon(w.icon, color: w.color),
                    ),
                    title: Text(w.method.tr),
                    onTap: () => Navigator.pop(ctx, w.method),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (method != null) await provider.addWallet(method);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WalletProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          appBar: customAppBar(
            title: 'wallets'.tr,
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
            ),
            actions: [
              IconButton(
                onPressed: _addWallet,
                icon: const Icon(Icons.add_card),
                tooltip: 'add_wallet'.tr,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showTransferSheet(context),
            icon: const Icon(Icons.swap_horiz),
            label: Text('transfer_cash_out'.tr),
          ),
          body: RefreshIndicator(
            onRefresh: provider.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                _totalCard(provider),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text(
                      'wallets'.tr,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'wallet_tap_hint'.tr,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: provider.wallets.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 150,
                  ),
                  itemBuilder: (_, i) => _walletCard(provider.wallets[i]),
                ),
                if (provider.transfers.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'recent_transfers'.tr,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final t in provider.transfers.take(20))
                    _transferTile(t, provider),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _totalCard(WalletProvider provider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryBlue, AppColors.primaryPurple],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white70,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'total_balance'.tr,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              walletTaka(provider.total),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'wallet_this_month'.tr,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _flowPill(
                  Icons.south_west_rounded,
                  'wallet_in'.tr,
                  provider.monthIn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _flowPill(
                  Icons.north_east_rounded,
                  'wallet_out'.tr,
                  provider.monthOut,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _flowPill(IconData icon, String label, int amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    walletTaka(amount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _walletCard(WalletBalance w) {
    final textTheme = Theme.of(context).textTheme;
    final color = w.info.color;
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _editBalance(w),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(w.info.icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      w.info.method.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  walletTaka(w.balance),
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: w.balance < 0 ? AppColors.error : null,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '↓ ${walletTaka(w.monthIn)}',
                        style: const TextStyle(color: AppColors.success),
                      ),
                      const TextSpan(text: '   '),
                      TextSpan(
                        text: '↑ ${walletTaka(w.monthOut)}',
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ],
                  ),
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _transferTile(WalletTransfer t, WalletProvider provider) {
    final fee = t.fee > 0 ? '  •  ${'fee'.tr} ${walletTaka(t.fee)}' : '';
    return Dismissible(
      key: ValueKey('transfer_${t.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.error,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        await provider.deleteTransfer(
          t,
          txProvider: context.read<AddExpenseProvider>(),
        );
        return false; // the list rebuilds without it
      },
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.swap_horiz),
        title: Text('${t.fromMethod.tr} → ${t.toMethod.tr}'),
        subtitle: Text('${HelperFunctions.getFormattedDate(t.date)}$fee'),
        trailing: Text(walletTaka(t.amount)),
      ),
    );
  }
}

class _BalanceAction {
  final int? balance;
  final bool remove;

  const _BalanceAction({this.balance, this.remove = false});
}

class _BalanceDialog extends StatefulWidget {
  final WalletBalance wallet;

  const _BalanceDialog({required this.wallet});

  @override
  State<_BalanceDialog> createState() => _BalanceDialogState();
}

class _BalanceDialogState extends State<_BalanceDialog> {
  late final _controller = TextEditingController(
    text: '${widget.wallet.balance}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final v = int.tryParse(_controller.text.trim());
    if (v != null) Navigator.pop(context, _BalanceAction(balance: v));
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.wallet;
    final textTheme = Theme.of(context).textTheme;
    final since = w.since;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: w.info.color.withValues(alpha: 0.15),
                  child: Icon(w.info.icon, color: w.info.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    w.info.method.tr,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'set_current_balance_desc'.tr,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (since != null) ...[
              const SizedBox(height: 4),
              Text(
                'wallet_since'.trParams({
                  'date': HelperFunctions.getFormattedDate(since),
                }),
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'-?\d*')),
              ],
              onSubmitted: (_) => _save(),
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                labelText: 'current_balance'.tr,
                prefixText: '৳ ',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('cancel'.tr),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _save,
                    child: Text('save'.tr),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton.icon(
                onPressed: () =>
                    Navigator.pop(context, const _BalanceAction(remove: true)),
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                  size: 18,
                ),
                label: Text(
                  'remove_wallet'.tr,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the transfer / cash-out sheet. Used by the Wallets screen and Home.
Future<void> showTransferSheet(
  BuildContext context, {
  String? from,
  String? to,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _TransferSheet(from: from, to: to),
  );
}

class _TransferSheet extends StatefulWidget {
  final String? from;
  final String? to;

  const _TransferSheet({this.from, this.to});

  @override
  State<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<_TransferSheet> {
  late String _from = widget.from ?? 'bkash';
  late String _to = widget.to ?? 'cash';
  final _amount = TextEditingController();
  final _fee = TextEditingController();
  final _rate = TextEditingController();
  bool _feeEdited = false;
  bool _saving = false;

  bool get _isCashOut => walletInfo(_from).isMobileWallet && _to == 'cash';

  @override
  void initState() {
    super.initState();
    _amount.addListener(_suggestFee);
    _rate.addListener(_suggestFee);
    _loadRate();
  }

  @override
  void dispose() {
    _amount.dispose();
    _fee.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _loadRate() async {
    final rate = await context.read<WalletProvider>().cashOutRate(_from);
    if (!mounted) return;
    _rate.text = rate == 0 ? '' : '$rate';
    _suggestFee();
  }

  void _suggestFee() {
    if (_feeEdited) return;
    final amount = int.tryParse(_amount.text.trim()) ?? 0;
    final rate = double.tryParse(_rate.text.trim()) ?? 0;
    final fee = _isCashOut ? WalletCalculator.cashOutFee(amount, rate) : 0;
    _fee.text = fee > 0 ? '$fee' : '';
    setState(() {});
  }

  Future<void> _save() async {
    final amount = int.tryParse(_amount.text.trim()) ?? 0;
    if (amount <= 0 || _from == _to || _saving) return;
    setState(() => _saving = true);
    final provider = context.read<WalletProvider>();
    final txProvider = context.read<AddExpenseProvider>();
    final rate = double.tryParse(_rate.text.trim());
    if (_isCashOut && rate != null) {
      await provider.saveCashOutRate(_from, rate);
    }
    await provider.addTransfer(
      from: _from,
      to: _to,
      amount: amount,
      fee: int.tryParse(_fee.text.trim()) ?? 0,
      txProvider: txProvider,
    );
    if (mounted) Navigator.pop(context);
  }

  Widget _walletDropdown(
    String label,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      // Re-created when the swap button changes the value.
      key: ValueKey('$label-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        isDense: true,
      ),
      items: [
        for (final w in allWallets)
          DropdownMenuItem(
            value: w.method,
            child: Row(
              children: [
                Icon(w.icon, color: w.color, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    w.method.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final amount = int.tryParse(_amount.text.trim()) ?? 0;
    final fee = int.tryParse(_fee.text.trim()) ?? 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'transfer_cash_out'.tr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _walletDropdown('from'.tr, _from, (v) {
                    setState(() => _from = v);
                    _loadRate();
                  }),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      final t = _from;
                      _from = _to;
                      _to = t;
                    });
                    _loadRate();
                  },
                  icon: const Icon(Icons.swap_horiz),
                ),
                Expanded(
                  child: _walletDropdown('to'.tr, _to, (v) {
                    setState(() => _to = v);
                    _suggestFee();
                  }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'amount'.tr,
                prefixText: '৳ ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (_isCashOut) ...[
                  Expanded(
                    child: TextField(
                      controller: _rate,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'cash_out_charge'.tr,
                        suffixText: '%',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: TextField(
                    controller: _fee,
                    onChanged: (_) {
                      _feeEdited = true;
                      setState(() {});
                    },
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'fee'.tr,
                      prefixText: '৳ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_isCashOut) ...[
              const SizedBox(height: 6),
              Text(
                'cash_out_rate_hint'.tr,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
            if (amount > 0 && fee > 0) ...[
              const SizedBox(height: 12),
              Text(
                'transfer_total_out'.trParams({
                  'wallet': _from.tr,
                  'amount': walletTaka(amount + fee),
                }),
              ),
            ],
            if (_from == _to) ...[
              const SizedBox(height: 8),
              Text(
                'same_wallet_error'.tr,
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: amount > 0 && _from != _to && !_saving
                    ? _save
                    : null,
                child: Text('save'.tr),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
