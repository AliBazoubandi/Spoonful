import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/core/utils/persian_search.dart';
import 'package:spoonful/domain/models/food_models.dart';

/// A single parsed clause from an offline Persian quick-add phrase.
class ParsedFoodClause {
  final String rawText;
  final double quantity;
  final FoodUnitType? unitType;
  final String foodQuery;
  final List<FoodWithUnits> candidates;
  final FoodWithUnits? bestMatch;

  const ParsedFoodClause({
    required this.rawText,
    required this.quantity,
    required this.unitType,
    required this.foodQuery,
    required this.candidates,
    required this.bestMatch,
  });

  bool get hasMatch => bestMatch != null;
  bool get isAmbiguous => candidates.length > 1;
}

/// Offline rule-based Persian natural-language meal parser.
/// Handles phrases like «۲ قاشق برنج و ۱۰۰ گرم مرغ» or «3 عدد خرما».
class PersianNlParser {
  PersianNlParser._();

  static final List<_UnitAlias> _unitAliases = [
    _UnitAlias('قاشق غذاخوری', FoodUnitType.tablespoon),
    _UnitAlias('قاشق غذا خوری', FoodUnitType.tablespoon),
    _UnitAlias('قاشق چایخوری', FoodUnitType.teaspoon),
    _UnitAlias('قاشق چای خوری', FoodUnitType.teaspoon),
    _UnitAlias('قاشق مرباخوری', FoodUnitType.teaspoon),
    _UnitAlias('قاشق سرو', FoodUnitType.servingSpoon),
    _UnitAlias('کفگیر', FoodUnitType.servingSpoon),
    _UnitAlias('قاشق', FoodUnitType.tablespoon),
    _UnitAlias('گرم', FoodUnitType.gram),
    _UnitAlias('گرمی', FoodUnitType.gram),
    _UnitAlias('عدد', FoodUnitType.piece),
    _UnitAlias('دانه', FoodUnitType.piece),
    _UnitAlias('دونه', FoodUnitType.piece),
    _UnitAlias('تکه', FoodUnitType.piece),
    _UnitAlias('تیکه', FoodUnitType.piece),
    _UnitAlias('برش', FoodUnitType.piece),
    _UnitAlias('سیخ', FoodUnitType.piece),
    _UnitAlias('لیوان', FoodUnitType.piece),
    _UnitAlias('فنجان', FoodUnitType.piece),
    _UnitAlias('بشقاب', FoodUnitType.sizeM),
    _UnitAlias('کاسه', FoodUnitType.sizeM),
    _UnitAlias('کوچک', FoodUnitType.sizeS),
    _UnitAlias('متوسط', FoodUnitType.sizeM),
    _UnitAlias('بزرگ', FoodUnitType.sizeL),
    _UnitAlias('g', FoodUnitType.gram),
  ];

  static final Map<String, double> _wordNumbers = {
    'نصف': 0.5,
    'نیم': 0.5,
    'یک': 1.0,
    'یه': 1.0,
    'دو': 2.0,
    'سه': 3.0,
    'چهار': 4.0,
    'پنج': 5.0,
    'شش': 6.0,
    'هفت': 7.0,
    'هشت': 8.0,
    'نه': 9.0,
    'ده': 10.0,
  };

