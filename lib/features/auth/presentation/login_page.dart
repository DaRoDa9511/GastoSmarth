import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../shared/widgets/common.dart';
import '../application/auth_controller.dart';
import 'widgets/auth_scaffold.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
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
        .signIn(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
    // Si no hay error, el router redirige solo al inicio.
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Hola de nuevo',
      subtitle: 'Entra para seguir con tus cuentas al día.',
      footer: TextButton(
        onPressed: () => context.pushReplacement('/register'),
        child: const Text('¿No tienes cuenta? Crea una'),
      ),
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) AuthErrorBanner(_error!),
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
                  validator: validatePassword,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 28),
                LoadingButton(
                  label: 'Entrar',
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
