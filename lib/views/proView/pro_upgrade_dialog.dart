import 'dart:async';
import 'dart:math' as math;

import 'package:finance_manager_app/config/myColors/app_colors.dart';
import 'package:finance_manager_app/config/routes/routes_name.dart';
import 'package:finance_manager_app/services/pro/pro_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// Every way into a Premium feature goes through here.
class ProGate {
  static bool _open = false;

  /// Runs [action] for Premium users. Anyone else gets the upgrade popup, and
  /// [action] still runs if they turn out to be subscribed.
  static Future<void> run(FutureOr<void> Function() action) async {
    if (!ProService.instance.isPro) {
      await showUpgrade();
      if (!ProService.instance.isPro) return;
    }
    await action();
  }

  static Future<void> showUpgrade() async {
    if (_open) return;
    _open = true;
    try {
      await Get.dialog<void>(const ProUpgradeDialog());
    } finally {
      _open = false;
    }
  }
}

/// Runs when the user comes back from bKash: shows a loader while the status
/// API answers, then tells them what it said.
class ProPurchaseReturn {
  static Future<PurchaseCheck>? _running;

  /// A deep link and the app resuming can arrive together; they share one check.
  static Future<PurchaseCheck> confirm({
    bool ignoreWindow = false,
    bool reportedSuccess = false,
  }) {
    return _running ??= _confirm(
      ignoreWindow,
      reportedSuccess,
    ).whenComplete(() => _running = null);
  }

  static Future<PurchaseCheck> _confirm(
    bool ignoreWindow,
    bool reportedSuccess,
  ) async {
    final pro = ProService.instance;
    if (pro.isPro) return PurchaseCheck.nothingPending;
    if (!ignoreWindow && !await pro.hasPendingPurchase()) {
      return PurchaseCheck.nothingPending;
    }

    final check = pro.confirmPurchaseOnReturn(ignoreWindow: ignoreWindow);
    unawaited(
      Get.dialog<void>(
        _PurchaseCheckDialog(check: check),
        barrierDismissible: false,
      ),
    );
    final result = await check;

    switch (result) {
      case PurchaseCheck.activated:
        Get.snackbar(
          'premium'.tr,
          'pro_activated'.tr,
          backgroundColor: const Color(0xFF2E7D32),
          colorText: Colors.white,
        );
      case PurchaseCheck.chargingPending:
        if (reportedSuccess) {
          Get.snackbar('premium'.tr, 'pro_payment_processing'.tr);
        } else {
          _showError('pro_charge_pending'.tr);
        }
      case PurchaseCheck.notActivated:
        if (reportedSuccess) {
          Get.snackbar('premium'.tr, 'pro_payment_processing'.tr);
        } else {
          _showError('pro_payment_failed'.tr);
        }
      case PurchaseCheck.noConnection:
        _showError('pro_turn_on_internet'.tr);
      case PurchaseCheck.nothingPending:
        break;
    }
    return result;
  }

  static void _showError(String message) {
    Get.snackbar(
      'error'.tr,
      message,
      backgroundColor: const Color(0xFFC62828),
      colorText: Colors.white,
    );
  }
}

/// Can't be dismissed; closes itself when the check finishes.
class _PurchaseCheckDialog extends StatefulWidget {
  const _PurchaseCheckDialog({required this.check});

  final Future<PurchaseCheck> check;

  @override
  State<_PurchaseCheckDialog> createState() => _PurchaseCheckDialogState();
}

class _PurchaseCheckDialogState extends State<_PurchaseCheckDialog> {
  @override
  void initState() {
    super.initState();
    widget.check.whenComplete(() {
      // Splash may already have replaced this route on a cold start.
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                height: 36,
                width: 36,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Color(0xFF5B34B5),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'pro_checking'.tr,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small "PRO" label for options that need Premium.
class ProBadge extends StatelessWidget {
  const ProBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.primaryPurple],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Asks for the number, then either confirms an existing subscription or goes
/// straight to the bKash payment page.
class ProUpgradeDialog extends StatefulWidget {
  const ProUpgradeDialog({super.key});

  @override
  State<ProUpgradeDialog> createState() => _ProUpgradeDialogState();
}

class _ProUpgradeDialogState extends State<ProUpgradeDialog> {
  final _numberController = TextEditingController();
  bool _loading = false;
  bool _alreadySubscribed = false;
  bool _otpOpen = false;

  /// The checked number whose first charge is pending. It can go back to bKash
  /// straight away; any other number must be checked first.
  String? _pendingNumber;
  String? _error;

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final number = _numberController.text.trim();
    final invalid = ProService.validateNumber(number);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final pro = ProService.instance;
    final status = await pro.checkNumber(number);
    if (!mounted) return;

    switch (status) {
      case ProStatus.subscribed:
        setState(() {
          _loading = false;
          _alreadySubscribed = true;
        });
      case ProStatus.chargingPending:
        setState(() {
          _loading = false;
          _pendingNumber = number;
          _error = 'pro_charge_pending'.tr;
        });
      case ProStatus.demoAccount:
        setState(() {
          _loading = false;
          _otpOpen = true;
        });
        await _verifyDemo(number);
      case ProStatus.notSubscribed:
        final opened = await pro.startPurchase(number);
        if (!mounted) return;
        if (opened) {
          Navigator.of(context).pop();
        } else {
          setState(() {
            _loading = false;
            _error = 'pro_payment_open_failed'.tr;
          });
        }
      case ProStatus.error:
        final online = await pro.hasInternet();
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = online
              ? 'something_went_wrong'.tr
              : 'pro_turn_on_internet'.tr;
        });
    }
  }

  Future<void> _verifyDemo(String number) async {
    final otp = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TestOtpDialog(phone: number),
    );
    final verified = otp != null && await ProService.instance.activateDemo(otp);
    if (!mounted) return;
    setState(() {
      _otpOpen = false;
      _alreadySubscribed = verified;
    });
  }

