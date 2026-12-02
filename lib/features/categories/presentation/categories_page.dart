import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/category_badge.dart';
import '../../../shared/widgets/common.dart';
import '../../expenses/application/expenses_controller.dart';
import '../application/categories_controller.dart';
import '../data/category.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesControllerProvider).value ?? const [];
    final monthExpenses = ref.watch(monthExpensesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeftBold),
          onPressed: () => context.pop(),
        ),
        title: const Text('Categorías'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            'Organiza tus gastos como tú los piensas. Toca una para editarla.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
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
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: CategoryBadge(category: c),
                  title: Text(c.name, style: Theme.of(context).textTheme.titleMedium),
                  subtitle: Text(
                    _count(monthExpenses.where((e) => e.categoryId == c.id).length),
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
          label: const Text('Nueva categoría'),
        ),
      ),
    );
  }

  String _count(int n) => n == 0
      ? 'Sin gastos este mes'
      : '$n ${n == 1 ? 'gasto' : 'gastos'} este mes';
}

/// Hoja inferior para crear o editar una categoría.
Future<void> showCategoryEditor(
  BuildContext context,
  WidgetRef ref, {
  Category? category,
}) {
  return showModalBottomSheet<void>(
    context: context,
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
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late String _icon = widget.category?.iconKey ?? 'tag';
  late int _color =
      widget.category?.colorValue ?? AppColors.categoryPalette.first.toARGB32();
  bool _saving = false;

  bool get _isEdit => widget.category != null;
  bool get _canDelete => _isEdit && widget.category!.id != 'cat-other';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    final ctrl = ref.read(categoriesControllerProvider.notifier);
    if (_isEdit) {
      await ctrl.edit(
        widget.category!.copyWith(name: name, iconKey: _icon, colorValue: _color),
      );
    } else {
      await ctrl.add(name: name, iconKey: _icon, colorValue: _color);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Eliminar "${widget.category!.name}"?'),
        content: const Text(
          'Los gastos de esta categoría quedarán como "Sin categoría".',
        ),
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
    if (ok != true) return;
    await ref
        .read(categoriesControllerProvider.notifier)
        .remove(widget.category!.id);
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
                    _isEdit ? 'Editar categoría' : 'Nueva categoría',
                    style: AppTypography.title(size: 20),
                  ),
                ),
                if (_canDelete)
                  IconButton(
                    tooltip: 'Eliminar',
                    onPressed: _delete,
                    icon: const Icon(AppIcons.trash, color: AppColors.tomato),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const FieldLabel('Nombre'),
            TextField(
              controller: _name,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'Ej: Mascotas'),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Color'),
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
                          ? const Icon(AppIcons.checkBold, size: 16, color: AppColors.card)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const FieldLabel('Ícono'),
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
                          color: _icon == entry.key ? Color(_color) : AppColors.line,
                        ),
                      ),
                      child: Icon(
                        entry.value,
                        size: 21,
                        color: _icon == entry.key ? Color(_color) : AppColors.inkSoft,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _name.text.trim().isEmpty || _saving ? null : _save,
              child: Text(_isEdit ? 'Guardar cambios' : 'Crear categoría'),
            ),
          ],
        ),
      ),
    );
  }
}
