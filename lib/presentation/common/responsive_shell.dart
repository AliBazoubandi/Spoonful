import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/presentation/common/app_shortcuts.dart';
import 'package:spoonful/presentation/screens/meals/add_meal_sheet.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/theme_provider.dart';

/// Responsive wrapper: phone-sized layout by default;
/// on wide windows (desktop/tablet), centers the content in a max-width column.
/// Also enforces strict RTL Directionality and handles desktop keyboard shortcuts.
class ResponsiveShell extends ConsumerWidget {
  final Widget child;

  const ResponsiveShell({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final outerBg = isDark ? const Color(0xFF131214) : const Color(0xFFF0EBE3);

    final shortcutsWidget = Shortcuts(
      shortcuts: AppShortcuts.defaultShortcuts,
      child: Actions(
        actions: {
          AddMealIntent: CallbackAction<AddMealIntent>(
            onInvoke: (_) {
              final isoDate = ref.read(selectedIsoDateProvider);
              AddMealSheet.show(context, dateIso: isoDate);
              return null;
            },
          ),
          SearchFoodIntent: CallbackAction<SearchFoodIntent>(
            onInvoke: (_) {
              context.push('/foods');
              return null;
            },
          ),
          ResetTodayIntent: CallbackAction<ResetTodayIntent>(
            onInvoke: (_) {
              ref.read(selectedDateProvider.notifier).state = JalaliUtils.now();
              return null;
            },
          ),
          PreviousDayIntent: CallbackAction<PreviousDayIntent>(
            onInvoke: (_) {
              final current = ref.read(selectedDateProvider);
              ref.read(selectedDateProvider.notifier).state = current.addDays(-1);
              return null;
            },
          ),
          NextDayIntent: CallbackAction<NextDayIntent>(
            onInvoke: (_) {
              final current = ref.read(selectedDateProvider);
              ref.read(selectedDateProvider.notifier).state = current.addDays(1);
              return null;
            },
          ),
          ToggleThemeIntent: CallbackAction<ToggleThemeIntent>(
            onInvoke: (_) {
              ref.read(themeModeProvider.notifier).toggleTheme(
                    currentBrightness: Theme.of(context).brightness,
                  );
              return null;
            },
          ),
          ShowShortcutsHelpIntent: CallbackAction<ShowShortcutsHelpIntent>(
            onInvoke: (_) {
              AppShortcuts.showHelpDialog(context);
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: child,
        ),
      ),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > AppDimensions.maxContentWidth;

          if (isWide) {
            // Center the phone/tablet layout on desktop
            return Container(
              color: outerBg,
              child: Stack(
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppDimensions.maxContentWidth,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.1),
                              blurRadius: 28,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: shortcutsWidget,
                      ),
                    ),
                  ),

                  // Desktop keyboard shortcut indicator in corner
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => AppShortcuts.showHelpDialog(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF262320) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                            border: Border.all(
                              color: AppColors.accentSaffron.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.keyboard_rounded,
                                size: 16,
                                color: AppColors.accentSaffron,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'کلیدهای میانبر (Ctrl + /)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Mobile full-width
          return shortcutsWidget;
        },
      ),
    );
  }
}
