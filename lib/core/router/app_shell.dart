import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../local/offline.dart';
import '../theme/app_colors.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Espacio inferior que deben dejar las pantallas para no quedar bajo la barra.
const kNavClearance = 112.0;

/// Contenedor de las pestañas principales con barra flotante tipo "ticket".
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _goTo(int index) {
    HapticFeedback.selectionClick();
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(offlineProvider);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: offline
          ? Column(
              children: [
                const _OfflineBanner(),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: shell,
                  ),
                ),
              ],
            )
          : shell,
      bottomNavigationBar: keyboardOpen
          ? null
          : _NavBar(current: shell.currentIndex, onSelect: _goTo),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: 76,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                height: 66,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _item(
                      0,
                      AppIcons.house,
                      AppIcons.houseBold,
                      S.of(context).navHome,
                    ),
                    _item(
                      1,
                      AppIcons.receipt,
                      AppIcons.receiptBold,
                      S.of(context).navExpenses,
                    ),
                    const SizedBox(width: 76),
                    _item(
                      2,
                      AppIcons.sparkle,
                      AppIcons.sparkleBold,
                      S.of(context).navAssistant,
                    ),
                    _item(
                      3,
                      AppIcons.user,
                      AppIcons.userBold,
                      S.of(context).navProfile,
                    ),
                  ],
                ),
              ),
              Positioned(top: 0, child: _ScanButton()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, IconData active, String label) {
    final selected = index == current;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: () => onSelect(index),
          radius: 32,
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  selected ? active : icon,
                  key: ValueKey(selected),
                  size: 23,
                  color: selected ? AppColors.paper : AppColors.inkFaint,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                width: selected ? 18 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.tomato,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: S.of(context).scanReceipt,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          context.push('/scan');
        },
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.tomato,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.paper, width: 5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55E2512B),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(AppIcons.scanBold, color: AppColors.card, size: 26),
        ),
      ),
    );
  }
}

/// Aviso de que los datos vienen de la base local (SQLite).
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.mustardSoft,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Icon(AppIcons.wifiOff, size: 16, color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  S.of(context).offlineBanner,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
