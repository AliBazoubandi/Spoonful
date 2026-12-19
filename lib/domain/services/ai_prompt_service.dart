import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/domain/services/csv_export_service.dart';

class AiPromptService {
  AiPromptService._();

  static const List<String> samplePrompts = [
    'رژیم غذایی مرا در این بازه تحلیل کن و نقاط قوت و ضعف را بگو.',
    'چطور مصرف پروتئینم را با غذاهای ایرانی و بدون افزایش کالری بالا ببرم؟',
    'بر اساس این اطلاعات، برای هفته آینده من یک برنامه غذایی ایرانی پیشنهاد بده.',
    'بهترین میان‌وعده‌های سیرکننده ایرانی مناسب با ماکروهای من چیست؟',
    'آیا تنوع غذایی و تعادل ریزمغذی‌ها در برنامه من مناسب است؟',
  ];

  /// Generates structured Markdown text tailored for LLM prompt context
  static String generatePromptMarkdown({
    required UserSettingsEntity settings,
    required List<MealEntity> meals,
    required List<WeightEntryEntity> weightEntries,
    required ExportPeriod period,
    String? customQuestion,
  }) {
    final buffer = StringBuffer();

    // 1. Header
    buffer.writeln('# اطلاعات رژیم غذایی و ثبت‌های من — برنامه قاشق سرپر (Spoonful)');
    buffer.writeln();
    buffer.writeln('من اطلاعات تغذیه و وزنم را از برنامه «قاشق سرپر» استخراج کرده‌ام. لطفاً بر اساس اطلاعات زیر، به عنوان یک متخصص تغذیه و مربی رژیم غذایی پاسخ مرا بدهید:');
    buffer.writeln();

    // 2. Profile & Goals
    buffer.writeln('## ۱. مشخصات فردی و اهداف روزانه');
    if (settings.userName != null && settings.userName!.isNotEmpty) {
      buffer.writeln('- **نام**: ${settings.userName}');
    }
    if (settings.userAge != null) {
      buffer.writeln('- **سن**: ${settings.userAge} سال');
    }
    if (settings.userSex != null) {
      final sexStr = settings.userSex == 'male' ? 'آقا' : (settings.userSex == 'female' ? 'خانم' : settings.userSex!);
      buffer.writeln('- **جنسیت**: $sexStr');
    }
    if (settings.userHeightCm != null) {
      buffer.writeln('- **قد**: ${settings.userHeightCm!.toStringAsFixed(0)} سانتی‌متر');
    }

    final sortedWeights = List<WeightEntryEntity>.from(weightEntries)
      ..sort((a, b) => a.date.compareTo(b.date));

    final latestWeight = sortedWeights.isNotEmpty ? sortedWeights.last.weightKg : null;
    if (latestWeight != null) {
      buffer.writeln('- **وزن فعلی**: ${latestWeight.toStringAsFixed(1)} کیلوگرم');
    }
    if (settings.goalWeightKg != null) {
      buffer.writeln('- **وزن هدف**: ${settings.goalWeightKg!.toStringAsFixed(1)} کیلوگرم');
    }

    final kcalGoal = settings.dailyKcalGoal;
    if (kcalGoal != null && kcalGoal > 0) {
      buffer.writeln('- **هدف کالری روزانه**: ${kcalGoal.toStringAsFixed(0)} کیلوکالری');
    }
    final macroGoals = <String>[];
    if (settings.proteinGoalG != null) {
      macroGoals.add('پروتئین ${settings.proteinGoalG!.toStringAsFixed(0)} گرم');
    }
    if (settings.carbsGoalG != null) {
      macroGoals.add('کربوهیدرات ${settings.carbsGoalG!.toStringAsFixed(0)} گرم');
    }
    if (settings.fatGoalG != null) {
      macroGoals.add('چربی ${settings.fatGoalG!.toStringAsFixed(0)} گرم');
    }
    if (macroGoals.isNotEmpty) {
      buffer.writeln('- **اهداف درشت‌مغذی‌ها**: ${macroGoals.join(' | ')}');
    }
    buffer.writeln();

    // 3. Period Performance Summary
    buffer.writeln('## ۲. خلاصه عملکرد در بازه (${period.label})');
    final mealsByDate = <String, List<MealEntity>>{};
    for (final meal in meals) {
      mealsByDate.putIfAbsent(meal.date, () => []).add(meal);
    }

    final activeDays = mealsByDate.length;
    double sumKcal = 0;
    double sumP = 0;
    double sumC = 0;
    double sumF = 0;

    for (final dayMeals in mealsByDate.values) {
      for (final m in dayMeals) {
        sumKcal += m.totalKcal;
        sumP += m.totalProtein;
        sumC += m.totalCarbs;
        sumF += m.totalFat;
      }
    }

    final avgKcal = activeDays > 0 ? sumKcal / activeDays : 0.0;
    final avgP = activeDays > 0 ? sumP / activeDays : 0.0;
    final avgC = activeDays > 0 ? sumC / activeDays : 0.0;
    final avgF = activeDays > 0 ? sumF / activeDays : 0.0;

    buffer.writeln('- **تعداد روزهای ثبت‌شده**: $activeDays روز');
    if (kcalGoal != null && kcalGoal > 0) {
      buffer.writeln('- **میانگین کالری روزانه**: ${avgKcal.toStringAsFixed(0)} کیلوکالری (هدف: ${kcalGoal.toStringAsFixed(0)})');
    } else {
      buffer.writeln('- **میانگین کالری روزانه**: ${avgKcal.toStringAsFixed(0)} کیلوکالری');
    }
    buffer.writeln('- **میانگین پروتئین روزانه**: ${avgP.toStringAsFixed(1)} گرم');
    buffer.writeln('- **میانگین کربوهیدرات روزانه**: ${avgC.toStringAsFixed(1)} گرم');
    buffer.writeln('- **میانگین چربی روزانه**: ${avgF.toStringAsFixed(1)} گرم');
    buffer.writeln();

    // 4. Meals Breakdown Table
    buffer.writeln('## ۳. جدول ریز وعده‌ها و اقلام مصرف‌شده');
    if (meals.isEmpty) {
      buffer.writeln('در این بازه وعده‌ای ثبت نشده است.');
    } else {
      buffer.writeln('| تاریخ شمسی | وعده | خوراکی‌ها و مقادیر | کالری | پروتئین | کربوهیدرات | چربی |');
      buffer.writeln('| :--- | :--- | :--- | :--- | :--- | :--- | :--- |');

      for (final meal in meals) {
        final jalali = JalaliUtils.fromIsoDate(meal.date);
        final jalaliStr = JalaliUtils.formatShortDate(jalali);

        final itemsSummary = meal.items.map((i) {
          final q = i.quantity % 1 == 0 ? i.quantity.toInt().toString() : i.quantity.toStringAsFixed(1);
          final cleanFood = _escapeMarkdownCell(i.foodNameSnapshot);
          final cleanUnit = _escapeMarkdownCell(i.unitLabel);
          return '$cleanFood ($q $cleanUnit)';
        }).join(' + ');

        final cleanTitle = _escapeMarkdownCell(meal.title);
        buffer.writeln(
          '| $jalaliStr | $cleanTitle | $itemsSummary | ${meal.totalKcal.toStringAsFixed(0)} | ${meal.totalProtein.toStringAsFixed(1)} | ${meal.totalCarbs.toStringAsFixed(1)} | ${meal.totalFat.toStringAsFixed(1)} |',
        );
      }
    }
    buffer.writeln();

    // 5. Weight Log Table
    buffer.writeln('## ۴. تاریخچه و روند تغییرات وزن');
    if (sortedWeights.isEmpty) {
      buffer.writeln('در این بازه وزنی ثبت نشده است.');
    } else {
      buffer.writeln('| تاریخ شمسی | وزن (کیلوگرم) | یادداشت |');
      buffer.writeln('| :--- | :--- | :--- |');

      for (final w in sortedWeights) {
        final cleanNote = w.note != null ? _escapeMarkdownCell(w.note!) : '—';
        buffer.writeln(
          '| ${w.formattedShortDate} | ${w.weightKg.toStringAsFixed(1)} | $cleanNote |',
        );
      }
    }
    buffer.writeln();

    // 6. User Prompt / Question
    buffer.writeln('## ۵. درخواست از شما');
    if (customQuestion != null && customQuestion.trim().isNotEmpty) {
      buffer.writeln(customQuestion.trim());
    } else {
      buffer.writeln('لطفاً وضعیت کلی رژیم مرا ارزیابی کنید، تطابق آن با اهدافم را بسنجید، و ۳ پیشنهاد کلیدی و عملی برای بهتر شدن وضعیت تغذیه و رسیدن به هدفم ارائه دهید.');
    }

    return buffer.toString();
  }

  static String _escapeMarkdownCell(String text) {
    return text
        .replaceAll('|', r'\|')
        .replaceAll('\r\n', ' ')
        .replaceAll('\n', ' ')
        .replaceAll('\r', ' ')
        .trim();
  }
}
