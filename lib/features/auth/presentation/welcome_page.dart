import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/logo_mark.dart';
import '../../../shared/widgets/receipt.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Bienvenida: presenta la idea de la app con una pila de recibos.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Pantalla alta: los recibos llenan el espacio libre.
            // Pantalla baja (horizontal, ventanas pequeñas): todo se desplaza
            // y los recibos se muestran a un tamaño fijo, sin desbordarse.
            final tall = constraints.maxHeight >= 600;
            final content = _content(context, tall: tall);
            const padding = EdgeInsets.fromLTRB(24, 16, 24, 24);
            if (tall) return Padding(padding: padding, child: content);
            return SingleChildScrollView(padding: padding, child: content);
          },
        ),
      ),
    );
  }

  Widget _content(BuildContext context, {required bool tall}) {
    const stack = Center(
      child: FittedBox(fit: BoxFit.scaleDown, child: _ReceiptStack()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wordmark(size: 26),
        if (tall)
          const Expanded(child: stack)
        else
          const SizedBox(height: 180, child: stack),
        Text.rich(
          TextSpan(
            style: AppTypography.display(size: 40),
            children: [
              TextSpan(text: S.of(context).welcomeTitle1),
              TextSpan(
                text: S.of(context).welcomeTitle2,
                style: AppTypography.display(size: 40, color: AppColors.tomato),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          S.of(context).welcomeBody,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: AppColors.inkSoft, height: 1.45),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: () => context.push('/register'),
          child: Text(S.of(context).createMyAccount),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => context.push('/login'),
            child: Text(S.of(context).haveAccount),
          ),
        ),
      ],
    );
  }
}

class _ReceiptStack extends StatelessWidget {
  const _ReceiptStack();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(-46, 18),
            child: Transform.rotate(
              angle: -0.16,
              child: const _MiniReceipt(
                store: 'TRANSMILENIO',
                total: r'$ 2.950',
                color: AppColors.paperDeep,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(50, 6),
            child: Transform.rotate(
              angle: 0.12,
              child: const _MiniReceipt(
                store: 'JUAN VALDEZ',
                total: r'$ 9.800',
                color: AppColors.mustardSoft,
              ),
            ),
          ),
          Transform.rotate(
            angle: -0.03,
            child: const _MiniReceipt(
              store: 'ÉXITO',
              total: r'$ 48.300',
              stamp: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniReceipt extends StatelessWidget {
  const _MiniReceipt({
    required this.store,
    required this.total,
    this.color = AppColors.card,
    this.stamp = false,
  });

  final String store;
  final String total;
  final Color color;
  final bool stamp;

  @override
  Widget build(BuildContext context) {
    Widget bar(double w) => Container(
      width: w,
      height: 6,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.line,
        borderRadius: BorderRadius.circular(3),
      ),
    );

    return SizedBox(
      width: 168,
      child: ReceiptCard(
        color: color,
        zigzagTop: true,
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(store, style: AppTypography.label(color: AppColors.ink)),
                const SizedBox(height: 10),
                bar(110),
                bar(84),
                bar(120),
                const DashedDivider(height: 18),
                Row(
                  children: [
                    Text(S.of(context).total, style: AppTypography.label()),
                    const Spacer(),
                    Text(total, style: AppTypography.money(size: 14)),
                  ],
                ),
              ],
            ),
            if (stamp)
              Positioned(
                right: -6,
                top: 18,
                child: InkStamp(text: S.of(context).stampRead, angle: 0.18),
              ),
          ],
        ),
      ),
    );
  }
}
