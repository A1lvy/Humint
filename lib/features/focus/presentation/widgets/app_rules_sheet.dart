import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_policy.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Modal bottom sheet to manage blocked apps and allowed exception apps.
class AppRulesSheet extends ConsumerStatefulWidget {
  const AppRulesSheet({
    super.key,
    this.initialTab = 0,
  });

  /// 0 = Diblokir, 1 = Diizinkan (Pengecualian)
  final int initialTab;

  static Future<void> show(
    BuildContext context, {
    int initialTab = 0,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => AppRulesSheet(initialTab: initialTab),
    );
  }

  @override
  ConsumerState<AppRulesSheet> createState() => _AppRulesSheetState();
}

class _AppRulesSheetState extends ConsumerState<AppRulesSheet> {
  late int _selectedTab;
  final _searchController = TextEditingController();
  final _customNameController = TextEditingController();
  final _customPkgController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customNameController.dispose();
    _customPkgController.dispose();
    super.dispose();
  }

  List<InstalledAppInfo> _buildMergedCatalog(
    List<InstalledAppInfo> installed,
    List<FocusAppRule> existingRules,
  ) {
    final byId = <String, InstalledAppInfo>{};

    final installedNames = <String>{};
    for (final app in installed) {
      if (!FocusBlockPolicy.isSystemSafePackage(app.packageId)) {
        byId[app.packageId] = app;
        installedNames.add(app.appName.trim().toLowerCase());
      }
    }

    // Include curated presets only when OS did not already return a matching
    // installed app (prevents phantom regional package duplicates like TikTok).
    for (final preset in [
      ...kCuratedDistractingApps,
      ...kCuratedStudyExceptionApps,
    ]) {
      if (installed.isNotEmpty &&
          installedNames.contains(preset.appName.trim().toLowerCase())) {
        continue;
      }
      byId.putIfAbsent(preset.packageId, () => preset);
    }

    // Include any custom rules user previously added
    for (final rule in existingRules) {
      byId.putIfAbsent(
        rule.packageId,
        () => InstalledAppInfo(
          packageId: rule.packageId,
          appName: rule.appName,
          category: 'Kustom',
        ),
      );
    }

    final list = byId.values.toList()
      ..sort((a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()));
    return list;
  }

  Future<void> _addCustomApp() async {
    final name = _customNameController.text.trim();
    if (name.isEmpty) return;

    final rawPkg = _customPkgController.text.trim();
    final packageId = rawPkg.isNotEmpty
        ? rawPkg
        : 'custom.${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';

    final targetType = _selectedTab == 0
        ? FocusAppRuleType.blocked
        : FocusAppRuleType.allowedException;

    await ref.read(focusControllerProvider.notifier).setAppRule(
          InstalledAppInfo(
            packageId: packageId,
            appName: name,
            category: 'Kustom',
          ),
          targetType,
        );

    _customNameController.clear();
    _customPkgController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final reduceGlass = ref.watch(settingsProvider).reduceGlass;

    final controllerState = ref.watch(focusControllerProvider);
    final rules = ref.watch(focusAppRulesProvider).valueOrNull ?? const [];
    final ruleMap = {for (final r in rules) r.packageId: r};

    final allApps = _buildMergedCatalog(controllerState.installedApps, rules);
    final q = _searchQuery.trim().toLowerCase();
    final filteredApps = allApps.where((app) {
      if (q.isEmpty) return true;
      return app.appName.toLowerCase().contains(q) ||
          app.packageId.toLowerCase().contains(q);
    }).toList();

    final targetType = _selectedTab == 0
        ? FocusAppRuleType.blocked
        : FocusAppRuleType.allowedException;

    return FractionallySizedBox(
      heightFactor: 0.88,
      child: GlassSurface(
        variant: GlassVariant.sheet,
        reduceGlass: reduceGlass,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: inkMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Aturan Aplikasi',
                    style: AppTextTheme.title(color: ink),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(PhosphorIconsRegular.x, color: inkMuted, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Segmented Tab Bar
            Row(
              children: [
                Expanded(
                  child: _TabPill(
                    label: 'Diblokir',
                    isSelected: _selectedTab == 0,
                    accent: AppColors.ember,
                    ink: ink,
                    isDark: isDark,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TabPill(
                    label: 'Diizinkan (Pengecualian)',
                    isSelected: _selectedTab == 1,
                    accent: AppColors.subjectSage,
                    ink: ink,
                    isDark: isDark,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Precedence / System Safe Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: (targetType == FocusAppRuleType.allowedException
                        ? AppColors.subjectSage
                        : AppColors.ember)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                targetType == FocusAppRuleType.blocked
                    ? 'Aplikasi yang ditandai Diblokir akan ditahan selama sesi fokus (kecuali masuk daftar Pengecualian).'
                    : 'Pengecualian selalu diizinkan saat sesi fokus. Humint, Telepon/Darurat, dan Sistem selalu aman.',
                style: AppTextTheme.meta(color: inkMuted).copyWith(fontSize: 11),
              ),
            ),
            const SizedBox(height: 10),

            // Search bar
            TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: AppTextTheme.body(color: ink),
              decoration: InputDecoration(
                hintText: 'Cari nama aplikasi...',
                hintStyle: AppTextTheme.body(color: inkMuted),
                prefixIcon: Icon(
                  PhosphorIconsRegular.magnifyingGlass,
                  size: 18,
                  color: inkMuted,
                ),
                filled: true,
                fillColor: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.03),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // App list
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: filteredApps.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final app = filteredApps[index];
                  final existing = ruleMap[app.packageId];
                  final isSelectedForCurrentTab = existing?.ruleType == targetType;
                  final otherTabLabel = existing != null && !isSelectedForCurrentTab
                      ? (existing.isBlocked
                          ? 'Sedang diblokir'
                          : 'Sedang diizinkan')
                      : app.category;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : Colors.black.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.appName,
                                style: AppTextTheme.taskTitle(color: ink)
                                    .copyWith(fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$otherTabLabel · ${app.packageId}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextTheme.meta(color: inkMuted)
                                    .copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: isSelectedForCurrentTab,
                          activeTrackColor: targetType == FocusAppRuleType.blocked
                              ? AppColors.ember
                              : AppColors.subjectSage,
                          onChanged: (checked) async {
                            final notifier =
                                ref.read(focusControllerProvider.notifier);
                            if (checked) {
                              await notifier.setAppRule(app, targetType);
                            } else {
                              await notifier.removeAppRule(app.packageId);
                            }
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Add custom app row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customNameController,
                    style: AppTextTheme.body(color: ink),
                    decoration: InputDecoration(
                      hintText: 'Tambah aplikasi kustom...',
                      hintStyle: AppTextTheme.meta(color: inkMuted),
                      filled: true,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.03),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addCustomApp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: targetType == FocusAppRuleType.blocked
                        ? AppColors.ember
                        : AppColors.subjectSage,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text('Tambah'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.isSelected,
    required this.accent,
    required this.ink,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color accent;
  final Color ink;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.16)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.04)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextTheme.label(color: isSelected ? accent : ink),
        ),
      ),
    );
  }
}
