import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/common.dart';
import '../../application/statement.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Hoja para exportar el extracto de lo que está filtrado en Gastos.
Future<void> showExportSheet(BuildContext context, Statement statement) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              S.of(sheetContext).exportStatement,
              textAlign: TextAlign.center,
              style: AppTypography.title(size: 20),
            ),
            const SizedBox(height: 4),
            Text(
              '${statement.period} · ${statement.filtersLabel}\n'
              '${S.of(sheetContext).expenseCount(statement.expenses.length)} · '
              '${Fmt.money(statement.total, currency: statement.currency)}',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.bodySmall
                  ?.copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 16),
            _Option(
              icon: AppIcons.filePdf,
              title: 'PDF',
              subtitle: S.of(sheetContext).pdfSubtitle,
              onTap: () async {
                Navigator.pop(sheetContext);
                try {
                  // Descarga directa (web) o "Guardar / Compartir" (celular),
                  // igual que el CSV: sin pasar por el diálogo de impresión.
                  final name = '${statement.fileName}.pdf';
                  await SharePlus.instance.share(
                    ShareParams(
                      files: [
                        XFile.fromData(
                          await statement.toPdf(),
                          name: name,
                          mimeType: 'application/pdf',
                        ),
                      ],
                      fileNameOverrides: [name],
                      subject:
                          'GastoSmart · ${S.current.statementTitle} · ${statement.period}',
                    ),
                  );
                } catch (_) {
                  showAppSnackOn(messenger, S.current.pdfFailed);
                }
              },
            ),
            const SizedBox(height: 10),
            _Option(
              icon: AppIcons.fileSheet,
              title: 'CSV (Excel)',
              subtitle: S.of(sheetContext).csvSubtitle,
              onTap: () async {
                Navigator.pop(sheetContext);
                try {
                  final name = '${statement.fileName}.csv';
                  await SharePlus.instance.share(
                    ShareParams(
                      files: [
                        XFile.fromData(
                          statement.toCsv(),
                          name: name,
                          mimeType: 'text/csv',
                        ),
                      ],
                      fileNameOverrides: [name],
                      subject:
                          'GastoSmart · ${S.current.statementTitle} · ${statement.period}',
                    ),
                  );
                } catch (_) {
                  showAppSnackOn(messenger, S.current.fileFailed);
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.paperDeep,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.ink, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.title(size: 16)),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
            const Icon(AppIcons.download, size: 18, color: AppColors.inkSoft),
          ],
        ),
      ),
    );
  }
}
