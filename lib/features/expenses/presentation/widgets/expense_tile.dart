import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/category_badge.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../categories/application/categories_controller.dart';
import '../../data/expense.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Fila de gasto: categoría, comercio, detalle y monto.
class ExpenseTile extends ConsumerWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    this.onTap,
    this.showDate = false,
  });

  final Expense expense;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(categoriesByIdProvider)[expense.categoryId];
    final currency = ref.watch(currencyProvider);
    final subtitle = [
      category?.label ?? S.of(context).noCategory,
      if (showDate) Fmt.relativeDay(expense.spentAt),
      if (!showDate && (expense.note?.isNotEmpty ?? false)) expense.note!,
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            CategoryBadge(category: category),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Fmt.money(expense.amount, currency: currency),
                  style: AppTypography.money(size: 15),
                ),
                if (expense.isScanned) ...[
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIcons.scanBold,
                        size: 11,
                        color: AppColors.tomato,
                      ),
                      SizedBox(width: 3),
                      Text(
                        S.of(context).receiptWord,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.tomato,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
