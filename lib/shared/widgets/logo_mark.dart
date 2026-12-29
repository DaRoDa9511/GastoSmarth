import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'receipt.dart';

/// Logo de GastoSmart: un mini recibo con el signo de pesos y un sello.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.18,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipPath(
              clipper: ZigzagClipper(tooth: size / 5, depth: size / 12),
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(size * 0.22),
                ),
                child: const ColoredBox(color: AppColors.ink),
              ),
            ),
          ),
          Positioned.fill(
            bottom: size * 0.12,
            child: Center(
              child: Text(
                r'$',
                style: AppTypography.money(
                  size: size * 0.52,
                  color: AppColors.paper,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Positioned(
            right: -size * 0.12,
            top: -size * 0.1,
            child: Container(
              width: size * 0.34,
              height: size * 0.34,
              decoration: BoxDecoration(
                color: AppColors.tomato,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.paper, width: size * 0.05),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo + nombre de la app.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    // FittedBox: si el espacio es muy angosto, el logo se reduce en vez de
    // desbordarse.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: _row(),
    );
  }

  Widget _row() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: size),
        SizedBox(width: size * 0.4),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Gasto',
                style: AppTypography.title(size: size * 0.8),
              ),
              TextSpan(
                text: 'Smart',
                style: AppTypography.title(
                  size: size * 0.8,
                  color: AppColors.tomato,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
