/// Centralized Persian localization strings for Spoonful (قاشق سرپر)
/// All strings live here. No hardcoded strings in widgets.
class AppStrings {
  AppStrings._();

  // App Identity
  static const String appName = 'قاشق سرپر';
  static const String appEnglishName = 'Spoonful';
  static const String appTagline = 'ثبت کالری و ماکرو با قاشق و گرم';

  // Navigation Items
  static const String navToday = 'امروز';
  static const String navHistory = 'تاریخچه';
  static const String navWeight = 'وزن';
  static const String navSettings = 'تنظیمات';

  // Today Screen
  static const String today = 'امروز';
  static const String yesterday = 'دیروز';
  static const String tomorrow = 'فردا';
  static const String eaten = 'مصرف‌شده';
  static const String goal = 'هدف';
  static const String remaining = 'باقیمانده';
  static const String kcalUnit = 'کیلوکالری';
  static const String kcalShort = 'کالری';
  static const String setGoalPrompt = 'هنوز هدفی تعیین نکردید. برای شروع روی دکمه زیر بزنید!';
  static const String setGoalButton = 'تعیین هدف کالری';
  static const String overGoalGentle = 'کمی بیشتر از هدف مصرف شد، نوش جان!';
  static const String onTrack = 'عالی پیش می‌ری!';
  static const String addMeal = 'افزودن وعده';
  static const String emptyDayTitle = 'امروز هنوز خوراکی ثبت نکردی!';
  static const String emptyDaySubtitle = 'روی دکمه افزودن بزن تا اولین قاشقت رو ثبت کنی.';

  // Macros
  static const String protein = 'پروتئین';
  static const String carbs = 'کربوهیدرات';
  static const String fat = 'چربی';
  static const String gramUnit = 'گرم';
  static const String gramShort = 'گ';

  // Food Units
  static const String unitGram = 'گرم';
  static const String unitTablespoon = 'قاشق غذاخوری';
  static const String unitTeaspoon = 'قاشق چایخوری';
  static const String unitServingSpoon = 'کفگیر / قاشق سرو';
  static const String unitSizeS = 'کوچک';
  static const String unitSizeM = 'متوسط';
  static const String unitSizeL = 'بزرگ';
  static const String unitPiece = 'عدد / تکه';

  // Meal Suggestions
  static const String mealBreakfast = 'صبحانه';
  static const String mealLunch = 'ناهار';
  static const String mealDinner = 'شام';
  static const String mealAfternoonSnack = 'عصرانه';
  static const String mealSnack = 'میان‌وعده';
  static const String mealFruit = 'میوه';
  static const String mealSweet = 'شیرینی';
  static const String mealDrink = 'نوشیدنی';

  // Meal Dialog & Actions
  static const String mealTitleHint = 'عنوان وعده (مثلاً ناهار یا یه سیب عصرونه)';
  static const String chooseSuggestedTitle = 'انتخاب از عنوان‌های رایج:';
  static const String deleteMeal = 'حذف وعده';
  static const String deleteMealConfirm = 'آیا مطمئنید می‌خواهید این وعده و آیتم‌هایش را حذف کنید؟';
  static const String renameMeal = 'تغییر نام وعده';
  static const String addItemToMeal = 'افزودن خوراکی';
  static const String itemDeletedUndo = 'آیتم حذف شد';
  static const String undo = 'بازگردانی';

  // Add Food Screen
  static const String searchFoodHint = 'جستجوی خوراکی (فارسی)...';
  static const String favorites = 'علاقه‌مندی‌ها';
  static const String recentFoods = 'اخیراً استفاده‌شده';
  static const String allCategories = 'همه دسته‌ها';
  static const String customFood = 'خوراکی من';
  static const String addCustomFood = 'افزودن خوراکی جدید';
  static const String quickAdd = 'ثبت سریع (بدون ذخیره در لیست)';
  static const String noSearchResults = 'خوراکی پیدا نشد!';
  static const String noSearchResultsHint = 'می‌توانید آن را به عنوان خوراکی جدید اضافه کنید یا ثبت سریع انجام دهید.';
  static const String amountAndUnit = 'مقدار و واحد';
  static const String quantity = 'تعداد / مقدار';
  static const String nutritionPreview = 'پیش‌نمایش ارزش غذایی این مقدار:';
  static const String addAnotherItem = 'ثبت و افزودن بعدی';
  static const String saveAndClose = 'ثبت و بازگشت';

  // Food Categories
  static const String catBreads = 'نان‌ها';
  static const String catRiceGrains = 'برنج و غلات';
  static const String catKhoreshMain = 'خورش و غذای اصلی';
  static const String catProteinDairy = 'پروتئین و لبنیات';
  static const String catVegetablesSides = 'سبزیجات و مخلفات';
  static const String catFruits = 'میوه‌ها';
  static const String catNutsSweetsDrinks = 'آجیل، شیرینی و نوشیدنی';
  static const String catCustom = 'شخصی‌سازی‌شده';

