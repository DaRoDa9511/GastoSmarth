import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../shared/widgets/common.dart';
import '../application/auth_controller.dart';
import 'widgets/auth_scaffold.dart';

import 'package:gastosmart/core/l10n/strings.dart';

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
      title: S.of(context).loginTitle,
      subtitle: S.of(context).loginSubtitle,
      footer: TextButton(
        onPressed: () => context.pushReplacement('/register'),
        child: Text(S.of(context).noAccount),
      ),
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) AuthErrorBanner(_error!),
                FieldLabel(S.of(context).email),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: validateEmail,
                  decoration: InputDecoration(
                    hintText: S.of(context).emailHint,
                    prefixIcon: Icon(AppIcons.envelopeSimple, size: 20),
                  ),
                ),
                const SizedBox(height: 18),
                FieldLabel(S.of(context).password),
                PasswordField(
                  controller: _password,
                  validator: validatePassword,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 28),
                LoadingButton(
                  label: S.of(context).signIn,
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
