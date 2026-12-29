import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/cloud/cloudinary.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/receipt_image.dart';
import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../application/expenses_controller.dart';
import '../data/expense.dart';

/// Un recibo con fecha de hace más de 6 meses probablemente se leyó mal o
/// es viejo: no aparece en los meses recientes del panel.
bool isOldReceiptDate(DateTime date, {DateTime? now}) =>
    (now ?? DateTime.now()).difference(date).inDays > 183;

/// Todos los gastos registrados escaneando un recibo, de cualquier fecha,
/// con su foto y avisos para revisarlos.
class ScannedPage extends ConsumerWidget {
  const ScannedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final state = ref.watch(expensesControllerProvider);
    final items = [
      for (final e in state.value ?? const <Expense>[])
        if (e.isScanned) e,
    ];
    final currency = ref.watch(currencyProvider);
    final total = items.fold<double>(0, (sum, e) => sum + e.amount);

    return Scaffold(
      appBar: AppBar(title: Text(s.scannedReceipts)),
      body: state.isLoading && items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
          ? EmptyState(
              icon: AppIcons.receipt,
              title: s.noScanned,
              message: s.noScannedBody,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${s.scannedReceiptsHint}\n'
                      '${s.expenseCount(items.length)} · '
                      '${Fmt.money(total, currency: currency)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.inkSoft),
                    ),
                  );
                }
                return _ScannedCard(expense: items[i - 1]);
              },
            ),
    );
  }
}

class _ScannedCard extends ConsumerWidget {
  const _ScannedCard({required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final category = ref.watch(categoriesByIdProvider)[expense.categoryId];
    final currency = ref.watch(currencyProvider);
    final photo = expense.receiptPath;
    final old = isOldReceiptDate(expense.spentAt);

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/expense/${expense.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 84,
                  child: photo == null
                      ? const ColoredBox(
                          color: AppColors.paperDeep,
                          child: Icon(AppIcons.imageBroken),
                        )
                      : ReceiptImage(path: photo),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title(size: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${category?.label ?? s.noCategory} · ${Fmt.date(expense.spentAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Fmt.money(expense.amount, currency: currency),
                      style: AppTypography.money(size: 16),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _Tag(
                          text: photo == null
                              ? s.noPhoto
                              : Cloudinary.isCloudinaryUrl(photo)
                              ? s.photoInCloudinary
                              : s.photoInStorage,
                          color: photo == null
                              ? AppColors.inkFaint
                              : AppColors.moss,
                        ),
                        if (old) _Tag(text: s.oldDate, color: AppColors.tomato),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(AppIcons.caretRightBold, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