  // Custom Food Form
  static const String foodName = 'نام خوراکی';
  static const String foodNameHint = 'مثال: سالاد شیرازی خانگی';
  static const String nutritionBasis = 'مبنای محاسبه ارزش غذایی:';
  static const String basisPer100g = 'بر اساس ۱۰۰ گرم';
  static const String basisPerUnit = 'بر اساس هر واحد';
  static const String defaultUnit = 'واحد پیش‌فرض';
  static const String kcalPer100g = 'کالری در ۱۰۰ گرم';
  static const String proteinPer100g = 'پروتئین در ۱۰۰ گرم';
  static const String carbsPer100g = 'کربوهیدرات در ۱۰۰ گرم';
  static const String fatPer100g = 'چربی در ۱۰۰ گرم';
  static const String macroMismatchHint = 'توجه: مجموع کالری ماکروها با کالری کل کمی تفاوت دارد، اما می‌توانید ذخیره کنید.';
  static const String saveFood = 'ذخیره خوراکی';

  // Weight Tracking
  static const String weightTracking = 'ثبت و نمودار وزن';
  static const String currentWeight = 'وزن فعلی';
  static const String goalWeight = 'وزن هدف';
  static const String weightChangeTotal = 'تغییر کل';
  static const String weightChange7Days = 'تغییر در ۷ روز اخیر';
  static const String addWeight = 'ثبت وزن جدید';
  static const String weightKgUnit = 'کیلوگرم';
  static const String filter7Days = '۷ روز';
  static const String filter30Days = '۳۰ روز';
  static const String filter90Days = '۹۰ روز';
  static const String filterAll = 'همه';
  static const String weightNote = 'یادداشت (اختیاری)';
  static const String noWeightEntries = 'هنوز وزنی ثبت نشده است.';

  // History Screen
  static const String calendarView = 'تقویم ماهانه';
  static const String weeklyAverage = 'میانگین هفتگی';
  static const String monthlyAverage = 'میانگین ماهانه';
  static const String dailyKcalAvg = 'میانگین کالری روزانه';

  // AI Export & Backup
  static const String exportForAI = 'خروجی برای هوش مصنوعی';
  static const String exportDescription = 'دریافت گزارش‌های کامل به‌صورت CSV یا متن آماده برای چت با هوش مصنوعی';
  static const String exportCsv = 'دریافت فایل‌های CSV';
  static const String copyForAI = 'کپی متن برای چت با هوش مصنوعی';
  static const String copiedToClipboard = 'متن کپی شد! می‌توانید آن را در چت هوش مصنوعی الصاق کنید.';
  static const String samplePrompts = 'نمونه سوالات پیشنهادی برای هوش مصنوعی:';
  static const String prompt1 = 'بر اساس تغذیه و وزنم در روزهای اخیر، رژیم غذایی مرا تحلیل کن و نقاط ضعف و قوت را بگو.';
  static const String prompt2 = 'یک برنامه هفتگی متعادل ایرانی بر اساس ماکروهای هدف من پیشنهاد بده.';
  static const String prompt3 = 'چطور می‌توانم بدون افزایش کالری، مقدار پروتئین دریافتی‌ام را بالا ببرم؟';
  static const String exportPeriod = 'بازه زمانی گزارش:';
  static const String last7Days = '۷ روز گذشته';
  static const String last30Days = '۳۰ روز گذشته';
  static const String allTime = 'کل داده‌ها';

  // Settings
  static const String settings = 'تنظیمات';
  static const String nutritionGoals = 'اهداف تغذیه (روزانه)';
  static const String userProfile = 'پروفایل شخصی (اختیاری)';
  static const String name = 'نام';
  static const String age = 'سن';
  static const String sex = 'جنسیت';
  static const String male = 'آقا';
  static const String female = 'خانم';
  static const String height = 'قد (سانتی‌متر)';
  static const String theme = 'پوسته برنامه';
  static const String themeSystem = 'هماهنگ با سیستم';
  static const String themeLight = 'روشن (کرم و گرم)';
  static const String themeDark = 'تیره (دنج)';
  static const String defaultSpoon = 'واحد قاشق پیش‌فرض';
  static const String backupAndRestore = 'پشتیبان‌گیری و بازیابی پایگاه داده';
  static const String createBackup = 'ایجاد فایل پشتیبان';
  static const String restoreBackup = 'بازیابی از فایل پشتیبان';
  static const String aboutApp = 'درباره قاشق سرپر';
  static const String aboutText = 'قاشق سرپر (Spoonful) یک برنامه ساده، دوستانه و آفلاین برای ثبت کالری و ماکروها بر اساس فرهنگ و غذاهای ایرانی است.';

  // Common Dialogs & Actions
  static const String confirm = 'تأیید';
  static const String cancel = 'انصراف';
  static const String delete = 'حذف';
  static const String edit = 'ویرایش';
  static const String save = 'ذخیره';
  static const String close = 'بستن';
  static const String error = 'خطا';
  static const String successSaved = 'با موفقیت ذخیره شد.';
  static const String invalidNumber = 'لطفاً یک عدد معتبر وارد کنید.';
}
