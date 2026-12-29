import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/errors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/receipt_image.dart';
import '../data/scan_repository.dart';

import 'package:gastosmart/core/l10n/strings.dart';

final scanRepositoryProvider = Provider<ScanRepository>(
  (ref) => Env.useMockData ? MockScanRepository() : SupabaseScanRepository(),
);

/// Escanear un recibo: elegir foto → la IA la lee → confirmar en el formulario.
class ScanPage extends ConsumerStatefulWidget {
  const ScanPage({super.key});

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage> {
  final _picker = ImagePicker();
  String? _imagePath;

  bool get _analyzing => _imagePath != null;

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (file == null || !mounted) return;
      setState(() => _imagePath = file.path);
      final result = await ref.read(scanRepositoryProvider).analyze(file);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      context.pushReplacement('/expense/new', extra: result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _imagePath = null);
      showAppSnack(
        context,
        friendlyError(e, fallback: S.of(context).uploadFailed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        appBar: AppBar(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.paper,
          leading: IconButton(
            tooltip: S.of(context).close,
            icon: const Icon(AppIcons.xBold),
            onPressed: _analyzing ? null : () => context.pop(),
          ),
          title: Text(
            S.of(context).scanReceipt,
            style: AppTypography.title(size: 18, color: AppColors.paper),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 3 / 4,
                      child: _Viewfinder(imagePath: _imagePath),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _analyzing
                      ? const _AnalyzingText()
                      : _Actions(
                          onCamera: () => _pick(ImageSource.camera),
                          onGallery: () => _pick(ImageSource.gallery),
                          onManual: () =>
                              context.pushReplacement('/expense/new'),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.onCamera,
    required this.onGallery,
    required this.onManual,
  });

  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final tipStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.inkFaint);
    return Column(
      key: const ValueKey('actions'),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(AppIcons.sun, size: 14, color: AppColors.inkFaint),
            const SizedBox(width: 4),
            Text(S.of(context).goodLight, style: tipStyle),
            const SizedBox(width: 14),
            const Icon(
              AppIcons.frameCorners,
              size: 14,
              color: AppColors.inkFaint,
            ),
            const SizedBox(width: 4),
            Text(S.of(context).fullReceipt, style: tipStyle),
            const SizedBox(width: 14),
            const Icon(AppIcons.handPalm, size: 14, color: AppColors.inkFaint),
            const SizedBox(width: 4),
            Text(S.of(context).holdStill, style: tipStyle),
          ],
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: onCamera,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.tomato,
            foregroundColor: AppColors.card,
          ),
          icon: const Icon(AppIcons.cameraBold, size: 20),
          label: Text(S.of(context).takePhoto),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: onGallery,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.paper,
            side: const BorderSide(color: AppColors.inkSoft),
          ),
          icon: const Icon(AppIcons.image, size: 20),
          label: Text(S.of(context).pickGallery),
        ),
        TextButton(
          onPressed: onManual,
          style: TextButton.styleFrom(foregroundColor: AppColors.inkFaint),
          child: Text(S.of(context).noReceipt),
        ),
      ],
    );
  }
}

/// Marco del visor; con imagen muestra una línea de escaneo animada.
class _Viewfinder extends StatefulWidget {
  const _Viewfinder({required this.imagePath});

  final String? imagePath;

  @override
  State<_Viewfinder> createState() => _ViewfinderState();
}

class _ViewfinderState extends State<_Viewfinder>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.imagePath;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: path == null
                  ? const _ReceiptGhost()
                  : ReceiptImage(path: path),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _CornersPainter())),
          if (path != null)
            AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final y =
                    16 +
                    (box.maxHeight - 32) *
                        Curves.easeInOut.transform(_ctrl.value);
                return Positioned(
                  left: 16,
                  right: 16,
                  top: y,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.tomato,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xAAE2512B),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Silueta de recibo dentro del visor vacío.
class _ReceiptGhost extends StatelessWidget {
  const _ReceiptGhost();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w) => Container(
      width: w,
      height: 7,
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.inkSoft.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(4),
      ),
    );
    return ColoredBox(
      color: const Color(0xFF26241F),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              AppIcons.receiptThin,
              size: 64,
              color: AppColors.inkSoft,
            ),
            const SizedBox(height: 18),
            bar(120),
            bar(90),
            bar(140),
            const SizedBox(height: 18),
            Text(
              S.of(context).frameReceipt,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.paper
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const l = 28.0;
    const i = 10.0;
    final w = size.width;
    final h = size.height;
    canvas
      ..drawPath(
        Path()
          ..moveTo(i, i + l)
          ..lineTo(i, i)
          ..lineTo(i + l, i),
        p,
      )
      ..drawPath(
        Path()
          ..moveTo(w - i - l, i)
          ..lineTo(w - i, i)
          ..lineTo(w - i, i + l),
        p,
      )
      ..drawPath(
        Path()
          ..moveTo(i, h - i - l)
          ..lineTo(i, h - i)
          ..lineTo(i + l, h - i),
        p,
      )
      ..drawPath(
        Path()
          ..moveTo(w - i - l, h - i)
          ..lineTo(w - i, h - i)
          ..lineTo(w - i, h - i - l),
        p,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mensajes que rotan mientras la IA lee el recibo.
class _AnalyzingText extends StatefulWidget {
  const _AnalyzingText();

  @override
  State<_AnalyzingText> createState() => _AnalyzingTextState();
}

class _AnalyzingTextState extends State<_AnalyzingText> {
  List<String> get _steps => S.current.scanSteps;
  int _i = 0;
  late final Timer _timer = Timer.periodic(
    const Duration(milliseconds: 750),
    (_) => setState(() => _i = (_i + 1) % _steps.length),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('analyzing'),
      height: 170,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              _steps[_i],
              key: ValueKey(_i),
              style: AppTypography.title(size: 18, color: AppColors.paper),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            S.of(context).fewSeconds,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}
