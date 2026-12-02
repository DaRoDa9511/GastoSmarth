import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Recorta un borde en zigzag, como el papel de un recibo rasgado.
class ZigzagClipper extends CustomClipper<Path> {
  const ZigzagClipper({
    this.top = false,
    this.bottom = true,
    this.tooth = 14,
    this.depth = 7,
  });

  final bool top;
  final bool bottom;
  final double tooth;
  final double depth;

  @override
  Path getClip(Size size) {
    final path = Path();
    final count = (size.width / tooth).ceil();
    final step = size.width / count;

    if (top) {
      path.moveTo(0, depth);
      for (var i = 0; i < count; i++) {
        path
          ..lineTo(step * i + step / 2, 0)
          ..lineTo(step * (i + 1), depth);
      }
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0);
    }

    if (bottom) {
      path.lineTo(size.width, size.height - depth);
      for (var i = count; i > 0; i--) {
        path
          ..lineTo(step * i - step / 2, size.height)
          ..lineTo(step * (i - 1), size.height - depth);
      }
    } else {
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(ZigzagClipper old) =>
      old.top != top ||
      old.bottom != bottom ||
      old.tooth != tooth ||
      old.depth != depth;
}

/// Tarjeta con forma de recibo: esquinas superiores redondeadas
/// (o zigzag) y borde inferior rasgado.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({
    super.key,
    required this.child,
    this.color = AppColors.card,
    this.zigzagTop = false,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 28),
  });

  final Widget child;
  final Color color;
  final bool zigzagTop;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: zigzagTop
            ? null
            : const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipPath(
        clipper: ZigzagClipper(top: zigzagTop),
        child: ClipRRect(
          borderRadius: zigzagTop
              ? BorderRadius.zero
              : const BorderRadius.vertical(top: Radius.circular(20)),
          child: ColoredBox(
            color: color,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Línea punteada horizontal, como la separación de un ticket.
class DashedDivider extends StatelessWidget {
  const DashedDivider({
    super.key,
    this.color = AppColors.line,
    this.dash = 6,
    this.gap = 4,
    this.thickness = 1.2,
    this.height = 24,
  });

  final Color color;
  final double dash;
  final double gap;
  final double thickness;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashPainter(color, dash, gap, thickness),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.dash, this.gap, this.thickness);

  final Color color;
  final double dash;
  final double gap;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, size.width), y),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.dash != dash || old.gap != gap;
}

/// Sello de tinta ligeramente inclinado (ej. "ESCANEADO").
class InkStamp extends StatelessWidget {
  const InkStamp({
    super.key,
    required this.text,
    this.color = AppColors.tomato,
    this.angle = -0.08,
  });

  final String text;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text.toUpperCase(),
          style: AppTypography.label(color: color).copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
        ),
      ),
    );
  }
}

/// Fila "concepto ........ valor" de un recibo.
class ReceiptRow extends StatelessWidget {
  const ReceiptRow({
    super.key,
    required this.label,
    required this.value,
    this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppTypography.label()),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: valueStyle ?? AppTypography.money(size: 14),
            ),
          ),
        ],
      ),
    );
  }
}
