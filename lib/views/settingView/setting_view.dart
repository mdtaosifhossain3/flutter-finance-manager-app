import 'package:finance_manager_app/config/myColors/app_colors.dart';
import 'package:finance_manager_app/config/routes/routes_name.dart';
import 'package:finance_manager_app/globalWidgets/custom_appbar.dart';

import 'package:finance_manager_app/providers/languageProvider/language_translator_provider.dart';
import 'package:finance_manager_app/providers/theme_provider.dart';
import 'package:finance_manager_app/services/app_data_service.dart';
import 'package:finance_manager_app/services/csv_export_service.dart';
import 'package:finance_manager_app/services/pro/pro_service.dart';
import 'package:finance_manager_app/views/mainView/main_view.dart';
import 'package:finance_manager_app/views/proView/pro_upgrade_dialog.dart';
import 'package:finance_manager_app/views/settingView/pages/about_page.dart';
import 'package:finance_manager_app/views/settingView/pages/faq_page.dart';
import 'package:finance_manager_app/views/settingView/pages/notification_settings_view.dart';
import 'package:finance_manager_app/views/settingView/pages/unsubscirbe_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void initState() {
    super.initState();
  }

  // Helper function to extract values
  String extractValue(String body, String key) {
    final startIndex = body.indexOf(key);
    if (startIndex != -1) {
      final substring = body.substring(startIndex);
      final endIndex = substring.indexOf('\n');
      if (endIndex != -1) {
        return substring.substring(key.length, endIndex).trim();
      }
      return substring.substring(key.length).trim();
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ProService.instance.isProListenable,
      builder: (context, isPro, _) => _buildPage(context, isPro),
    );
  }

  Widget _buildPage(BuildContext context, bool isPro) {
    final settingsSections = [
      {
        'title': 'premium'.tr,
        'items': [
          {
            'key': 'app_features'.tr,
            'icon': Icons.apps_rounded,
            'color': AppColors.primaryBlue,
            'action': (BuildContext ctx) {
              Get.toNamed(RoutesName.featuresView);
            },
          },
          if (!isPro)
            {
              'key': 'get_premium'.tr,
              'icon': Icons.workspace_premium_rounded,
              'color': Colors.amber.shade800,
              'action': (BuildContext ctx) {
                ProGate.showUpgrade();
              },
            },
        ],
      },

      {
        'title': 'appearance'.tr,
        'items': [
          {
            'key': 'appTheme'.tr,
            'icon': Icons.brightness_6,
            'color': AppColors.primaryBlue,
            'action': (BuildContext ctx) => _showThemeOptions(ctx),
          },
          {
            'key': 'appLanguage'.tr,
            'icon': Icons.language,
            'color': Colors.deepPurple,
            'action': (BuildContext ctx) => _showLanguageOptions(ctx),
          },
          {
            'key': 'notifications'.tr,
            'icon': Icons.notifications,
            'color': Colors.orange,
            'action': (BuildContext ctx) {
              Get.to(NotificationSettingsView());
            },
          },
          // {
          //   'key': 'premium'.tr,
          //   'icon': Icons.workspace_premium,
          //   'color': Colors.amber,
          //   'action': (BuildContext ctx) {
          //     Get.to(PremiumFeatureView());
          //   },
          // },
        ],
      },

      {
        'title': 'security_data'.tr,
        'items': [
          {
            'key': 'export_csv'.tr,
            'icon': Icons.table_view_outlined,
            'color': Colors.green,
            'action': (BuildContext ctx) {
              ProGate.run(CsvExportService.exportAllTransactions);
            },
          },
        ],
      },

      {
        'title': 'support'.tr,
        'items': [
          {
            'key': 'faq'.tr,
            'icon': Icons.help_outline,
            'color': Colors.purple,
            'action': (BuildContext ctx) {
              Get.to(FAQPage());
            },
          },

          {
            'key': 'about'.tr,
            'icon': Icons.info_outline,
            'color': Colors.grey,
            'action': (BuildContext ctx) {
              Get.to(AboutPage());
            },
          },
        ],
      },

      {
        'title': 'other'.tr,
        'items': [
          {
            'key': 'delete_data'.tr,
            'icon': Icons.delete_outline,
            'color': Colors.red,
            'action': (BuildContext ctx) => _confirmDeleteData(ctx, isPro),
          },
          {
            'key': 'unsubscribe'.tr,
            'icon': Icons.cancel_outlined,
            'color': Colors.red,
            // Only subscribers have something to unsubscribe from.
            'enabled': isPro,
            'action': (BuildContext ctx) {
              Get.to(UnsubscirbeView());
            },
          },
        ],
      },
    ];

    return Scaffold(
      appBar: customAppBar(title: "settings".tr),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // Pro Status Card
            // Consumer<ProProvider>(
            //   builder: (context, proProvider, child) {
            //     final isPro = proProvider.isPro;
            //     final isTrial = proProvider.isTrialActive;
            //     final daysLeft = isPro
            //         ? proProvider.remainingSubscriptionDays
            //         : proProvider.remainingTrialDays;

            //     final isDark = Theme.of(context).brightness == Brightness.dark;

            //     // Status configuration
            //     final statusConfig = isPro
            //         ? _StatusConfig(
            //             label: 'pro_user'.tr,
            //             icon: Icons.verified,
            //             // Darker gold for light mode to be readable and "clean", lighter gold for dark mode
            //             color: isDark
            //                 ? const Color(0xFFFFD700)
            //                 : const Color(0xFFCA8A04),
            //             gradientColors: isDark
            //                 ? [
            //                     const Color(0xFFFFD700).withValues(alpha: 0.15),
            //                     Theme.of(context).cardColor,
            //                   ]
            //                 : [
            //                     const Color(
            //                       0xFFFEFCE8,
            //                     ), // Very subtle yellow (Yellow 50)
            //                     Theme.of(context).cardColor,
            //                   ],
            //           )
            //         : isTrial
            //         ? _StatusConfig(
            //             label: 'trial_active'.tr,
            //             icon: Icons.hourglass_top,
            //             color: AppColors.primaryPurple,
            //             gradientColors: [
            //               AppColors.primaryPurple.withValues(alpha: 0.15),
            //               Theme.of(context).cardColor,
            //             ],
            //           )
            //         : _StatusConfig(
            //             label: 'free_user'.tr,
            //             icon: Icons.person,
            //             color: AppColors.primaryBlue,
            //             gradientColors: [
            //               AppColors.primaryBlue.withValues(alpha: 0.1),
            //               Theme.of(context).cardColor,
            //             ],
            //           );

            //     return Container(
            //       margin: const EdgeInsets.all(16),
            //       decoration: BoxDecoration(
            //         color: Theme.of(context).cardColor,

            //         borderRadius: BorderRadius.circular(24),

            //         border: Border.all(
            //           color: statusConfig.color.withValues(alpha: 0.3),
            //           width: 1.5,
            //         ),
            //       ),
            //       child: Material(
            //         color: Colors.transparent,
            //         child: InkWell(
            //           onTap: isPro
            //               ? null
            //               : () => Get.to(const PremiumFeatureView()),
            //           borderRadius: BorderRadius.circular(24),
            //           child: Padding(
            //             padding: const EdgeInsets.all(24),
            //             child: Column(
            //               children: [
            //                 // User Info Row
            //                 Row(
            //                   children: [
            //                     _buildAvatar(statusConfig.color),
            //                     const SizedBox(width: 16),
            //                     Expanded(
            //                       child: Column(
            //                         crossAxisAlignment:
            //                             CrossAxisAlignment.start,
            //                         children: [
            //                           Text(
            //                             _userName ?? 'guest_user'.tr,
            //                             style: Theme.of(context)
            //                                 .textTheme
            //                                 .headlineSmall
            //                                 ?.copyWith(
            //                                   fontWeight: FontWeight.bold,
            //                                   fontSize: 16,
            //                                 ),
            //                           ),
            //                           const SizedBox(height: 4),
            //                           Text(
            //                             _userEmail ?? 'no_email_linked'.tr,
            //                             style: Theme.of(context)
            //                                 .textTheme
            //                                 .bodyMedium
            //                                 ?.copyWith(
            //                                   color: AppColors.textSecondary,
            //                                   fontSize: 12,
            //                                 ),
            //                           ),
            //                         ],
            //                       ),
            //                     ),
            //                   ],
            //                 ),

            //                 const SizedBox(height: 16),

            //                 // Status Badge
            //                 Container(
            //                   padding: const EdgeInsets.symmetric(
            //                     horizontal: 12,
            //                     vertical: 8,
            //                   ),
            //                   decoration: BoxDecoration(
            //                     color: Theme.of(
            //                       context,
            //                     ).cardColor.withValues(alpha: 0.6),
            //                     borderRadius: BorderRadius.circular(16),
            //                     border: Border.all(
            //                       color: statusConfig.color.withValues(
            //                         alpha: 0.2,
            //                       ),
            //                     ),
            //                   ),
            //                   child: Row(
            //                     children: [
            //                       Container(
            //                         padding: const EdgeInsets.all(8),
            //                         decoration: BoxDecoration(
            //                           color: statusConfig.color.withValues(
            //                             alpha: 0.1,
            //                           ),
            //                           borderRadius: BorderRadius.circular(10),
            //                         ),
            //                         child: Icon(
            //                           statusConfig.icon,
            //                           color: statusConfig.color,
            //                           size: 20,
            //                         ),
            //                       ),
            //                       const SizedBox(width: 16),
            //                       Expanded(
            //                         child: Column(
            //                           crossAxisAlignment:
            //                               CrossAxisAlignment.start,
            //                           children: [
            //                             Text(
            //                               statusConfig.label,
            //                               style: TextStyle(
            //                                 color: statusConfig.color,
            //                                 fontWeight: FontWeight.bold,
            //                                 fontSize: 12,
            //                               ),
            //                             ),
            //                             if ((isPro || isTrial) && daysLeft > 0)
            //                               Text(
            //                                 '${HelperFunctions.convertToBanglaDigits(daysLeft.toString())} ${'days_left'.tr}',
            //                                 style: TextStyle(
            //                                   color: Theme.of(
            //                                     context,
            //                                   ).textTheme.bodyMedium?.color,
            //                                   fontSize: 11,
            //                                   fontWeight: FontWeight.w500,
            //                                 ),
            //                               ),
            //                           ],
            //                         ),
            //                       ),
            //                       if (!isPro)
            //                         ElevatedButton(
            //                           onPressed: () =>
            //                               Get.to(PremiumFeatureView()),
            //                           style: ElevatedButton.styleFrom(
            //                             backgroundColor: statusConfig.color,
            //                             foregroundColor: Colors.white,
            //                             elevation: 0,
            //                             padding: const EdgeInsets.symmetric(
            //                               horizontal: 20,
            //                               vertical: 8,
            //                             ),
            //                             shape: RoundedRectangleBorder(
            //                               borderRadius: BorderRadius.circular(
            //                                 12,
            //                               ),
            //                             ),
            //                           ),
            //                           child: Text(
            //                             'pro_button'.tr,
            //                             style: TextStyle(
            //                               fontWeight: FontWeight.bold,
            //                               fontSize: 12,
            //                               color: Colors.white,
            //                             ),
            //                           ),
            //                         ),
            //                     ],
            //                   ),
            //                 ),
            //               ],
            //             ),
            //           ),
            //         ),
            //       ),
            //     );
            //   },
            // ),

            // Settings Sections
            ...settingsSections.map((section) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      section['title'] as String,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        ...(section['items'] as List<Map<String, dynamic>>)
                            .asMap()
                            .entries
                            .map((entry) {
                              final index = entry.key;
                              final item = entry.value;
                              final isLast =
                                  index ==
                                  (section['items'] as List).length - 1;

                              return _buildListItem(
                                title: item['key'],
                                icon: item['icon'],
                                color: item['color'],
                                onTap: (BuildContext ctx) =>
                                    item['action'](ctx),
                                isLast: isLast,
                                enabled: item['enabled'] ?? true,
                              );
                            }),
                      ],
                    ),
                  ),
                ],
              );
            }),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildListItem({
    required String title,
    required IconData icon,
    required Color color,
    required void Function(BuildContext) onTap,
    required bool isLast,
    bool enabled = true,
  }) {
    final row = InkWell(
      onTap: enabled ? () => onTap(context) : null,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(isLast ? 0 : 12),
        bottom: Radius.circular(isLast ? 12 : 0),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
                  bottom: BorderSide(
                    color: Theme.of(
                      context,
                    ).dividerColor.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: AppColors.textSecondary.withValues(alpha: 0.6),
              size: 20,
            ),
          ],
        ),
      ),
    );
    return enabled ? row : Opacity(opacity: 0.4, child: row);
  }

  void _confirmDeleteData(BuildContext context, bool isPro) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('delete_data_title'.tr),
        content: Text(
          isPro
              ? '${'delete_data_message'.tr}\n\n${'delete_data_pro_note'.tr}'
              : 'delete_data_message'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('cancel'.tr),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _deleteData(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('delete'.tr),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteData(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final deleting = AppDataService.deleteAll(context);
    Get.dialog<void>(
      const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      barrierDismissible: false,
    );
    try {
      await deleting;
      // Rebuilds every screen from the now empty data; also closes the loader.
      Get.offAll(() => const MainView());
      Get.snackbar(
        'success'.tr,
        'delete_data_done'.tr,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      navigator.pop();
      Get.snackbar(
        'error'.tr,
        'delete_data_failed'.tr,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _showThemeOptions(BuildContext context) {
    final provider = context.read<ThemeProvider>();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final current = provider.themeMode.toString().split('.').last;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Text(
                    'appTheme'.tr,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.light_mode),
                  title: Text('light_theme'.tr),
                  trailing: current == 'light'
                      ? Icon(Icons.check, color: AppColors.primaryBlue)
                      : null,
                  onTap: () {
                    provider.setTheme('Light');
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.dark_mode),
                  title: Text('dark_theme'.tr),
                  trailing: current == 'dark'
                      ? Icon(Icons.check, color: AppColors.primaryBlue)
                      : null,
                  onTap: () {
                    provider.setTheme('Dark');
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.brightness_auto),
                  title: Text('system_theme'.tr),
                  trailing: current == 'system'
                      ? Icon(Icons.check, color: AppColors.primaryBlue)
                      : null,
                  onTap: () {
                    provider.setTheme('System');
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageOptions(BuildContext context) {
    final provider = context.read<LanguageTranslatorProvider>();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final isBangla = provider.locale.languageCode == 'bn';
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Text(
                    'appLanguage'.tr,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Text('🇬🇧', style: TextStyle(fontSize: 24)),
                  title: Text('english_lang'.tr),
                  trailing: isBangla
                      ? null
                      : Icon(Icons.check, color: AppColors.primaryBlue),
                  onTap: () {
                    provider.setLocale(const Locale('en', 'US'));
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: const Text('🇧🇩', style: TextStyle(fontSize: 24)),
                  title: Text('bangla_lang'.tr),
                  trailing: isBangla
                      ? Icon(Icons.check, color: AppColors.primaryBlue)
                      : null,
                  onTap: () {
                    provider.setLocale(const Locale('bn', 'BD'));
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
