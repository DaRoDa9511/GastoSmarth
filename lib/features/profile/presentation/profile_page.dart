import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/config/env.dart';
import '../../../core/router/app_shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currencies.dart';
import '../../../core/utils/errors.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/receipt.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/user_profile.dart';
import '../../categories/application/categories_controller.dart';
import '../../expenses/application/expenses_controller.dart';

import 'package:gastosmart/core/l10n/strings.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final ctrl = TextEditingController(text: user.fullName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).yourName),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.of(context).cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text),
            child: Text(S.of(context).save),
          ),
        ],
      ),
    );
    if (name != null && name.trim().length >= 2) {
      try {
        await ref
            .read(authControllerProvider.notifier)
            .updateProfile(user.copyWith(fullName: name.trim()));
      } catch (err) {
        if (context.mounted) showAppSnack(context, friendlyError(err));
      }
    }
  }

  Future<void> _pickLanguage(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final current = ref.read(languageProvider);
    final picked = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Text(S.of(context).language, style: AppTypography.title(size: 20)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: Text(
                S.of(context).languageIntro,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.inkSoft),
              ),
            ),
            for (final code in S.supported)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: SizedBox(
                  width: 44,
                  child: Text(
                    code.toUpperCase(),
                    style: AppTypography.money(size: 14),
                  ),
                ),
                title: Text(S.of(context).languageName(code)),
                trailing: code == current
                    ? const Icon(AppIcons.checkBold, color: AppColors.tomato)
                    : null,
                onTap: () => Navigator.pop(context, code),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && picked != current) {
      try {
        await ref
            .read(authControllerProvider.notifier)
            .updateProfile(user.copyWith(language: picked));
      } catch (err) {
        if (context.mounted) showAppSnack(context, friendlyError(err));
      }
    }
  }

  Future<void> _pickCurrency(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      // Por encima de la barra inferior de las pestañas.
      useRootNavigator: true,
      // La lista es larga: la hoja ocupa hasta el 80 % de la pantalla
      // y se desplaza por dentro.
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Text(
                S.of(context).currencyWord,
                style: AppTypography.title(size: 20),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: Text(
                  S.of(context).currencyIntro,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.inkSoft),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in Currencies.all)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 24,
                        ),
                        title: Text(
                          S
                              .of(context)
                              .currencyLabel(c.code, c.name, c.country)
                              .$1,
                        ),
                        subtitle: Text(
                          '${S.of(context).currencyLabel(c.code, c.name, c.country).$2} · ${c.symbol}',
                        ),
                        leading: SizedBox(
                          width: 44,
                          child: Text(
                            c.code,
                            style: AppTypography.money(size: 14),
                          ),
                        ),
                        trailing: c.code == user.currency
                            ? const Icon(
                                AppIcons.checkBold,
                                color: AppColors.tomato,
                              )
                            : null,
                        onTap: () => Navigator.pop(context, c.code),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (picked != null && picked != user.currency) {
      try {
        await ref
            .read(authControllerProvider.notifier)
            .updateProfile(user.copyWith(currency: picked));
      } catch (err) {
        if (context.mounted) showAppSnack(context, friendlyError(err));
      }
    }
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).signOutQ),
        content: Text(S.of(context).signOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(S.of(context).cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.tomato),
            child: Text(S.of(context).signOut),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;
    final expenses = ref.watch(expensesControllerProvider).value ?? const [];
    final categories =
        ref.watch(categoriesControllerProvider).value ?? const [];
    if (user == null) return const SizedBox.shrink();

    final scanned = expenses.where((e) => e.isScanned).length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, kNavClearance),
          children: [
            Text(S.of(context).profile, style: AppTypography.display(size: 30)),
            const SizedBox(height: 20),
            ReceiptCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.tomato,
                        child: Text(
                          user.initials,
                          style: AppTypography.title(
                            size: 20,
                            color: AppColors.card,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: AppTypography.title(size: 20),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.email,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const DashedDivider(height: 32),
                  Row(
                    children: [
                      _Stat(
                        label: S.of(context).expensesWord,
                        value: '${expenses.length}',
                      ),
                      _Stat(
                        label: S.of(context).scanned,
                        value: '$scanned',
                        onTap: () => context.push('/scanned'),
                      ),
                      _Stat(
                        label: S.of(context).categories,
                        value: '${categories.length}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            FieldLabel(S.of(context).account),
            _Group(
              children: [
                _Item(
                  icon: AppIcons.userCircle,
                  title: S.of(context).name,
                  value: user.fullName,
                  onTap: () => _editName(context, ref, user),
                ),
                _Item(
                  icon: AppIcons.coins,
                  title: S.of(context).currencyWord,
                  value: user.currency,
                  onTap: () => _pickCurrency(context, ref, user),
                ),
                _Item(
                  icon: AppIcons.language,
                  title: S.of(context).language,
                  value: S
                      .of(context)
                      .languageName(ref.watch(languageProvider)),
                  onTap: () => _pickLanguage(context, ref, user),
                ),
              ],
            ),
            const SizedBox(height: 22),
            FieldLabel(S.of(context).organization),
            _Group(
              children: [
                _Item(
                  icon: AppIcons.squaresFour,
                  title: S.of(context).categories,
                  value: '${categories.length}',
                  onTap: () => context.push('/categories'),
                ),
                _Item(
                  icon: AppIcons.receipt,
                  title: S.of(context).scannedReceipts,
                  value: '$scanned',
                  onTap: () => context.push('/scanned'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            FieldLabel(S.of(context).about),
            _Group(
              children: [
                _Item(
                  icon: AppIcons.info,
                  title: S.of(context).version,
                  value: '1.0.0 · MVP',
                ),
                _Item(
                  icon: AppIcons.database,
                  title: S.of(context).data,
                  value: Env.useMockData
                      ? S.of(context).sampleData
                      : 'Supabase',
                ),
              ],
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: () => _signOut(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.tomato,
                side: const BorderSide(color: AppColors.tomato),
              ),
              icon: const Icon(AppIcons.signOutBold, size: 18),
              label: Text(S.of(context).signOut),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Text(value, style: AppTypography.money(size: 20)),
            const SizedBox(height: 2),
            Text(label.toUpperCase(), style: AppTypography.label()),
          ],
        ),
      ),
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: AppColors.line.withValues(alpha: 0.7)),
    ),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(indent: 56),
          children[i],
        ],
      ],
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.title,
    this.value,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      leading: Icon(icon, color: AppColors.ink),
      title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: Text(
                value!,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.inkSoft),
              ),
            ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              AppIcons.caretRightBold,
              size: 14,
              color: AppColors.inkFaint,
            ),
          ],
        ],
      ),
    );
  }
}
