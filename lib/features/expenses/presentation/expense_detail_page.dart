import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/errors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/category_badge.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/osm_map.dart';
import '../../../shared/widgets/receipt.dart';
import '../../../shared/widgets/receipt_image.dart';
import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../application/expenses_controller.dart';
import '../data/expense.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Detalle de un gasto presentado como un recibo impreso.
class ExpenseDetailPage extends ConsumerWidget {
  const ExpenseDetailPage({super.key, required this.expenseId});

  final String expenseId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).deleteExpenseQ),
        content: Text(S.of(context).canUndoAfter),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(S.of(context).cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.tomato),
            child: Text(S.of(context).delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final ctrl = ref.read(expensesControllerProvider.notifier);
    final Expense? removed;
    try {
      removed = await ctrl.remove(expenseId);
    } catch (err) {
      if (context.mounted) showAppSnack(context, friendlyError(err));
      return;
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    if (removed != null) {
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expense = ref.watch(expenseByIdProvider(expenseId));
    final currency = ref.watch(currencyProvider);

    if (expense == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: AppIcons.question,
          title: S.of(context).expenseNotFound,
          message: S.of(context).maybeDeleted,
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
            tooltip: S.of(context).delete,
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
                      label: S.of(context).category,
                      value: category?.label ?? S.of(context).noCategory,
                    ),
                    ReceiptRow(
                      label: S.of(context).date,
                      value: Fmt.date(expense.spentAt),
                    ),
                    ReceiptRow(
                      label: S.of(context).time,
                      value: Fmt.time(expense.spentAt),
                    ),
                    ReceiptRow(
                      label: S.of(context).origin,
                      value: expense.isScanned
                          ? S.of(context).receiptPhoto
                          : S.of(context).manual,
                    ),
                    if (expense.note?.isNotEmpty ?? false)
                      ReceiptRow(
                        label: S.of(context).note,
                        value: expense.note!,
                        valueStyle: Theme.of(context).textTheme.bodyMedium,
                      ),
                    const DashedDivider(height: 36),
                    Row(
                      children: [
                        Text(
                          S.of(context).total,
                          style: AppTypography.label(color: AppColors.ink),
                        ),
                        const Spacer(),
                        Text(
                          Fmt.money(expense.amount, currency: currency),
                          style: AppTypography.money(
                            size: 28,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      S.of(context).thanks,
                      style: AppTypography.label(color: AppColors.inkFaint),
                    ),
                  ],
                ),
                if (expense.isScanned)
                  Positioned(
                    top: -8,
                    right: -6,
                    child: InkStamp(
                      text: S.of(context).stampScanned,
                      angle: 0.2,
                    ),
                  ),
              ],
            ),
          ),
          if (expense.hasLocation) ...[
            const SizedBox(height: 24),
            FieldLabel(S.of(context).location),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 200,
                child: OsmMap(
                  center: LatLng(expense.latitude!, expense.longitude!),
                  zoom: 16,
                  pins: [
                    MapPin(
                      point: LatLng(expense.latitude!, expense.longitude!),
                      color: category?.color ?? AppColors.tomato,
                      icon: category?.icon ?? AppIcons.mapPin,
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (expense.receiptPath != null) ...[
            const SizedBox(height: 24),
            FieldLabel(S.of(context).receiptPhoto),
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
          label: Text(S.of(context).editExpense),
        ),
      ),
    );
  }
}
