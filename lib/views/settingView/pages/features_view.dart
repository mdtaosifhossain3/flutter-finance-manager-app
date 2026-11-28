import 'package:finance_manager_app/config/myColors/app_colors.dart';
import 'package:finance_manager_app/globalWidgets/custom_appbar.dart';
import 'package:finance_manager_app/services/pro/pro_service.dart';
import 'package:finance_manager_app/views/proView/pro_features.dart';
import 'package:finance_manager_app/views/proView/pro_upgrade_dialog.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';

/// Lists what the app can do, split into free and Premium.
class FeaturesView extends StatelessWidget {
  const FeaturesView({super.key});

  static const List<(IconData, String, String, Color)> _freeFeatures = [
    (
      Icons.edit_rounded,
      'add_manually',
      'feature_manual_desc',
      AppColors.primaryBlue,
    ),
    (Icons.home_rounded, 'home', 'feature_home_desc', Colors.indigo),
    (Icons.pie_chart_rounded, 'report', 'feature_report_desc', Colors.teal),
    (Icons.palette_outlined, 'appearance', 'feature_theme_desc', Colors.orange),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar(
        title: 'app_features'.tr,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<bool>(
          valueListenable: ProService.instance.isProListenable,
          builder: (context, isPro, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _StatusCard(isPro: isPro),
              _SectionTitle('features_free'.tr),
              _FeatureGroup(
                rows: [
                  for (final (icon, title, desc, color) in _freeFeatures)
                    _FeatureRow(
                      icon: icon,
                      title: title.tr,
                      description: desc.tr,
                      color: color,
                      trailing: const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                        size: 20,
                      ),
                    ),
                ],
              ),
              _SectionTitle('features_premium'.tr),
              _FeatureGroup(
                rows: [
                  for (final feature in proFeatures)
                    _FeatureRow(
                      icon: feature.icon,
                      title: feature.titleKey.tr,
                      description: feature.descKey.tr,
                      color: feature.color,
                      onTap: () => ProGate.run(feature.open),
                      trailing: isPro
                          ? Icon(
                              Icons.chevron_right,
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.6,
                              ),
                            )
                          : const ProBadge(),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.isPro});

  final bool isPro;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.primaryPurple],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            isPro ? Icons.verified_rounded : Icons.workspace_premium_rounded,
            color: Colors.white,
            size: 30,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPro ? 'features_is_active'.tr : 'get_premium'.tr,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!isPro)
                  Text(
                    'features_upgrade_desc'.tr,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
              ],
            ),
          ),
          if (!isPro) ...[
            const SizedBox(width: 8),
            FilledButton(
              onPressed: ProGate.showUpgrade,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryBlue,
              ),
              child: Text('pro_continue'.tr),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _FeatureGroup extends StatelessWidget {
  const _FeatureGroup({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.trailing,
    this.onTap,
  });

  final Object icon;
  final String title;
  final String description;
  final Color color;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final faIcon = icon;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: faIcon is IconData
                  ? Icon(faIcon, color: color, size: 20)
                  : FaIcon(faIcon as FaIconData, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(description, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing,
          ],
        ),
      ),
    );
  }
}
