import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/common.dart';
import '../application/auth_controller.dart';
import 'widgets/auth_scaffold.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await ref
        .read(authControllerProvider.notifier)
        .signUp(_name.text.trim(), _email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Crea tu cuenta',
      subtitle: 'Te toma menos de un minuto. Ya vienes con categorías listas.',
      footer: TextButton(
        onPressed: () => context.pushReplacement('/login'),
        child: const Text('¿Ya tienes cuenta? Entra'),
      ),
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) AuthErrorBanner(_error!),
                const FieldLabel('Nombre'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) =>
                      (v?.trim().length ?? 0) < 2 ? 'Escribe tu nombre' : null,
                  decoration: const InputDecoration(
                    hintText: '¿Cómo te llamas?',
                    prefixIcon: Icon(AppIcons.user, size: 20),
                  ),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Correo'),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: validateEmail,
                  decoration: const InputDecoration(
                    hintText: 'tu@correo.com',
                    prefixIcon: Icon(AppIcons.envelopeSimple, size: 20),
                  ),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Contraseña'),
                PasswordField(
                  controller: _password,
                  hint: 'Mínimo 6 caracteres',
                  validator: validatePassword,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Tus datos son solo tuyos: nadie más puede verlos.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.inkSoft),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: 'Crear cuenta',
                  loading: _loading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
