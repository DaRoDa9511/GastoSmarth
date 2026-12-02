import 'package:material_ui/material_ui.dart';

import '../../features/categories/data/category.dart';

/// Cuadro redondeado con el ícono de la categoría sobre su color suave.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 44});

  final Category? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = category?.color ?? const Color(0xFF8A8173);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      alignment: Alignment.center,
      child: Icon(
        category?.icon ?? CategoryIcons.of('tag'),
        color: color,
        size: size * 0.5,
      ),
    );
  }
}
