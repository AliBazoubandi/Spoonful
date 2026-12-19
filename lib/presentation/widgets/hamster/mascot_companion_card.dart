import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/widgets/hamster/hamster_mascot.dart';

class MascotCompanionCard extends StatefulWidget {
  final DailyTotals totals;
  final UserSettingsEntity settings;
  final VoidCallback? onAddMeal;

  const MascotCompanionCard({
    super.key,
    required this.totals,
    required this.settings,
    this.onAddMeal,
  });

  @override
  State<MascotCompanionCard> createState() => _MascotCompanionCardState();
}

class _MascotCompanionCardState extends State<MascotCompanionCard> {
  bool _showingTip = false;
  int _tipIndex = 0;

  static const List<String> _encouragingTips = [
    'قاشق سرپر یا معمولی؟ مهم ثبت دقیق و مداومه 🥄',
    'نوشیدن یک لیوان آب قبل غذا اشتها رو متعادل می‌کنه 💧',
    'پروتئین بهت حس سیری طولانی‌تر میده 🥚',
    'آهسته جویدن به مغز فرصت میده پیام سیری رو دریافت کنه 🧠',
    'سبزیجات تازه فیبر بدنت رو تأمین می‌کنن 🥗',
    'استمرار کوچک روزانه نتایج شگفت‌انگیز می‌سازه! ⭐',
    'پیاده‌روی سبک بعد از غذا به هضم و تنظیم قند خون کمک می‌کنه 🚶',
    'خواب کافی روی ترشح هورمون‌های گرسنگی و سیری تأثیر مستقیم داره 😴',
  ];

  static const double underBudgetRatio = 0.85;
  static const double overBudgetRatio = 1.05;

  HamsterMood get _mood {
    if (widget.totals.totalKcal == 0) {
      return HamsterMood.hungry;
    }
    if (!widget.settings.hasGoals) {
      return HamsterMood.eating;
    }
    final kcalGoal = widget.settings.dailyKcalGoal!;
    final ratio = widget.totals.totalKcal / kcalGoal;
    if (ratio < underBudgetRatio) {
      return HamsterMood.eating;
    } else if (ratio <= overBudgetRatio) {
      return HamsterMood.satisfied;
    } else {
      return HamsterMood.overBudget;
    }
  }

  String get _persianStatusMessage {
    if (widget.totals.totalKcal == 0) {
      return 'هنوز چیزی ثبت نکردی! روی دکمه افزودن وعده بزن تا قاشقت رو پر کنیم 🥄';
    }
    if (!widget.settings.hasGoals) {
      return 'خوراکی امروز ثبت شد! برای دیدن پیشرفت روزانه، یک هدف کالری تنظیم کن 🎯';
    }
    final kcalGoal = widget.settings.dailyKcalGoal!;
    final remaining = kcalGoal - widget.totals.totalKcal;
    switch (_mood) {
      case HamsterMood.hungry:
        return 'هنوز چیزی ثبت نکردی! روی دکمه افزودن وعده بزن تا قاشقت رو پر کنیم 🥄';
      case HamsterMood.eating:
        return 'عالی داری پیش میری! هنوز ${PersianDigits.formatCalories(remaining)} کالری تا هدف داری 💪';
      case HamsterMood.satisfied:
        return 'آفرین! کالری امروزت دقیقاً در تعادل ایده‌آل قرار گرفته ✨';
      case HamsterMood.overBudget:
        return 'امروز کمی بیشتر شد، اما هیچ اشکالی نداره! تعادل هفتگی مهمه، به خودت سخت نگیر 🌱';
      case HamsterMood.celebrating:
        return 'فوق‌العاده بود! هدف رو زدی 🏆';
    }
  }

  void _nextTip() {
    setState(() {
      if (!_showingTip) {
        _showingTip = true;
      } else {
        _tipIndex = (_tipIndex + 1) % _encouragingTips.length;
      }
    });
  }

  void _toggleBackToStatus() {
    setState(() {
      _showingTip = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mood = _mood;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _nextTip,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.sm + 2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Interactive Animated Hamster (stays neat & non-overlapping)
                HamsterMascot(
                  mood: _showingTip ? HamsterMood.eating : mood,
                  size: 64,
                  showSpeechBubble: false,
                  enableTapBubble: false,
                  onTap: _nextTip,
                ),
                const SizedBox(width: AppDimensions.md),

                // In-Card Message & Quote Area
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _showingTip
                        ? _buildTipView(context, isDark)
                        : _buildStatusView(context, isDark),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusView(BuildContext context, bool isDark) {
    return Column(
      key: const ValueKey('status_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              'همستر قاشق سرپر',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentSaffron,
                  ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accentSaffron.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('💡 ', style: TextStyle(fontSize: 10)),
                  Text(
                    'نکته روز',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.accentSaffron : AppColors.primaryDark,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          _persianStatusMessage,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
                height: 1.45,
              ),
        ),
      ],
    );
  }

  Widget _buildTipView(BuildContext context, bool isDark) {
    return Column(
      key: ValueKey('tip_view_$_tipIndex'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(
              Icons.format_quote_rounded,
              size: 15,
              color: AppColors.accentSaffron,
            ),
            const SizedBox(width: 4),
            Text(
              'نکته همستر',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentSaffron,
                  ),
            ),
            const Spacer(),
            // Next tip button
            InkWell(
              onTap: _nextTip,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.accentSaffron.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'بعدی ↻',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.accentSaffron : AppColors.primaryDark,
                      ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            // Close / Return to status button
            InkWell(
              onTap: _toggleBackToStatus,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(2.0),
                child: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.surfaceSubtleDark
                : const Color(0xFFFFF9EE),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.accentSaffron.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            _encouragingTips[_tipIndex],
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : const Color(0xFF3D2D1E),
                  height: 1.4,
                ),
          ),
        ),
      ],
    );
  }
}