  @override
  Widget build(BuildContext context) {
    // The OTP dialog has a different height; this one would peek out behind it.
    return Visibility(
      visible: !_otpOpen,
      maintainState: true,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          child: _alreadySubscribed ? _buildSubscribed() : _buildForm(),
        ),
      ),
    );
  }

  Future<void> _payWithBkash() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final opened = await ProService.instance.startPurchase(_pendingNumber!);
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _loading = false;
        _error = 'pro_payment_open_failed'.tr;
      });
    }
  }

  void _seeFeatures() {
    // Opened from the Features page: closing the popup is enough.
    final onFeaturesPage = Get.currentRoute == RoutesName.featuresView;
    Navigator.of(context).pop();
    if (!onFeaturesPage) Get.toNamed(RoutesName.featuresView);
  }

  Widget _buildForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProPopupHeader(
          title: 'pro_popup_title'.tr,
          showClose: true,
          onClose: _loading ? null : () => Navigator.of(context).pop(),
          footer: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'pro_popup_amount'.tr,
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextSpan(
                  text: ' ${'pro_popup_period'.tr}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PremiumField(
                fieldKey: const ValueKey('pro-number-field'),
                controller: _numberController,
                icon: Icons.phone_iphone_rounded,
                prefix: '+88',
                hint: 'pro_popup_number'.tr,
                error: _error,
                enabled: !_loading,
                keyboardType: TextInputType.phone,
                maxLength: 11,
                letterSpacing: 0.8,
                onChanged: (_) {
                  if (_error != null || _pendingNumber != null) {
                    setState(() {
                      _error = null;
                      _pendingNumber = null;
                    });
                  }
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _loading
                    ? null
                    : _pendingNumber != null
                    ? _payWithBkash
                    : _submit,
                style: _goldButton(context),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: _onGold,
                        ),
                      )
                    : Text(
                        _pendingNumber != null
                            ? 'pro_pay_bkash'.tr
                            : 'pro_continue'.tr,
                      ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _loading ? null : _seeFeatures,
                child: Text('pro_see_features'.tr),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubscribed() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProPopupHeader(title: 'pro_already_title'.tr),
        Padding(
          padding: const EdgeInsets.all(20),
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: _goldButton(context),
            child: Text('pro_ok'.tr),
          ),
        ),
      ],
    );
  }
}

const Color _gold = Color(0xFFFFC94D);
const Color _onGold = Color(0xFF3A2600);

/// Dark gradient top of the popup with the animated badge.
class _ProPopupHeader extends StatelessWidget {
  const _ProPopupHeader({
    required this.title,
    this.footer,
    this.showClose = false,
    this.onClose,
  });

  final String title;
  final Widget? footer;

  final bool showClose;

  /// Null greys out the close icon while the popup must stay open.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14163A), Color(0xFF2C2373), Color(0xFF5B34B5)],
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AnimatedPremiumBadge(),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  if (footer != null) ...[const SizedBox(height: 8), footer!],
                ],
              ),
            ),
          ),
          if (showClose)
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: onClose,
                tooltip: 'cancel'.tr,
                icon: const Icon(Icons.close_rounded),
                color: Colors.white.withValues(alpha: 0.8),
                disabledColor: Colors.white.withValues(alpha: 0.3),
              ),
            ),
        ],
      ),
    );
  }
}

/// Gold "PREMIUM" badge with a shine sweeping across it and a soft glow.
/// Stays still when the phone is set to reduce animations.
class AnimatedPremiumBadge extends StatefulWidget {
  const AnimatedPremiumBadge({super.key});

  @override
  State<AnimatedPremiumBadge> createState() => _AnimatedPremiumBadgeState();
}

