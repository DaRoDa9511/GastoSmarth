import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/osm_map.dart';
import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../application/expenses_controller.dart';
import '../data/expense.dart';

/// Mapa OSM con los gastos del mes que tienen ubicación, un marcador por
/// gasto con el color de su categoría.
class ExpensesMapPage extends ConsumerStatefulWidget {
  const ExpensesMapPage({super.key});

  @override
  ConsumerState<ExpensesMapPage> createState() => _ExpensesMapPageState();
}

class _ExpensesMapPageState extends ConsumerState<ExpensesMapPage> {
  Expense? _selected;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final month = ref.watch(selectedMonthProvider);
    final all = ref.watch(monthExpensesProvider);
    final located = [
      for (final e in all)
        if (e.hasLocation) e,
    ];
    final cats = ref.watch(categoriesByIdProvider);
    final currency = ref.watch(currencyProvider);

    return Scaffold(
      appBar: AppBar(title: Text('${s.expensesMap} · ${Fmt.monthName(month)}')),
      body: located.isEmpty
          ? EmptyState(
              icon: AppIcons.mapTrifold,
              title: s.noLocatedExpenses,
              message: s.noLocatedExpensesBody,
            )
          : Stack(
              children: [
                OsmMap(
                  center: LatLng(
                    located.first.latitude!,
                    located.first.longitude!,
                  ),
                  fitPins: true,
                  onTap: (_) => setState(() => _selected = null),
                  pins: [
                    for (final e in located)
                      MapPin(
                        point: LatLng(e.latitude!, e.longitude!),
                        color: cats[e.categoryId]?.color ?? AppColors.inkSoft,
                        icon: cats[e.categoryId]?.icon ?? AppIcons.mapPin,
                        onTap: () => setState(() => _selected = e),
                      ),
                  ],
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        s.locatedCount(located.length, all.length),
                        style: AppTypography.label(),
                      ),
                    ),
                  ),
                ),
                if (_selected case final e?)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 40,
                    child: Material(
                      color: AppColors.card,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(18),
                      child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                        title: Text(
                          e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${cats[e.categoryId]?.label ?? ''} · ${Fmt.date(e.spentAt)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              Fmt.money(e.amount, currency: currency),
                              style: AppTypography.money(size: 16),
                            ),
                            const Icon(AppIcons.caretRightBold, size: 18),
                          ],
                        ),
                        onTap: () => context.push('/expense/${e.id}'),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
