import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/utils/persian_search.dart';

void main() {
  group('PersianSearch Tests', () {
    test('Normalizes Arabic Yeh and Kaf to Persian equivalents', () {
      // Arabic Yeh: ي -> ی
      expect(PersianSearch.normalize('شير'), 'شیر');
      // Arabic Kaf: ك -> ک
      expect(PersianSearch.normalize('كباب'), 'کباب');
      // Combined
      expect(PersianSearch.normalize('كيك يزدى'), 'کیک یزدی');
    });

    test('Removes ZWNJ and Tatweel', () {
      // ZWNJ in نیم‌رو -> نیمرو
      expect(PersianSearch.normalize('نیم\u200Cرو'), 'نیمرو');
      // Tatweel in قــــورمه -> قورمه
      expect(PersianSearch.normalize('قــــورمه'), 'قورمه');
    });

    test('Removes Arabic diacritics / Harakat', () {
      // خَبَر -> خبر
      expect(PersianSearch.normalize('نَانِ سَنْگَکْ'), 'نان سنگک');
    });

    test('Matches search query regardless of Arabic/Persian letters or ZWNJ', () {
      // User types 'كباب' (Arabic kaf) to search 'کباب برگ'
      expect(PersianSearch.matches('کباب برگ', 'كباب'), isTrue);
      // User types 'قورمه سبزی' (space) to search 'قورمه‌سبزی' (ZWNJ)
      expect(PersianSearch.matches('قورمه‌سبزی', 'قورمه'), isTrue);
      // Case-insensitivity for Latin words
      expect(PersianSearch.matches('Apple Pie', 'apple'), isTrue);
      // Diacritics matching
      expect(PersianSearch.matches('شیر', 'شِیر'), isTrue);
    });
  });
}
