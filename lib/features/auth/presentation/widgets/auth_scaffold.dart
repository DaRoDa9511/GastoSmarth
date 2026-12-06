import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Estructura común de Login y Registro.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.footer,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeftBold),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/welcome'),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text(title, style: AppTypography.display(size: 34)),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 32),
            ...children,
            const SizedBox(height: 24),
            Center(child: footer),
          ],
        ),
      ),
    );
  }
}

/// Campo de contraseña con botón para mostrar/ocultar.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.hint,
    this.validator,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      validator: widget.validator,
      onFieldSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      decoration: InputDecoration(
        hintText: widget.hint ?? S.of(context).password,
        prefixIcon: const Icon(AppIcons.lockSimple, size: 20),
        suffixIcon: IconButton(
          tooltip: _hidden ? S.of(context).show : S.of(context).hide,
          icon: Icon(_hidden ? AppIcons.eye : AppIcons.eyeSlash, size: 20),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
    );
  }
}

/// Mensaje de error del formulario.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner(this.message, {super.key, this.info = false});

  final String message;

  /// Aviso informativo (verde) en vez de error.
  final bool info;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: info ? AppColors.mossSoft : AppColors.tomatoSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            info ? AppIcons.envelopeSimple : AppIcons.warningCircleBold,
            color: info ? AppColors.moss : AppColors.tomato,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

/// Botón principal con indicador de carga.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        disabledBackgroundColor: AppColors.ink.withValues(alpha: 0.85),
      ),
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.paper,
              ),
            )
          : Text(label),
    );
  }
}

String? validateEmail(String? v) {
  final value = v?.trim() ?? '';
  if (value.isEmpty) return S.current.writeEmail;
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
    return S.current.emailInvalid;
  }
  return null;
}

String? validatePassword(String? v) {
  if ((v ?? '').length < 6) return S.current.minPassword;
  return null;
}
