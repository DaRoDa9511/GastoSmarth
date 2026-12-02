import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/router/app_shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/receipt.dart';
import '../../assistant/application/chat_controller.dart';
import '../../auth/application/auth_controller.dart';
import '../../expenses/application/expenses_controller.dart';
import '../../expenses/presentation/widgets/expense_tile.dart';
import '../application/insights.dart';
import 'widgets/charts.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final expenses = ref.watch(expensesControllerProvider);
    final summary = ref.watch(monthSummaryProvider);
    final currency = ref.watch(currencyProvider);
    final recent = ref.watch(monthExpensesProvider).take(5).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.tomato,
          onRefresh: () => ref.refresh(expensesControllerProvider.future),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: _Header(
                    name: user?.firstName ?? '',
                    initials: user?.initials ?? '',
                  ),
                ),
              ),
              if (expenses.isLoading && !expenses.hasValue)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: MonthSwitcher(
                        month: summary.month,
                        onChanged: ref.read(selectedMonthProvider.notifier).set,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: _TotalReceipt(summary: summary, currency: currency),
                  ),
                ),
                if (summary.count == 0)
                  SliverToBoxAdapter(
                    child: EmptyState(
                      icon: AppIcons.receipt,
                      title: 'Sin gastos este mes',
                      message:
                          'Escanea un recibo o agrega un gasto para ver tu resumen.',
                      actionLabel: 'Agregar gasto',
                      onAction: () => context.push('/expense/new'),
                    ),
                  )
                else ...[
                  _section(
                    title: '¿En qué se fue?',
                    child: _Card(
                      child: CategoryDonut(
                        items: summary.byCategory,
                        currency: currency,
                      ),
                    ),
                  ),
                  _section(
                    child: _AssistantTeaser(
                      onAsk: (q) {
                        ref.read(chatControllerProvider.notifier).send(q);
                        context.go('/assistant');
                      },
                    ),
                  ),
                  _section(
                    title: 'Últimos 6 meses',
                    child: _Card(
                      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
                      child: MonthlyBars(
                        history: summary.history,
                        selected: summary.month,
                        currency: currency,
                        onSelect: ref.read(selectedMonthProvider.notifier).set,
                      ),
                    ),
                  ),
                  _section(
                    title: 'Recientes',
                    action: 'Ver todos',
                    onAction: () => context.go('/expenses'),
                    child: _Card(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Column(
                        children: [
                          for (final e in recent)
                            ExpenseTile(
                              expense: e,
                              showDate: true,
                              onTap: () => context.push('/expense/${e.id}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(
                  child: SizedBox(height: kNavClearance),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({
    String? title,
    String? action,
    VoidCallback? onAction,
    required Widget child,
  }) =>
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                SectionHeader(
                  title: title,
                  actionLabel: action,
                  onAction: onAction,
                ),
              child,
            ],
          ),
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.initials});

  final String name;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Fmt.longDate(DateTime.now()).toUpperCase(),
                style: AppTypography.label(),
              ),
              const SizedBox(height: 4),
              Text('Hola, $name', style: AppTypography.display(size: 30)),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.ink,
            child: Text(
              initials,
              style: AppTypography.title(size: 15, color: AppColors.paper),
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line.withValues(alpha: 0.7)),
        ),
        child: child,
      );
}

/// Total del mes con forma de recibo.
class _TotalReceipt extends StatelessWidget {
  const _TotalReceipt({required this.summary, required this.currency});

  final MonthSummary summary;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final change = summary.change;
    final prevName = Fmt.monthName(
      DateTime(summary.month.year, summary.month.month - 1),
    ).toLowerCase();

    return ReceiptCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'TOTAL DE ${Fmt.monthName(summary.month).toUpperCase()}',
                style: AppTypography.label(),
              ),
              const Spacer(),
              if (change != null) _ChangePill(change: change, prev: prevName),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: summary.total),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                Fmt.money(v, currency: currency),
                style: AppTypography.money(size: 42, weight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _CategoryStrip(items: summary.byCategory),
          const DashedDivider(height: 30),
          Row(
            children: [
              Expanded(
                child: _Stat(label: 'Gastos', value: '${summary.count}'),
              ),
              Expanded(
                child: _Stat(
                  label: 'Promedio / día',
                  value: Fmt.money(summary.dailyAverage, currency: currency),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Barra horizontal segmentada por categoría.
class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.items});

  final List<CategoryTotal> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: AppColors.paperDeep,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            for (final it in items)
              Expanded(
                flex: (it.share * 1000).round().clamp(1, 1000),
                child: Container(
                  margin: const EdgeInsets.only(right: 2),
                  color: it.category?.color ?? AppColors.inkFaint,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChangePill extends StatelessWidget {
  const _ChangePill({required this.change, required this.prev});

  final double change;
  final String prev;

  @override
  Widget build(BuildContext context) {
    // En gastos, subir es malo (tomate) y bajar es bueno (musgo).
    final up = change > 0;
    final color = up ? AppColors.tomato : AppColors.moss;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: up ? AppColors.tomatoSoft : AppColors.mossSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? AppIcons.arrowUpRightBold : AppIcons.arrowDownRightBold,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            '${(change.abs() * 100).toStringAsFixed(0)}% vs $prev',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppTypography.label()),
          const SizedBox(height: 4),
          Text(value, style: AppTypography.money(size: 17)),
        ],
      );
}

/// Invitación a usar el asistente con preguntas rápidas.
class _AssistantTeaser extends StatelessWidget {
  const _AssistantTeaser({required this.onAsk});

  final ValueChanged<String> onAsk;

  static const _questions = [
    '¿En qué gasto más?',
    '¿Cómo voy vs el mes pasado?',
    '¿Mi gasto más grande?',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.sparkleBold,
                color: AppColors.mustard,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Pregúntale a tu asistente',
                style: AppTypography.title(size: 17, color: AppColors.paper),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Responde con tus gastos reales, sin hojas de cálculo.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.inkFaint),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in _questions)
                Pressable(
                  onTap: () => onAsk(q),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.inkSoft),
                    ),
                    child: Text(
                      q,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.paper),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
