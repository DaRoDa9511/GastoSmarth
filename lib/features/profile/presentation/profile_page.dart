import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../../core/config/env.dart';
import '../../../core/router/app_shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/receipt.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/user_profile.dart';
import '../../categories/application/categories_controller.dart';
import '../../expenses/application/expenses_controller.dart';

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
        title: const Text('Tu nombre'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().length >= 2) {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(user.copyWith(fullName: name.trim()));
    }
  }

  Future<void> _pickCurrency(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    const options = {
      'COP': 'Peso colombiano',
      'USD': 'Dólar estadounidense',
      'EUR': 'Euro',
    };
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Moneda', style: AppTypography.title(size: 20)),
            const SizedBox(height: 8),
            for (final e in options.entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(e.value),
                leading: Text(e.key, style: AppTypography.money(size: 14)),
                trailing: e.key == user.currency
                    ? const Icon(AppIcons.checkBold, color: AppColors.tomato)
                    : null,
                onTap: () => Navigator.pop(context, e.key),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (picked != null && picked != user.currency) {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(user.copyWith(currency: picked));
    }
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tus gastos quedan guardados en tu cuenta.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.tomato),
            child: const Text('Cerrar sesión'),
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
    final categories = ref.watch(categoriesControllerProvider).value ?? const [];
    if (user == null) return const SizedBox.shrink();

    final scanned = expenses.where((e) => e.isScanned).length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, kNavClearance),
          children: [
            Text('Perfil', style: AppTypography.display(size: 30)),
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
                          style: AppTypography.title(size: 20, color: AppColors.card),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.fullName, style: AppTypography.title(size: 20)),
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
                      _Stat(label: 'Gastos', value: '${expenses.length}'),
                      _Stat(label: 'Escaneados', value: '$scanned'),
                      _Stat(label: 'Categorías', value: '${categories.length}'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const FieldLabel('Cuenta'),
            _Group(
              children: [
                _Item(
                  icon: AppIcons.userCircle,
                  title: 'Nombre',
                  value: user.fullName,
                  onTap: () => _editName(context, ref, user),
                ),
                _Item(
                  icon: AppIcons.coins,
                  title: 'Moneda',
                  value: user.currency,
                  onTap: () => _pickCurrency(context, ref, user),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const FieldLabel('Organización'),
            _Group(
              children: [
                _Item(
                  icon: AppIcons.squaresFour,
                  title: 'Categorías',
                  value: '${categories.length}',
                  onTap: () => context.push('/categories'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const FieldLabel('Acerca de'),
            _Group(
              children: [
                const _Item(
                  icon: AppIcons.info,
                  title: 'Versión',
                  value: '1.0.0 · MVP',
                ),
                _Item(
                  icon: AppIcons.database,
                  title: 'Datos',
                  value: Env.useMockData ? 'De ejemplo' : 'Supabase',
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
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value, style: AppTypography.money(size: 20)),
            const SizedBox(height: 2),
            Text(label.toUpperCase(), style: AppTypography.label()),
          ],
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
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.inkSoft),
              ),
            ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(AppIcons.caretRightBold, size: 14, color: AppColors.inkFaint),
          ],
        ],
      ),
    );
  }
}
