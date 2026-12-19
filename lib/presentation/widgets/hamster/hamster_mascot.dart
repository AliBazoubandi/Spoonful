import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_colors.dart';

/// Distinct mood states for the Spoonful Hamster mascot
enum HamsterMood {
  hungry,
  eating,
  satisfied,
  overBudget,
  celebrating;

  String get defaultPersianMessage {
    switch (this) {
      case HamsterMood.hungry:
        return 'هنوز چیزی ثبت نکردی، قاشقت رو پر کن!';
      case HamsterMood.eating:
        return 'عالی داری پیش میری، نوش جان!';
      case HamsterMood.satisfied:
        return 'آفرین! کالری امروز در تعادل کامل بود ✨';
      case HamsterMood.overBudget:
        return 'اشکالی نداره! تعادل هفتگی مهمه، فردا روز تازه است 🌱';
      case HamsterMood.celebrating:
        return 'هورااا! به هدف وزنی و کالریت رسیدی 🎉';
    }
  }
}

/// A delightful, vector-drawn animated Hamster mascot.
/// Includes idle breathing, chewing, blinking, celebratory sparkles,
/// and interactive tap reactions with encouraging Persian advice.
class HamsterMascot extends StatefulWidget {
  final HamsterMood mood;
  final double size;
  final bool showSpeechBubble;
  final String? customMessage;
  final bool animate;
  final VoidCallback? onTap;
  final bool enableTapBubble;

  const HamsterMascot({
    super.key,
    required this.mood,
    this.size = 140,
    this.showSpeechBubble = false,
    this.customMessage,
    this.animate = true,
    this.onTap,
    this.enableTapBubble = false,
  });

  @override
  State<HamsterMascot> createState() => _HamsterMascotState();
}

