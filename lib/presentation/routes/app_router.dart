import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/presentation/common/responsive_shell.dart';
import 'package:spoonful/presentation/screens/food/custom_food_editor_screen.dart';
import 'package:spoonful/presentation/screens/food/custom_foods_screen.dart';
import 'package:spoonful/presentation/screens/food/food_search_screen.dart';
import 'package:spoonful/presentation/screens/history/history_screen.dart';
import 'package:spoonful/presentation/screens/settings/settings_screen.dart';
import 'package:spoonful/presentation/screens/today/today_screen.dart';
import 'package:spoonful/presentation/screens/weight/weight_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/today',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return ResponsiveShell(
          child: Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.today_outlined),
                  selectedIcon: Icon(Icons.today_rounded),
                  label: AppStrings.navToday,
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: AppStrings.navHistory,
                ),
                NavigationDestination(
                  icon: Icon(Icons.monitor_weight_outlined),
                  selectedIcon: Icon(Icons.monitor_weight_rounded),
                  label: AppStrings.navWeight,
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: AppStrings.navSettings,
                ),
              ],
            ),
          ),
        );
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/today',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: TodayScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/history',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: HistoryScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/weight',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: WeightScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: SettingsScreen(),
              ),
            ),
          ],
        ),
      ],
    ),
    // Pushed sub-routes (outside bottom navigation bar)
    GoRoute(
      path: '/foods',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        int? mealId;
        String? mealTitle;
        if (state.extra is Map<String, dynamic>) {
          final map = state.extra as Map<String, dynamic>;
          mealId = map['mealId'] as int?;
          mealTitle = map['mealTitle'] as String?;
        } else if (state.extra is int) {
          mealId = state.extra as int;
        }
        return ResponsiveShell(
          child: FoodSearchScreen(
            mealId: mealId,
            mealTitle: mealTitle,
          ),
        );
      },
    ),
    GoRoute(
      path: '/foods/custom',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        return const ResponsiveShell(
          child: CustomFoodsScreen(),
        );
      },
      routes: [
        GoRoute(
          path: 'edit',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final food = state.extra is FoodWithUnits
                ? state.extra as FoodWithUnits
                : null;
            return ResponsiveShell(
              child: CustomFoodEditorScreen(initialFood: food),
            );
          },
        ),
      ],
    ),
  ],
);
