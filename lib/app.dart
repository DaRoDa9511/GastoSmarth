import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/strings.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_controller.dart';

class GastoSmartApp extends ConsumerWidget {
  const GastoSmartApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    // Se fija antes de construir para que fechas y textos usen el idioma nuevo.
    S.current = S(language);
    return MaterialApp.router(
      builder: (context, child) =>
          _RebuildOnLanguage(language: language, child: child!),
      title: 'GastoSmart',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
      locale: Locale(language),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        S.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
    );
  }
}

/// Al cambiar el idioma reconstruye todas las pantallas abiertas, también
/// las que solo usan formatos de fecha (no dependen de `S.of`).
class _RebuildOnLanguage extends StatefulWidget {
  const _RebuildOnLanguage({required this.language, required this.child});

  final String language;
  final Widget child;

  @override
  State<_RebuildOnLanguage> createState() => _RebuildOnLanguageState();
}

class _RebuildOnLanguageState extends State<_RebuildOnLanguage> {
  @override
  void didUpdateWidget(covariant _RebuildOnLanguage old) {
    super.didUpdateWidget(old);
    if (old.language != widget.language) {
      void rebuild(Element el) {
        el.markNeedsBuild();
        el.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
