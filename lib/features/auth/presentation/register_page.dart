import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/common.dart';
import '../application/auth_controller.dart';
import 'widgets/auth_scaffold.dart';

import 'package:gastosmart/core/l10n/strings.dart';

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
      title: S.of(context).registerTitle,
      subtitle: S.of(context).registerSubtitle,
      footer: TextButton(
        onPressed: () => context.pushReplacement('/login'),
        child: Text(S.of(context).alreadyAccount),
      ),
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null)
                  AuthErrorBanner(
                    _error!,
                    info: _error == S.of(context).confirmEmail,
                  ),
                FieldLabel(S.of(context).name),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => (v?.trim().length ?? 0) < 2
                      ? S.of(context).writeYourName
                      : null,
                  decoration: InputDecoration(
                    hintText: S.of(context).nameHint,
                    prefixIcon: Icon(AppIcons.user, size: 20),
                  ),
                ),
                const SizedBox(height: 18),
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
                  hint: S.of(context).minPassword,
                  validator: validatePassword,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 14),
                Text(
                  S.of(context).privacyNote,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.inkSoft),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: S.of(context).createAccount,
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
