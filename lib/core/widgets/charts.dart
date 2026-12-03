import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_card.dart';

/// One slice / bar: a label, a value and a colour.
class ChartDatum {
  const ChartDatum(this.label, this.value, {this.color});
  final String label;
  final double value;
  final Color? color;
}

Color _seriesColor(int i, Color? c) => c ?? AppColors.chartSeries[i % AppColors.chartSeries.length];

/// Donut chart with a centre label and a legend.
class DonutChartCard extends StatelessWidget {
  const DonutChartCard({super.key, required this.title, required this.data, this.centerLabel, this.centerValue});

  final String title;
  final List<ChartDatum> data;
  final String? centerLabel;
  final String? centerValue;

  @override
  Widget build(BuildContext context) {
    final nonEmpty = data.where((d) => d.value > 0).toList();
    final total = data.fold<double>(0, (s, d) => s + d.value);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.heading),
          const SizedBox(height: AppSpacing.lg),
          if (total == 0)
            const SizedBox(height: 120, child: Center(child: Text('No data yet', style: AppTypography.caption)))
          else
            Row(
              children: [
                SizedBox(
                  width: 128,
                  height: 128,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 40,
                          startDegreeOffset: -90,
                          sections: [
                            for (var i = 0; i < nonEmpty.length; i++)
                              PieChartSectionData(
                                value: nonEmpty[i].value,
                                color: _seriesColor(data.indexOf(nonEmpty[i]), nonEmpty[i].color),
                                radius: 18,
                                showTitle: false,
                              ),
                          ],
                        ),
                        duration: AppAnimations.of(context, AppAnimations.slow),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(centerValue ?? total.round().toString(), style: AppTypography.title),
                          if (centerLabel != null) Text(centerLabel!, style: AppTypography.caption.copyWith(fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    children: [
                      for (var i = 0; i < data.length; i++)
                        if (data[i].value > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Container(width: 10, height: 10, decoration: BoxDecoration(color: _seriesColor(i, data[i].color), shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(data[i].label, style: AppTypography.caption.copyWith(fontSize: 12.5, color: AppColors.textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                Text(data[i].value.round().toString(), style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Vertical bar chart (category on the x axis).
class BarChartCard extends StatelessWidget {
  const BarChartCard({super.key, required this.title, required this.data, this.subtitle, this.valueFormat, this.height = 190});

  final String title;
  final String? subtitle;
  final List<ChartDatum> data;
  final String Function(double value)? valueFormat;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<double>(0, (m, d) => d.value > m ? d.value : m);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.heading),
          if (subtitle != null) Text(subtitle!, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: height,
            child: data.isEmpty || maxValue == 0
                ? const Center(child: Text('No data yet', style: AppTypography.caption))
                : BarChart(
                    BarChartData(
                      maxY: maxValue * 1.2,
                      alignment: BarChartAlignment.spaceAround,
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: maxValue / 4 == 0 ? 1 : maxValue / 4,
                        getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: const AxisTitles(),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= data.length) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(data[i].label, style: AppTypography.caption.copyWith(fontSize: 10.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                            '${data[group.x].label}\n${(valueFormat ?? (v) => v.round().toString())(rod.toY)}',
                            AppTypography.caption.copyWith(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < data.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: data[i].value,
                                width: 18,
                                color: _seriesColor(i == 0 ? 0 : 0, data[i].color),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                              ),
                            ],
                          ),
                      ],
                    ),
                    duration: AppAnimations.of(context, AppAnimations.slow),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Smooth line chart over evenly spaced points (e.g. daily collections).
class LineChartCard extends StatelessWidget {
  const LineChartCard({super.key, required this.title, required this.points, this.labels = const [], this.subtitle, this.height = 180});

  final String title;
  final String? subtitle;
  final List<double> points;

  /// x-axis labels, one per point (optional).
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<double>(0, (m, v) => v > m ? v : m);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.heading),
          if (subtitle != null) Text(subtitle!, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: height,
            child: points.length < 2
                ? const Center(child: Text('Not enough data yet', style: AppTypography.caption))
                : LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: maxValue == 0 ? 1 : maxValue * 1.2,
                      gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1)),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: const AxisTitles(),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: labels.isNotEmpty,
                            reservedSize: 26,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                              return Padding(padding: const EdgeInsets.only(top: 8), child: Text(labels[i], style: AppTypography.caption.copyWith(fontSize: 10.5)));
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i])],
                          isCurved: true,
                          color: AppColors.primary,
                          barWidth: 3,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(show: true, color: AppColors.primary.withValues(alpha: 0.10)),
                        ),
                      ],
                    ),
                    duration: AppAnimations.of(context, AppAnimations.slow),
                  ),
          ),
        ],
      ),
    );
  }
}
