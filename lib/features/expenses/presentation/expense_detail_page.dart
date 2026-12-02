import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/category_badge.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/receipt.dart';
import '../../../shared/widgets/receipt_image.dart';
import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../application/expenses_controller.dart';

/// Detalle de un gasto presentado como un recibo impreso.
class ExpenseDetailPage extends ConsumerWidget {
  const ExpenseDetailPage({super.key, required this.expenseId});

  final String expenseId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar este gasto?'),
        content: const Text('Podrás deshacerlo justo después.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.tomato),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final ctrl = ref.read(expensesControllerProvider.notifier);
    final removed = await ctrl.remove(expenseId);
    if (!context.mounted) return;
    context.pop();
    if (removed != null) {
      showAppSnack(
        context,
        'Gasto eliminado',
        actionLabel: 'Deshacer',
        onAction: () => ctrl.restore(removed),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expense = ref.watch(expenseByIdProvider(expenseId));
    final currency = ref.watch(currencyProvider);

    if (expense == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: AppIcons.question,
          title: 'Gasto no encontrado',
          message: 'Puede que haya sido eliminado.',
        ),
      );
    }

    final category = ref.watch(categoriesByIdProvider)[expense.categoryId];

    return Scaffold(
      backgroundColor: AppColors.paperDeep,
      appBar: AppBar(
        backgroundColor: AppColors.paperDeep,
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeftBold),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Eliminar',
            icon: const Icon(AppIcons.trash, color: AppColors.tomato),
            onPressed: () => _confirmDelete(context, ref),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          ReceiptCard(
            zigzagTop: true,
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 36),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  children: [
                    CategoryBadge(category: category, size: 56),
                    const SizedBox(height: 14),
                    Text(
                      expense.title,
                      textAlign: TextAlign.center,
                      style: AppTypography.title(size: 22),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Fmt.longDate(expense.spentAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const DashedDivider(height: 36),
                    ReceiptRow(
                      label: 'Categoría',
                      value: category?.name ?? 'Sin categoría',
                    ),
                    ReceiptRow(label: 'Fecha', value: Fmt.date(expense.spentAt)),
                    ReceiptRow(label: 'Hora', value: Fmt.time(expense.spentAt)),
                    ReceiptRow(
                      label: 'Registro',
                      value: expense.isScanned ? 'Foto del recibo' : 'Manual',
                    ),
                    if (expense.note?.isNotEmpty ?? false)
                      ReceiptRow(
                        label: 'Nota',
                        value: expense.note!,
                        valueStyle: Theme.of(context).textTheme.bodyMedium,
                      ),
                    const DashedDivider(height: 36),
                    Row(
                      children: [
                        Text('TOTAL', style: AppTypography.label(color: AppColors.ink)),
                        const Spacer(),
                        Text(
                          Fmt.money(expense.amount, currency: currency),
                          style: AppTypography.money(size: 28, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '*** GRACIAS POR REGISTRAR ***',
                      style: AppTypography.label(color: AppColors.inkFaint),
                    ),
                  ],
                ),
                if (expense.isScanned)
                  const Positioned(
                    top: -8,
                    right: -6,
                    child: InkStamp(text: 'Escaneado', angle: 0.2),
                  ),
              ],
            ),
          ),
          if (expense.receiptPath != null) ...[
            const SizedBox(height: 24),
            const FieldLabel('Foto del recibo'),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: ReceiptImage(path: expense.receiptPath!),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: FilledButton.icon(
          onPressed: () => context.push('/expense/${expense.id}/edit'),
          icon: const Icon(AppIcons.pencilSimpleBold, size: 18),
          label: const Text('Editar gasto'),
        ),
      ),
    );
  }
}
