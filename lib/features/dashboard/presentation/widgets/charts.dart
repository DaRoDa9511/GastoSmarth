import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../application/insights.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Dona por categoría + leyenda con porcentaje y monto.
class CategoryDonut extends StatefulWidget {
  const CategoryDonut({super.key, required this.items, required this.currency});

  final List<CategoryTotal> items;
  final String currency;

  @override
  State<CategoryDonut> createState() => _CategoryDonutState();
}

class _CategoryDonutState extends State<CategoryDonut> {
  int _touched = 0;

  @override
  void didUpdateWidget(CategoryDonut old) {
    super.didUpdateWidget(old);
    if (_touched >= widget.items.length) _touched = 0;
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();
    final focus = items[_touched];
    final color = focus.category?.color ?? AppColors.inkFaint;

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  sectionsSpace: 3,
                  centerSpaceRadius: 62,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      final i = response?.touchedSection?.touchedSectionIndex;
                      if (i != null && i >= 0 && i != _touched) {
                        setState(() => _touched = i);
                      }
                    },
                  ),
                  sections: [
                    for (var i = 0; i < items.length; i++)
                      PieChartSectionData(
                        value: items[i].total,
                        color: items[i].category?.color ?? AppColors.inkFaint,
                        radius: i == _touched ? 30 : 22,
                        showTitle: false,
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 250),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(focus.share * 100).toStringAsFixed(0)}%',
                    style: AppTypography.money(size: 26, color: color),
                  ),
                  SizedBox(
                    width: 100,
                    child: Text(
                      focus.category?.label ?? S.of(context).noCategory,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < items.length; i++)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _touched = i),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: items[i].category?.color ?? AppColors.inkFaint,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      items[i].category?.label ?? S.of(context).noCategory,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: i == _touched
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${(items[i].share * 100).toStringAsFixed(0)}%',
                      textAlign: TextAlign.right,
                      style: AppTypography.money(
                        size: 12.5,
                        color: AppColors.inkSoft,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 104,
                    child: Text(
                      Fmt.money(items[i].total, currency: widget.currency),
                      textAlign: TextAlign.right,
                      style: AppTypography.money(size: 13.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Barras de los últimos meses; el mes seleccionado va en tomate.
class MonthlyBars extends StatelessWidget {
  const MonthlyBars({
    super.key,
    required this.history,
    required this.selected,
    required this.currency,
    this.onSelect,
  });

  final List<MonthTotal> history;
  final DateTime selected;
  final String currency;
  final ValueChanged<DateTime>? onSelect;

  @override
  Widget build(BuildContext context) {
    final maxY = history.fold<double>(0, (m, e) => e.total > m ? e.total : m);
    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          maxY: maxY == 0 ? 1 : maxY * 1.18,
          alignment: BarChartAlignment.spaceAround,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                getTitlesWidget: (value, meta) {
                  final m = history[value.toInt()];
                  final isSel = _same(m.month, selected);
                  return Text(
                    m.total == 0 ? '' : Fmt.compact(m.total),
                    style: AppTypography.money(
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: isSel ? AppColors.tomato : AppColors.inkFaint,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final m = history[value.toInt()].month;
                  final isSel = _same(m, selected);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      Fmt.monthShort(m),
                      style: AppTypography.label(
                        color: isSel ? AppColors.ink : AppColors.inkFaint,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            enabled: onSelect != null,
            handleBuiltInTouches: false,
            touchCallback: (event, response) {
              final i = response?.spot?.touchedBarGroupIndex;
              if (event is FlTapUpEvent && i != null) {
                onSelect?.call(history[i].month);
              }
            },
          ),
          barGroups: [
            for (var i = 0; i < history.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: history[i].total,
                    width: 26,
                    color: _same(history[i].month, selected)
                        ? AppColors.tomato
                        : AppColors.paperDeep,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;
}