class _AnimatedPremiumBadgeState extends State<AnimatedPremiumBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.workspace_premium_rounded, color: _onGold, size: 18),
        const SizedBox(width: 6),
        Text(
          'premium'.tr.toUpperCase(),
          style: const TextStyle(
            color: _onGold,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: badge,
        builder: (context, child) {
          final t = _controller.value;
          // The shine crosses in the first half, then rests.
          final shine = (t / 0.5).clamp(0.0, 1.0);
          final glow = (math.sin(t * 2 * math.pi) + 1) / 2;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: _gold.withValues(alpha: 0.2 + 0.35 * glow),
                  blurRadius: 10 + 10 * glow,
                ),
              ],
            ),
            child: ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment(-2.5 + 4 * shine, -0.4),
                end: Alignment(-1.5 + 4 * shine, 0.4),
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: 0.75),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(bounds),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE08A), _gold, Color(0xFFF2A93B)],
                  ),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

ButtonStyle _goldButton(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: _gold,
  foregroundColor: _onGold,
  disabledBackgroundColor: _gold.withValues(alpha: 0.5),
  disabledForegroundColor: _onGold,
  padding: const EdgeInsets.symmetric(vertical: 15),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  textStyle: Theme.of(
    context,
  ).textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
);

/// Text box used by the popups: glows when tapped, turns red on an error.
class _PremiumField extends StatefulWidget {
  const _PremiumField({
    required this.fieldKey,
    required this.controller,
    required this.icon,
    required this.hint,
    required this.keyboardType,
    required this.maxLength,
    required this.onChanged,
    required this.onSubmitted,
    this.prefix,
    this.error,
    this.enabled = true,
    this.autofocus = false,
    this.letterSpacing = 0,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final IconData icon;
  final String hint;
  final TextInputType keyboardType;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final String? prefix;
  final String? error;
  final bool enabled;
  final bool autofocus;
  final double letterSpacing;

  @override
  State<_PremiumField> createState() => _PremiumFieldState();
}

class _PremiumFieldState extends State<_PremiumField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final isDark = theme.brightness == Brightness.dark;
    final focused = _focus.hasFocus;
    final hasError = widget.error != null;
    final accent = hasError
        ? theme.colorScheme.error
        : isDark
        ? _gold
        : const Color(0xFF5B34B5);
    final muted = onSurface.withValues(alpha: 0.55);
    const noBorder = InputBorder.none;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: widget.enabled ? _focus.requestFocus : null,
          child: AnimatedContainer(
            key: widget.fieldKey,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: focused
                  // Solid, or the glow behind it would tint the whole box.
                  ? Color.alphaBlend(
                      accent.withValues(alpha: isDark ? 0.08 : 0.04),
                      theme.dialogTheme.backgroundColor ??
                          theme.colorScheme.surfaceContainerHigh,
                    )
                  : onSurface.withValues(alpha: isDark ? 0.06 : 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: focused || hasError
                    ? accent
                    : onSurface.withValues(alpha: 0.12),
                width: focused ? 2 : 1,
              ),
              boxShadow: [
                if (focused)
                  BoxShadow(
                    color: accent.withValues(alpha: 0.28),
                    blurRadius: 14,
                  ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  size: 20,
                  color: focused || hasError ? accent : muted,
                ),
                if (widget.prefix != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    widget.prefix!,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                ],
                Container(
                  width: 1,
                  height: 20,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: onSurface.withValues(alpha: 0.15),
                ),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    enabled: widget.enabled,
                    autofocus: widget.autofocus,
                    keyboardType: widget.keyboardType,
                    maxLength: widget.maxLength,
                    cursorColor: accent,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: widget.letterSpacing,
                    ),
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      hintStyle: theme.textTheme.bodyLarge?.copyWith(
                        color: muted,
                        letterSpacing: 0,
                      ),
                      counterText: '',
                      isCollapsed: true,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      // The app theme outlines text fields; this box has its own.
                      border: noBorder,
                      enabledBorder: noBorder,
                      focusedBorder: noBorder,
                      disabledBorder: noBorder,
                      errorBorder: noBorder,
                      focusedErrorBorder: noBorder,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              widget.error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// OTP prompt for the demo test account. Pops the code when it matches.
/// Owns its own controller so it is disposed only after the dialog is gone.
class _TestOtpDialog extends StatefulWidget {
  const _TestOtpDialog({required this.phone});

  final String phone;

  @override
  State<_TestOtpDialog> createState() => _TestOtpDialogState();
}

class _TestOtpDialogState extends State<_TestOtpDialog> {
  final _otpController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  void _verify() {
    final code = _otpController.text.trim();
    String? error;
    if (code.isEmpty) {
      error = 'please_enter_otp'.tr;
    } else if (code.length != 6) {
      error = 'otp_must_be_6_digits'.tr;
    } else if (code != ProService.testOtp) {
      error = 'wrong_otp'.tr;
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(code);
  }

  void _cancel() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ProPopupHeader(
              title: 'enter_otp_title'.tr,
              showClose: true,
              onClose: _cancel,
              footer: Text(
                '+88 ${widget.phone}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PremiumField(
                    fieldKey: const ValueKey('pro-otp-field'),
                    controller: _otpController,
                    icon: Icons.lock_outline_rounded,
                    hint: '••••••',
                    error: _error,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    letterSpacing: 6,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: (_) => _verify(),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _verify,
                    style: _goldButton(context),
                    child: Text('verify_number'.tr),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
