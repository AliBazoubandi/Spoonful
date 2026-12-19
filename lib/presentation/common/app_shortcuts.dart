import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';

// Intents
class AddMealIntent extends Intent {
  const AddMealIntent();
}

class SearchFoodIntent extends Intent {
  const SearchFoodIntent();
}

class ResetTodayIntent extends Intent {
  const ResetTodayIntent();
}

class PreviousDayIntent extends Intent {
  const PreviousDayIntent();
}

class NextDayIntent extends Intent {
  const NextDayIntent();
}

class ToggleThemeIntent extends Intent {
  const ToggleThemeIntent();
}

class ShowShortcutsHelpIntent extends Intent {
  const ShowShortcutsHelpIntent();
}

/// Global desktop keyboard shortcuts definitions and bindings
class AppShortcuts {
  AppShortcuts._();

  static final Map<ShortcutActivator, Intent> defaultShortcuts = {
    // Ctrl+N / Cmd+N -> Add Meal
    const SingleActivator(LogicalKeyboardKey.keyN, control: true):
        const AddMealIntent(),
    const SingleActivator(LogicalKeyboardKey.keyN, meta: true):
        const AddMealIntent(),

    // Ctrl+F / Cmd+F -> Search Foods
    const SingleActivator(LogicalKeyboardKey.keyF, control: true):
        const SearchFoodIntent(),
    const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
        const SearchFoodIntent(),

    // Ctrl+T / Cmd+T -> Reset to Today
    const SingleActivator(LogicalKeyboardKey.keyT, control: true):
        const ResetTodayIntent(),
    const SingleActivator(LogicalKeyboardKey.keyT, meta: true):
        const ResetTodayIntent(),

    // Ctrl+ArrowRight / Ctrl+ArrowLeft -> Day Navigation
    const SingleActivator(LogicalKeyboardKey.arrowRight, control: true):
        const PreviousDayIntent(),
    const SingleActivator(LogicalKeyboardKey.arrowLeft, control: true):
        const NextDayIntent(),

    // Ctrl+D / Cmd+D -> Toggle Theme
    const SingleActivator(LogicalKeyboardKey.keyD, control: true):
        const ToggleThemeIntent(),
    const SingleActivator(LogicalKeyboardKey.keyD, meta: true):
        const ToggleThemeIntent(),

    // Ctrl+/ or F1 -> Show Shortcuts Help Dialog
    const SingleActivator(LogicalKeyboardKey.slash, control: true):
        const ShowShortcutsHelpIntent(),
    const SingleActivator(LogicalKeyboardKey.f1):
        const ShowShortcutsHelpIntent(),
  };

  /// Displays the interactive Keyboard Shortcuts cheat sheet
  static void showHelpDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          ),
          title: const Row(
            children: [
              Icon(Icons.keyboard_rounded, color: AppColors.accentSaffron),
              SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text('کلیدهای میانبر کیبورد (دسکتاپ)'),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildShortcutRow(context, 'ثبت وعده غذایی جدید', 'Ctrl + N', isDark),
                _buildShortcutRow(context, 'جستجوی بانک غذاها', 'Ctrl + F', isDark),
                _buildShortcutRow(context, 'بازگشت به تاریخ امروز', 'Ctrl + T', isDark),
                _buildShortcutRow(context, 'روز بعد / روز قبل', 'Ctrl + ◀ / ▶', isDark),
                _buildShortcutRow(context, 'تغییر پوسته شب / روز', 'Ctrl + D', isDark),
                _buildShortcutRow(context, 'راهنمای کلیدهای میانبر', 'Ctrl + / یا F1', isDark),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('متوجه شدم'),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildShortcutRow(
    BuildContext context,
    String label,
    String keys,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF322E2B) : const Color(0xFFEAE5DE),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark ? const Color(0xFF4A443E) : const Color(0xFFD6CFC6),
              ),
            ),
            child: Text(
              keys,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
