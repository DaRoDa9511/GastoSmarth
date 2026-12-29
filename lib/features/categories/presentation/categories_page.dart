import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/errors.dart';
import '../../../shared/widgets/category_badge.dart';
import '../../../shared/widgets/common.dart';
import '../../expenses/application/expenses_controller.dart';
import '../application/categories_controller.dart';
import '../data/category.dart';

import 'package:gastosmart/core/l10n/strings.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(categoriesControllerProvider).value ?? const [];
    final monthExpenses = ref.watch(monthExpensesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeftBold),
          onPressed: () => context.pop(),
        ),
        title: Text(S.of(context).categories),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            S.of(context).categoriesIntro,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 16),
          for (final c in categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: CategoryBadge(category: c),
                  title: Text(
                    c.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    _count(
                      monthExpenses.where((e) => e.categoryId == c.id).length,
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: const Icon(
                    AppIcons.pencilSimple,
                    size: 18,
                    color: AppColors.inkFaint,
                  ),
                  onTap: () => showCategoryEditor(context, ref, category: c),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton.icon(
          onPressed: () => showCategoryEditor(context, ref),
          icon: const Icon(AppIcons.plusBold, size: 18),
          label: Text(S.of(context).newCategory),
        ),
      ),
    );
  }

  String _count(int n) =>
      n == 0 ? S.current.noExpensesMonth : S.current.expensesThisMonth(n);
}

/// Hoja inferior para crear o editar una categoría.
Future<void> showCategoryEditor(
  BuildContext context,
  WidgetRef ref, {
  Category? category,
}) {
  return showModalBottomSheet<void>(
    context: context,
    // Por encima de la barra inferior de las pestañas.
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (context) => _CategoryEditor(category: category),
  );
}

class _CategoryEditor extends ConsumerStatefulWidget {
  const _CategoryEditor({this.category});

  final Category? category;

  @override
  ConsumerState<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends ConsumerState<_CategoryEditor> {
  late final _name = TextEditingController(text: widget.category?.label ?? '');
  late String _icon = widget.category?.iconKey ?? 'tag';
  late int _color =
      widget.category?.colorValue ?? AppColors.categoryPalette.first.toARGB32();
  bool _saving = false;

  /// Error que se muestra bajo el nombre (los avisos normales quedarían
  /// detrás de la hoja).
  String? _error;

  String get _duplicateMessage => S.current.duplicateCategory;

  bool get _isEdit => widget.category != null;
  bool get _canDelete => _isEdit && !widget.category!.isFallback;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final typed = _name.text.trim();
    if (typed.isEmpty) return;
    // Categoría por defecto sin renombrar: se conserva su nombre original
    // (se guarda en español y se traduce al mostrarla).
    final original = widget.category;
    final name =
        original != null && original.isDefault && typed == original.label
        ? original.name
        : typed;
    final existing = ref.read(categoriesControllerProvider).value ?? const [];
    final taken = existing.any(
      (c) =>
          c.id != widget.category?.id &&
          (c.name.toLowerCase() == name.toLowerCase() ||
              c.label.toLowerCase() == name.toLowerCase()),
    );
    if (taken) {
      setState(() => _error = _duplicateMessage);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ctrl = ref.read(categoriesControllerProvider.notifier);
    try {
      if (_isEdit) {
        await ctrl.edit(
          widget.category!.copyWith(
            name: name,
            iconKey: _icon,
            colorValue: _color,
          ),
        );
      } else {
        await ctrl.add(name: name, iconKey: _icon, colorValue: _color);
      }
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = friendlyError(err, duplicate: _duplicateMessage);
      });
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).deleteCategoryQ(widget.category!.label)),
        content: Text(S.of(context).deleteCategoryBody),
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
    if (ok != true) return;
    try {
      await ref
          .read(categoriesControllerProvider.notifier)
          .remove(widget.category!.id);
    } catch (err) {
      if (mounted) setState(() => _error = friendlyError(err));
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final preview = Category(
      id: 'preview',
      name: _name.text,
      iconKey: _icon,
      colorValue: _color,
    );
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CategoryBadge(category: preview, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _isEdit
                        ? S.of(context).editCategory
                        : S.of(context).newCategory,
                    style: AppTypography.title(size: 20),
                  ),
                ),
                if (_canDelete)
                  IconButton(
                    tooltip: S.of(context).delete,
                    onPressed: _delete,
                    icon: const Icon(AppIcons.trash, color: AppColors.tomato),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FieldLabel(S.of(context).name),
            TextField(
              controller: _name,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: S.of(context).categoryHint,
                errorText: _error,
              ),
            ),
            const SizedBox(height: 18),
            FieldLabel(S.of(context).color),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in AppColors.categoryPalette)
                  GestureDetector(
                    onTap: () => setState(() => _color = c.toARGB32()),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _color == c.toARGB32()
                              ? AppColors.ink
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: _color == c.toARGB32()
                          ? const Icon(
                              AppIcons.checkBold,
                              size: 16,
                              color: AppColors.card,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            FieldLabel(S.of(context).icon),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in CategoryIcons.all.entries)
                  GestureDetector(
                    onTap: () => setState(() => _icon = entry.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: _icon == entry.key
                            ? Color(_color).withValues(alpha: 0.16)
                            : AppColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _icon == entry.key
                              ? Color(_color)
                              : AppColors.line,
                        ),
                      ),
                      child: Icon(
                        entry.value,
                        size: 21,
                        color: _icon == entry.key
                            ? Color(_color)
                            : AppColors.inkSoft,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _name.text.trim().isEmpty || _saving ? null : _save,
              child: Text(
                _isEdit
                    ? S.of(context).saveChanges
                    : S.of(context).createCategory,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