  /// Splits a multi-food sentence and matches each clause against [foods].
  static List<ParsedFoodClause> parse(
    String input,
    List<FoodWithUnits> foods,
  ) {
    final cleaned = input.trim();
    if (cleaned.isEmpty) return const [];

    // Split on Persian comma, English comma, newline, "+", or standalone "و"
    // (preserving "و نیم" / "و نصف" fractional quantities; \b doesn't match Persian chars).
    final parts = cleaned
        .split(RegExp(r'\s*(?:،|,|\+|\n|\s+و\s+(?!(?:نیم|نصف)(?:\s|$)))\s*'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    final results = <ParsedFoodClause>[];
    for (final part in parts) {
      results.add(_parseClause(part, foods));
    }
    return results;
  }

  static ParsedFoodClause _parseClause(
    String raw,
    List<FoodWithUnits> foods,
  ) {
    // Normalize digits first
    var working = raw
        .replaceAllMapped(RegExp(r'[۰-۹٠-٩]'), (m) => PersianDigits.normalizeInput(m.group(0)!))
        .replaceAll('٫', '.')
        .trim();

    double quantity = 1.0;
    FoodUnitType? unitType;

    // 1. Check numeric prefix (e.g. "2.5 قاشق برنج" or "100g مرغ")
    final numMatch = RegExp(r'^(\d+(?:\.\d+)?)\s*').firstMatch(working);
    if (numMatch != null) {
      quantity = double.tryParse(numMatch.group(1)!) ?? 1.0;
      working = working.substring(numMatch.end).trim();
    } else {
      // Check Persian number words ("دو قاشق", "نصف نان")
      for (final entry in _wordNumbers.entries) {
        final pattern = RegExp('^${RegExp.escape(entry.key)}\\s+');
        final m = pattern.firstMatch(working);
        if (m != null) {
          quantity = entry.value;
          working = working.substring(m.end).trim();
          break;
        }
      }
    }

    // Check for "و نیم" after integer ("یک و نیم قاشق" / "2 و نیم")
    final halfMatch = RegExp(r'^و\s*(?:نیم|نصف)\s+').firstMatch(working);
    if (halfMatch != null) {
      quantity += 0.5;
      working = working.substring(halfMatch.end).trim();
    }

    // 2. Match unit alias at start of remaining string
    final normWorking = PersianSearch.normalize(working);
    for (final alias in _unitAliases) {
      final normAlias = PersianSearch.normalize(alias.phrase);
      if (normWorking == normAlias ||
          normWorking.startsWith('$normAlias ')) {
        unitType = alias.unit;
        final stripped = normWorking.substring(normAlias.length).trim();
        working = stripped;
        break;
      }
    }

    final query = PersianSearch.normalize(working.isEmpty ? raw : working);
    final candidates = _matchFoods(query, foods);
    final best = candidates.isNotEmpty ? candidates.first : null;

    // Default unit when parser didn't see one explicitly
    final resolvedUnit = unitType ?? best?.food.defaultUnitType;

    return ParsedFoodClause(
      rawText: raw,
      quantity: quantity > 0 ? quantity : 1.0,
      unitType: resolvedUnit,
      foodQuery: query,
      candidates: candidates,
      bestMatch: best,
    );
  }

  static List<FoodWithUnits> _matchFoods(
    String normalizedQuery,
    List<FoodWithUnits> foods,
  ) {
    if (normalizedQuery.isEmpty) return const [];
    final tokens = normalizedQuery
        .split(' ')
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return const [];

    final scored = <(FoodWithUnits, int)>[];
    for (final item in foods) {
      final nameNorm = PersianSearch.normalize(item.food.nameFa);
      if (nameNorm == normalizedQuery) {
        scored.add((item, 100));
        continue;
      }
      if (nameNorm.startsWith(normalizedQuery)) {
        scored.add((item, 85));
        continue;
      }
      if (nameNorm.contains(normalizedQuery)) {
        scored.add((item, 70));
        continue;
      }
      final allTokensMatch = tokens.every(nameNorm.contains);
      if (allTokensMatch) {
        scored.add((item, 55));
      }
    }

    scored.sort((a, b) {
      final scoreCmp = b.$2.compareTo(a.$2);
      if (scoreCmp != 0) return scoreCmp;
      if (a.$1.food.isFavorite != b.$1.food.isFavorite) {
        return a.$1.food.isFavorite ? -1 : 1;
      }
      return a.$1.food.nameFa.length.compareTo(b.$1.food.nameFa.length);
    });

    return scored.take(5).map((e) => e.$1).toList();
  }
}

class _UnitAlias {
  final String phrase;
  final FoodUnitType unit;
  const _UnitAlias(this.phrase, this.unit);
}
