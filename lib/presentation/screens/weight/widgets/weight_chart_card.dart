import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/insights_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/presentation/screens/weight/widgets/add_weight_sheet.dart';

class WeightChartCard extends StatelessWidget {
  final List<WeightEntryEntity> entries;
  final double? goalWeight;
  final VoidCallback? onAddWeightPressed;

  const WeightChartCard({
    super.key,
    required this.entries,
    this.goalWeight,
    this.onAddWeightPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (entries.isEmpty) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.xl,
            horizontal: AppDimensions.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 48,
                color: theme.colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'هنوز وزنی در این بازه ثبت نشده است',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'با ثبت مداوم وزن، نمودار روند پیشرفت شما در اینجا نمایش داده می‌شود.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.md),
              FilledButton.tonalIcon(
                onPressed: onAddWeightPressed ??
                    () => AddWeightSheet.show(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('ثبت وزن امروز'),
              ),
            ],
          ),
        ),
      );
    }

    // Calculate Y-axis min/max
    double minWeight = entries.first.weightKg;
    double maxWeight = entries.first.weightKg;
    for (final e in entries) {
      if (e.weightKg < minWeight) minWeight = e.weightKg;
      if (e.weightKg > maxWeight) maxWeight = e.weightKg;
    }

    if (goalWeight != null) {
      if (goalWeight! < minWeight) minWeight = goalWeight!;
      if (goalWeight! > maxWeight) maxWeight = goalWeight!;
    }

    // Add padding to chart bounds
    final minY = (minWeight - 1.5).floorToDouble();
    final maxY = (maxWeight + 1.5).ceilToDouble();
    final yRange = (maxY - minY).clamp(1.0, double.infinity);
    final yInterval = (yRange / 4).ceilToDouble().clamp(0.5, 20.0);

    // Map entries to date-proportional spots (days elapsed from first entry)
    final baseDate = DateTime.parse(entries.first.date);
    final xValues = entries
        .map((e) => DateTime.parse(e.date).difference(baseDate).inDays.toDouble())
        .toList();
    final spots = List.generate(
      entries.length,
      (index) => FlSpot(xValues[index], entries[index].weightKg),
    );
    final emaValues = WeightTrendHelper.computeEma(entries);
    final emaSpots = List.generate(
      entries.length,
      (index) => FlSpot(xValues[index], emaValues[index]),
    );
    final maxXValue = xValues.last;
    final xInterval = maxXValue > 0
        ? (maxXValue / 4).ceilToDouble().clamp(1.0, double.infinity)
        : 1.0;

    int nearestIndexForX(double x) {
      int best = 0;
      double bestDist = (xValues[0] - x).abs();
      for (int i = 1; i < xValues.length; i++) {
        final dist = (xValues[i] - x).abs();
        if (dist < bestDist) {
          bestDist = dist;
          best = i;
        }
      }
      return best;
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.show_chart_rounded,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppDimensions.xs),
                    Text(
                      'روند وزن',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (goalWeight != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.teal.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      'هدف: ${PersianDigits.formatWeight(goalWeight!)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.teal.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // Line chart
            SizedBox(
              height: 220,
              child: RepaintBoundary(
                child: LineChart(
                LineChartData(
                  minY: minY,
                  maxY: maxY,
                  minX: entries.length == 1 ? -0.5 : 0,
                  maxX: entries.length == 1 ? 0.5 : maxXValue,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: yInterval,
                    getDrawingHorizontalLine: (val) => FlLine(
                      color: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.3),
                      strokeWidth: 1,
                      dashArray: const [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  extraLinesData: ExtraLinesData(
                    extraLinesOnTop: true,
                    horizontalLines: [
                      if (goalWeight != null)
                        HorizontalLine(
                          y: goalWeight!,
                          color: Colors.teal.withValues(alpha: 0.65),
                          strokeWidth: 1.5,
                          dashArray: const [6, 4],
                          label: HorizontalLineLabel(
                            show: true,
                            alignment: Alignment.topRight,
                            padding: const EdgeInsets.only(right: 6, bottom: 2),
                            style: TextStyle(
                              color: Colors.teal.shade700,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Mikhak',
                            ),
                            labelResolver: (line) => 'هدف',
                          ),
                        ),
                    ],
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (spot) =>
                          theme.colorScheme.inverseSurface,
                      tooltipRoundedRadius: AppDimensions.radiusSm,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final idx = nearestIndexForX(spot.x);
                          final entry = entries[idx];
                          return LineTooltipItem(
                            '${entry.formattedDate}\n${PersianDigits.formatWeight(spot.y)}',
                            TextStyle(
                              color: theme.colorScheme.onInverseSurface,
                              fontSize: 11,
                              fontFamily: 'Mikhak',
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        interval: yInterval,
                        getTitlesWidget: (val, meta) {
                          return Text(
                            PersianDigits.format(val.toStringAsFixed(1)),
                            style: TextStyle(
                              fontSize: 10,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontFamily: 'Mikhak',
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        interval: xInterval,
                        getTitlesWidget: (val, meta) {
                          if (entries.length == 1) {
                            if ((val - 0).abs() > 0.01) {
                              return const SizedBox.shrink();
                            }
                            final jd = entries.first.jalaliDate;
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${PersianDigits.format(jd.day)} ${JalaliUtils.monthNames[jd.month - 1]}',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontFamily: 'Mikhak',
                                ),
                              ),
                            );
                          }
                          final labelDate = baseDate.add(Duration(days: val.round()));
                          final jd = JalaliUtils.fromDateTime(labelDate);
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${PersianDigits.format(jd.day)} ${JalaliUtils.monthNames[jd.month - 1]}',
                              style: TextStyle(
                                fontSize: 9,
                                color: theme.colorScheme.onSurfaceVariant,
                                fontFamily: 'Mikhak',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    if (entries.length >= 3)
                      LineChartBarData(
                        spots: emaSpots,
                        isCurved: true,
                        curveSmoothness: 0.4,
                        color: Colors.teal.withValues(alpha: 0.75),
                        barWidth: 2,
                        dashArray: const [6, 4],
                        dotData: const FlDotData(show: false),
                      ),
                    LineChartBarData(
                      spots: spots,
                      isCurved: entries.length > 2,
                      curveSmoothness: 0.35,
                      color: theme.colorScheme.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                          radius: 3.5,
                          color: theme.colorScheme.primary,
                          strokeWidth: 2,
                          strokeColor: theme.colorScheme.surface,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            theme.colorScheme.primary.withValues(alpha: 0.22),
                            theme.colorScheme.primary.withValues(alpha: 0.01),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }
}
