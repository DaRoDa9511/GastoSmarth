import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/router/app_shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/errors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/receipt.dart';
import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../../dashboard/application/insights.dart';
import '../../categories/data/category.dart';
import '../application/expenses_controller.dart';
import '../application/statement.dart';
import '../data/expense.dart';
import 'widgets/expense_tile.dart';
import 'widgets/export_sheet.dart';

import 'package:gastosmart/core/l10n/strings.dart';

class ExpensesPage extends ConsumerStatefulWidget {
  const ExpensesPage({super.key});

  @override
  ConsumerState<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends ConsumerState<ExpensesPage> {
  final _search = TextEditingController();
  String _query = '';
  String? _categoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Expense> _filter(List<Expense> list) {
    final q = _query.trim().toLowerCase();
    return [
      for (final e in list)
        if ((_categoryId == null || e.categoryId == _categoryId) &&
            (q.isEmpty ||
                e.title.toLowerCase().contains(q) ||
                (e.note?.toLowerCase().contains(q) ?? false)))
          e,
    ];
  }

  Future<void> _delete(Expense e) async {
    HapticFeedback.mediumImpact();
    final ctrl = ref.read(expensesControllerProvider.notifier);
    final Expense? removed;
    try {
      removed = await ctrl.remove(e.id);
    } catch (err) {
      if (mounted) showAppSnack(context, friendlyError(err));
      return;
    }
    if (!mounted || removed == null) return;
    final messenger = ScaffoldMessenger.of(context);
    showAppSnackOn(
      messenger,
      S.of(context).expenseDeleted,
      actionLabel: S.of(context).undo,
      onAction: () => ctrl.restore(removed!).catchError((Object err) {
        showAppSnackOn(messenger, friendlyError(err));
      }),
    ).closed.then((reason) {
      if (reason != SnackBarClosedReason.action) ctrl.purgeReceipt(removed!);
    });
  }

  void _export(
    List<Expense> items,
    List<Category> categories,
    DateTime month,
    String currency,
  ) {
    final byId = {for (final c in categories) c.id: c};
    showExportSheet(
      context,
      Statement(
        expenses: items,
        categories: byId,
        month: month,
        currency: currency,
        categoryName: byId[_categoryId]?.label,
        query: _query,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(expensesControllerProvider);
    final month = ref.watch(selectedMonthProvider);
    final categories =
        ref.watch(categoriesControllerProvider).value ?? const [];
    final currency = ref.watch(currencyProvider);
    final items = _filter(ref.watch(monthExpensesProvider));
    final groups = _groupByDay(items);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        S.of(context).expensesWord,
                        style: AppTypography.display(size: 30),
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: S.of(context).expensesMap,
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.line),
                        fixedSize: const Size(46, 46),
                      ),
                      onPressed: () => context.push('/map'),
                      icon: const Icon(AppIcons.mapTrifold, size: 20),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: S.of(context).exportStatement,
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.line),
                        fixedSize: const Size(46, 46),
                      ),
                      onPressed: () =>
                          _export(items, categories, month, currency),
                      icon: const Icon(AppIcons.download, size: 20),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: S.of(context).addExpense,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        foregroundColor: AppColors.paper,
                        fixedSize: const Size(46, 46),
                      ),
                      onPressed: () => context.push('/expense/new'),
                      icon: const Icon(AppIcons.plusBold, size: 20),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    MonthSwitcher(
                      month: month,
                      onChanged: ref.read(selectedMonthProvider.notifier).set,
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(S.of(context).total, style: AppTypography.label()),
                        Text(
                          Fmt.money(Insights.total(items), currency: currency),
                          style: AppTypography.money(size: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverToBoxAdapter(
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: S.of(context).searchHint,
                    prefixIcon: const Icon(AppIcons.magnifyingGlass, size: 20),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(AppIcons.xBold, size: 16),
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 58,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                  children: [
                    _FilterChip(
                      label: S.of(context).all,
                      selected: _categoryId == null,
                      onTap: () => setState(() => _categoryId = null),
                    ),
                    for (final c in categories)
                      _FilterChip(
                        label: c.label,
                        icon: c.icon,
                        color: c.color,
                        selected: _categoryId == c.id,
                        onTap: () => setState(
                          () => _categoryId = _categoryId == c.id ? null : c.id,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (state.isLoading && !state.hasValue)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: _query.isNotEmpty || _categoryId != null
                      ? AppIcons.funnelSimple
                      : AppIcons.receipt,
                  title: _query.isNotEmpty || _categoryId != null
                      ? S.of(context).nothingHere
                      : S
                            .of(context)
                            .noExpensesIn(Fmt.monthName(month).toLowerCase()),
                  message: _query.isNotEmpty || _categoryId != null
                      ? S.of(context).tryOtherFilter
                      : S.of(context).tapOrange,
                ),
              )
            else
              SliverList.builder(
                itemCount: groups.length,
                itemBuilder: (context, i) {
                  final (day, list) = groups[i];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DayHeader(
                          day: day,
                          total: Fmt.money(
                            Insights.total(list),
                            currency: currency,
                          ),
                        ),
                        for (final e in list)
                          Dismissible(
                            key: ValueKey(e.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _delete(e),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.tomato,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                AppIcons.trashBold,
                                color: AppColors.card,
                              ),
                            ),
                            child: ExpenseTile(
                              expense: e,
                              onTap: () => context.push('/expense/${e.id}'),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            const SliverToBoxAdapter(child: SizedBox(height: kNavClearance)),
          ],
        ),
      ),
    );
  }

  List<(DateTime, List<Expense>)> _groupByDay(List<Expense> list) {
    final map = <DateTime, List<Expense>>{};
    for (final e in list) {
      map.putIfAbsent(DateUtils.dateOnly(e.spentAt), () => []).add(e);
    }
    return [for (final entry in map.entries) (entry.key, entry.value)];
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.total});

  final DateTime day;
  final String total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2, top: 6),
      child: Row(
        children: [
          Text(
            Fmt.relativeDay(day).toUpperCase(),
            style: AppTypography.label(color: AppColors.ink),
          ),
          const SizedBox(width: 10),
          const Expanded(child: DashedDivider(height: 12)),
          const SizedBox(width: 10),
          Text(
            total,
            style: AppTypography.money(
              size: 12,
              color: AppColors.inkSoft,
              weight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.ink : AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.ink : AppColors.line,
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: selected ? AppColors.paper : color),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.paper : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