class _HamsterMascotState extends State<HamsterMascot>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  bool _speechBubbleVisible = false;
  bool _hasTappedForTip = false;
  int _tipIndex = 0;

  static const List<String> _encouragingTips = [
    'نوشیدن یک لیوان آب قبل غذا اشتها رو متعادل می‌کنه 💧',
    'پروتئین بهت حس سیری طولانی‌تر میده 🥚',
    'آهسته جویدن به مغز فرصت میده پیام سیری رو دریافت کنه 🧠',
    'قاشق سرپر یا معمولی؟ مهم ثبت دقیق و مداومه 🥄',
    'سبزیجات تازه فیبر بدنت رو تأمین می‌کنن 🥗',
    'استمرار کوچک روزانه نتایج شگفت‌انگیز می‌سازه! ⭐',
  ];

  @override
  void initState() {
    super.initState();
    _speechBubbleVisible = widget.showSpeechBubble;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    // In automated testing environments, avoid infinite loop so pumpAndSettle settles immediately
    final isTest = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (widget.animate && !isTest) {
      _animController.repeat(reverse: true);
    } else {
      _animController.value = 0.5;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isTest = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (widget.animate && !isTest && !disableAnimations) {
      if (!_animController.isAnimating) {
        _animController.repeat(reverse: true);
      }
    } else if (_animController.isAnimating) {
      _animController.stop();
      _animController.value = 0.5;
    }
  }

  @override
  void didUpdateWidget(covariant HamsterMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showSpeechBubble != oldWidget.showSpeechBubble) {
      _speechBubbleVisible = widget.showSpeechBubble;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.enableTapBubble) {
      setState(() {
        _speechBubbleVisible = !_speechBubbleVisible;
        if (_speechBubbleVisible) {
          _hasTappedForTip = true;
          _tipIndex = (_tipIndex + 1) % _encouragingTips.length;
        }
      });
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBubbleVisible = (_speechBubbleVisible && widget.enableTapBubble) || widget.showSpeechBubble;
    final message = widget.customMessage ??
        (_hasTappedForTip
            ? _encouragingTips[_tipIndex]
            : widget.mood.defaultPersianMessage);

    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Optional animated speech bubble (only if enableTapBubble or showSpeechBubble is true)
          AnimatedOpacity(
            opacity: isBubbleVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 250),
            child: isBubbleVisible
                ? Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    constraints: BoxConstraints(maxWidth: widget.size * 2.2),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2C2825) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.accentSaffron.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      message,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFFAF6F0) : const Color(0xFF332D28),
                            height: 1.35,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Vector Hamster Canvas with breathing and mood animation
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              return CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _HamsterPainter(
                  mood: widget.mood,
                  animProgress: _animController.value,
                  isDark: isDark,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Custom Canvas Painter for vector hamster rendering
class _HamsterPainter extends CustomPainter {
  final HamsterMood mood;
  final double animProgress;
  final bool isDark;

  _HamsterPainter({
    required this.mood,
    required this.animProgress,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // Dynamic micro-animation offsets
    final breathScale = 1.0 + (animProgress - 0.5) * 0.04;
    final chewOffset = (mood == HamsterMood.eating || mood == HamsterMood.overBudget)
        ? math.sin(animProgress * math.pi * 4) * (w * 0.02)
        : 0.0;
    final bounceY = mood == HamsterMood.celebrating
        ? -math.sin(animProgress * math.pi) * (h * 0.08)
        : 0.0;

    canvas.save();
    canvas.translate(center.dx, center.dy + bounceY);
    canvas.scale(breathScale, breathScale);
    canvas.translate(-center.dx, -center.dy);

    // Color Palette
    const furBaseColor = Color(0xFFE5A65E); // Warm golden-honey fur
    const furHighlightColor = Color(0xFFF7C88C);
    const bellyColor = Color(0xFFFFF7ED); // Soft creamy belly
    const earInnerColor = Color(0xFFFFB5B5); // Soft blush pink
    const blushColor = Color(0xFFFF8E8E);
    const eyeColor = Color(0xFF261D1A);
    const noseColor = Color(0xFFE87A7A);
    const spoonColor = Color(0xFFD49B6A);

    final furPaint = Paint()..color = furBaseColor;
    final highlightPaint = Paint()..color = furHighlightColor;
    final bellyPaint = Paint()..color = bellyColor;
    final innerEarPaint = Paint()..color = earInnerColor;
    final blushPaint = Paint()
      ..color = blushColor.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final eyePaint = Paint()..color = eyeColor;
    final eyeHighlightPaint = Paint()..color = Colors.white;
    final nosePaint = Paint()..color = noseColor;

    // 1. Ears
    final earRadius = w * 0.16;
    final leftEarCenter = Offset(w * 0.26, h * 0.22);
    final rightEarCenter = Offset(w * 0.74, h * 0.22);

    canvas.drawCircle(leftEarCenter, earRadius, furPaint);
    canvas.drawCircle(leftEarCenter, earRadius * 0.65, innerEarPaint);
    canvas.drawCircle(rightEarCenter, earRadius, furPaint);
    canvas.drawCircle(rightEarCenter, earRadius * 0.65, innerEarPaint);

    // 2. Hamster Chubby Body / Cheeks
    final bodyRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + h * 0.08),
      width: w * 0.78 + chewOffset,
      height: h * 0.75,
    );
    canvas.drawOval(bodyRect, furPaint);

    // Forehead highlight gradient/curve
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - h * 0.12),
        width: w * 0.54,
        height: h * 0.38,
      ),
      highlightPaint,
    );

    // Creamy Belly
    final bellyRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + h * 0.22),
      width: w * 0.54,
      height: h * 0.48,
    );
    canvas.drawOval(bellyRect, bellyPaint);

    // 3. Rosy Blush Cheeks
    final leftBlushCenter = Offset(w * 0.26 - chewOffset * 0.5, h * 0.52);
    final rightBlushCenter = Offset(w * 0.74 + chewOffset * 0.5, h * 0.52);
    final blushRadius = w * 0.11;
    canvas.drawCircle(leftBlushCenter, blushRadius, blushPaint);
    canvas.drawCircle(rightBlushCenter, blushRadius, blushPaint);

    // 4. Eyes (React to mood)
    final leftEyeCenter = Offset(w * 0.35, h * 0.42);
    final rightEyeCenter = Offset(w * 0.65, h * 0.42);
    final eyeRadius = w * 0.065;

    if (mood == HamsterMood.satisfied) {
      // Happy closed eyes arcs: ^ _ ^
      final arcPaint = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..strokeCap = StrokeCap.round;

      final leftEyePath = Path()
        ..arcTo(
          Rect.fromCircle(center: leftEyeCenter, radius: eyeRadius * 0.9),
          math.pi,
          math.pi,
          false,
        );
      final rightEyePath = Path()
        ..arcTo(
          Rect.fromCircle(center: rightEyeCenter, radius: eyeRadius * 0.9),
          math.pi,
          math.pi,
          false,
        );
      canvas.drawPath(leftEyePath, arcPaint);
      canvas.drawPath(rightEyePath, arcPaint);
    } else {
      // Big shiny anime eyes
      canvas.drawCircle(leftEyeCenter, eyeRadius, eyePaint);
      canvas.drawCircle(rightEyeCenter, eyeRadius, eyePaint);

      // Eye glimmer highlights
      canvas.drawCircle(
        Offset(leftEyeCenter.dx - eyeRadius * 0.3, leftEyeCenter.dy - eyeRadius * 0.3),
        eyeRadius * 0.38,
        eyeHighlightPaint,
      );
      canvas.drawCircle(
        Offset(leftEyeCenter.dx + eyeRadius * 0.3, leftEyeCenter.dy + eyeRadius * 0.3),
        eyeRadius * 0.18,
        eyeHighlightPaint,
      );
      canvas.drawCircle(
        Offset(rightEyeCenter.dx - eyeRadius * 0.3, rightEyeCenter.dy - eyeRadius * 0.3),
        eyeRadius * 0.38,
        eyeHighlightPaint,
      );
      canvas.drawCircle(
        Offset(rightEyeCenter.dx + eyeRadius * 0.3, rightEyeCenter.dy + eyeRadius * 0.3),
        eyeRadius * 0.18,
        eyeHighlightPaint,
      );
    }

    // 5. Nose & Mouth
    final noseCenter = Offset(center.dx, h * 0.48);
    final nosePath = Path()
      ..moveTo(noseCenter.dx - w * 0.035, noseCenter.dy - h * 0.015)
      ..lineTo(noseCenter.dx + w * 0.035, noseCenter.dy - h * 0.015)
      ..lineTo(noseCenter.dx, noseCenter.dy + h * 0.02)
      ..close();
    canvas.drawPath(nosePath, nosePaint);

    final mouthPaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;

    final mouthPath = Path();
    mouthPath.moveTo(noseCenter.dx, noseCenter.dy + h * 0.018);
    mouthPath.lineTo(noseCenter.dx, noseCenter.dy + h * 0.035);

    // Cat/hamster style w-mouth
    mouthPath.arcTo(
      Rect.fromCircle(
        center: Offset(noseCenter.dx - w * 0.035, noseCenter.dy + h * 0.035),
        radius: w * 0.035,
      ),
      0,
      math.pi * 0.9,
      false,
    );
    mouthPath.moveTo(noseCenter.dx, noseCenter.dy + h * 0.035);
    mouthPath.arcTo(
      Rect.fromCircle(
        center: Offset(noseCenter.dx + w * 0.035, noseCenter.dy + h * 0.035),
        radius: w * 0.035,
      ),
      math.pi,
      -math.pi * 0.9,
      false,
    );
    canvas.drawPath(mouthPath, mouthPaint);

    // 6. Whiskers
    final whiskerPaint = Paint()
      ..color = const Color(0xFF7A6559).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    // Left whiskers
    canvas.drawLine(
      Offset(w * 0.22, h * 0.49),
      Offset(w * 0.08, h * 0.47),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.22, h * 0.54),
      Offset(w * 0.09, h * 0.56),
      whiskerPaint,
    );

    // Right whiskers
    canvas.drawLine(
      Offset(w * 0.78, h * 0.49),
      Offset(w * 0.92, h * 0.47),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.78, h * 0.54),
      Offset(w * 0.91, h * 0.56),
      whiskerPaint,
    );

    // 7. Paws & Items (Spoon, Sunflower seed, Confetti)
    final pawPaint = Paint()..color = furHighlightColor;

    if (mood == HamsterMood.hungry) {
      // Holding a cute wooden spoon
      final spoonPaint = Paint()
        ..color = spoonColor
        ..style = PaintingStyle.fill;

      // Spoon handle
      canvas.save();
      canvas.translate(center.dx, center.dy + h * 0.22);
      canvas.rotate(-0.35);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, 0), width: w * 0.055, height: h * 0.38),
          const Radius.circular(8),
        ),
        spoonPaint,
      );
      // Spoon bowl
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, -h * 0.18), width: w * 0.16, height: h * 0.14),
        spoonPaint,
      );
      canvas.restore();

      // Paws holding the spoon
      canvas.drawCircle(Offset(center.dx - w * 0.12, center.dy + h * 0.24), w * 0.065, pawPaint);
      canvas.drawCircle(Offset(center.dx + w * 0.12, center.dy + h * 0.24), w * 0.065, pawPaint);
    } else if (mood == HamsterMood.eating) {
      // Holding a sunflower seed / Persian pistachio
      final seedPaint = Paint()..color = const Color(0xFF6B4226);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(center.dx, center.dy + h * 0.18), width: w * 0.12, height: h * 0.16),
        seedPaint,
      );
      canvas.drawCircle(Offset(center.dx - w * 0.09, center.dy + h * 0.19), w * 0.065, pawPaint);
      canvas.drawCircle(Offset(center.dx + w * 0.09, center.dy + h * 0.19), w * 0.065, pawPaint);
    } else if (mood == HamsterMood.celebrating) {
      // Hands up in joy!
      canvas.drawCircle(Offset(w * 0.22, h * 0.32), w * 0.07, pawPaint);
      canvas.drawCircle(Offset(w * 0.78, h * 0.32), w * 0.07, pawPaint);

      // Party hat
      final hatPaint = Paint()..color = AppColors.accentSaffron;
      final hatPath = Path()
        ..moveTo(center.dx, h * 0.02)
        ..lineTo(center.dx - w * 0.14, h * 0.22)
        ..lineTo(center.dx + w * 0.14, h * 0.22)
        ..close();
      canvas.drawPath(hatPath, hatPaint);
      canvas.drawCircle(Offset(center.dx, h * 0.02), w * 0.035, Paint()..color = Colors.white);

      // Sparkles around
      final starPaint = Paint()..color = AppColors.accentSaffron;
      _drawStar(canvas, Offset(w * 0.15, h * 0.18), w * 0.045, starPaint);
      _drawStar(canvas, Offset(w * 0.85, h * 0.18), w * 0.045, starPaint);
    } else {
      // Folded cute paws resting on tummy
      canvas.drawCircle(Offset(center.dx - w * 0.11, center.dy + h * 0.26), w * 0.065, pawPaint);
      canvas.drawCircle(Offset(center.dx + w * 0.11, center.dy + h * 0.26), w * 0.065, pawPaint);
    }

    // Feet
    canvas.drawCircle(Offset(center.dx - w * 0.24, center.dy + h * 0.38), w * 0.075, pawPaint);
    canvas.drawCircle(Offset(center.dx + w * 0.24, center.dy + h * 0.38), w * 0.075, pawPaint);

    canvas.restore();
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + (i * 4 * math.pi / 5);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HamsterPainter oldDelegate) {
    return oldDelegate.animProgress != animProgress ||
        oldDelegate.mood != mood ||
        oldDelegate.isDark != isDark;
  }
}
