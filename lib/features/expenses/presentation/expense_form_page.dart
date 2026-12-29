import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart' show MapController;
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/amount_input_formatter.dart';
import '../../../core/utils/currencies.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/location.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/osm_map.dart';
import '../../../shared/widgets/receipt.dart';
import '../../../shared/widgets/receipt_image.dart';
import '../../auth/application/auth_controller.dart';
import '../../categories/application/categories_controller.dart';
import '../../categories/data/category.dart';
import '../../scan/data/scan_repository.dart';
import '../../scan/presentation/scan_page.dart' show scanRepositoryProvider;
import '../application/expenses_controller.dart';
import '../data/expense.dart';
import 'scanned_page.dart' show isOldReceiptDate;

import 'package:gastosmart/core/l10n/strings.dart';

/// Crear, editar o confirmar un gasto leído de un recibo.
class ExpenseFormPage extends ConsumerStatefulWidget {
  const ExpenseFormPage({super.key, this.initial, this.scan});

  /// Gasto a editar (null = nuevo).
  final Expense? initial;

  /// Resultado del escaneo para prellenar (null = manual).
  final ScanResult? scan;

  @override
  ConsumerState<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends ConsumerState<ExpenseFormPage> {
  late final TextEditingController _amount;
  late final TextEditingController _merchant;
  late final TextEditingController _note;
  late DateTime _date;
  String? _categoryId;
  LatLng? _location;
  bool _locating = false;
  final _mapController = MapController();
  bool _saving = false;
  bool _triedSave = false;
  bool _saved = false;
  late final ScanRepository _scanRepo;

  bool get _isEdit => widget.initial != null;
  bool get _isScan => widget.scan != null;

  @override
  void initState() {
    super.initState();
    _scanRepo = ref.read(scanRepositoryProvider);
    final e = widget.initial;
    final s = widget.scan;
    final amount = e?.amount ?? s?.total;
    _amount = TextEditingController(
      text: amount == null
          ? ''
          : AmountInputFormatter.formatValue(
              amount,
              currency: ref.read(currencyProvider),
            ),
    );
    _merchant = TextEditingController(text: e?.merchant ?? s?.merchant ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _date = e?.spentAt ?? s?.date ?? DateTime.now();
    _categoryId = e?.categoryId ?? s?.categoryId;
    if (e != null && e.hasLocation) {
      _location = LatLng(e.latitude!, e.longitude!);
    }
  }

  @override
  void dispose() {
    // Escaneo cancelado: la foto subida ya no sirve y se borra.
    final scan = widget.scan;
    if (scan != null && !_saved) _scanRepo.discard(scan);
    _amount.dispose();
    _merchant.dispose();
    _note.dispose();
    super.dispose();
  }

  double get _amountValue => AmountInputFormatter.parse(
    _amount.text,
    currency: ref.read(currencyProvider),
  );

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      helpText: S.of(context).expenseDate,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final here = await DeviceLocation.current();
      if (!mounted) return;
      setState(() => _location = here);
      _mapController.move(here, 16);
    } on LocationException catch (e) {
      if (!mounted) return;
      final s = S.of(context);
      showAppSnack(context, switch (e.problem) {
        LocationProblem.disabled => s.locationDisabled,
        LocationProblem.denied => s.locationDenied,
        LocationProblem.unavailable => s.locationUnavailable,
      });
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    setState(() => _triedSave = true);
    if (_amountValue <= 0 || _categoryId == null) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _saving = true);
    final ctrl = ref.read(expensesControllerProvider.notifier);
    final merchant = _merchant.text.trim();
    final note = _note.text.trim();
    final base = widget.initial;
    // Al editar se conserva la hora original; al crear se usa la actual.
    final clock = base?.spentAt ?? DateTime.now();
    final expense = Expense(
      id: base?.id ?? const Uuid().v4(),
      amount: _amountValue,
      spentAt: DateTime(
        _date.year,
        _date.month,
        _date.day,
        clock.hour,
        clock.minute,
      ),
      categoryId: _categoryId,
      merchant: merchant.isEmpty ? null : merchant,
      note: note.isEmpty ? null : note,
      receiptPath: base?.receiptPath ?? widget.scan?.receiptPath,
      latitude: _location?.latitude,
      longitude: _location?.longitude,
      origin:
          base?.origin ??
          (_isScan && !widget.scan!.aiFailed
              ? ExpenseOrigin.ocr
              : ExpenseOrigin.manual),
    );
    try {
      if (_isEdit) {
        await ctrl.edit(expense);
      } else {
        await ctrl.add(expense);
      }
      _saved = true;
      if (!mounted) return;
      HapticFeedback.lightImpact();
      context.pop(true);
      showAppSnack(
        context,
        _isEdit ? S.of(context).changesSaved : S.of(context).expenseSaved,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, S.of(context).couldNotSave);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(categoriesControllerProvider).value ?? const [];
    final currency = ref.watch(currencyProvider);
    final title = _isEdit
        ? S.of(context).editExpense
        : _isScan
        ? S.of(context).reviewReceipt
        : S.of(context).newExpense;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: S.of(context).close,
          icon: const Icon(AppIcons.xBold),
          onPressed: () => context.pop(),
        ),
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          if (_isScan) _ScanBanner(scan: widget.scan!),
          _AmountField(
            controller: _amount,
            currency: currency,
            autofocus: !_isEdit && !_isScan,
            error: _triedSave && _amountValue <= 0,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 24),
          FieldLabel(S.of(context).category),
          _CategoryPicker(
            categories: categories,
            selected: _categoryId,
            error: _triedSave && _categoryId == null,
            onSelect: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 22),
          FieldLabel(S.of(context).merchant),
          TextField(
            controller: _merchant,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: S.of(context).whereWasIt,
              prefixIcon: Icon(AppIcons.storefront, size: 20),
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (!_isEdit && _merchant.text.trim().isEmpty)
            _FrequentMerchants(
              merchants: ref.watch(frequentMerchantsProvider).value ?? const [],
              onPick: (m) => setState(() => _merchant.text = m),
            ),
          const SizedBox(height: 18),
          FieldLabel(S.of(context).date),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: const InputDecoration(
                prefixIcon: Icon(AppIcons.calendarBlank, size: 20),
                suffixIcon: Icon(AppIcons.caretDownBold, size: 14),
              ),
              child: Text(_dateLabel(_date)),
            ),
          ),
          if (_isScan && isOldReceiptDate(_date))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    AppIcons.warningCircleBold,
                    size: 16,
                    color: AppColors.tomato,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      S.of(context).oldReceiptDate(Fmt.date(_date)),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.tomato,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          FieldLabel(S.of(context).noteOptional),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: S.of(context).noteHint),
          ),
          const SizedBox(height: 22),
          FieldLabel(S.of(context).locationOptional),
          _LocationPicker(
            location: _location,
            controller: _mapController,
            locating: _locating,
            color: categories
                .where((c) => c.id == _categoryId)
                .map((c) => c.color)
                .firstOrNull,
            onPick: (p) => setState(() => _location = p),
            onUseMine: _useMyLocation,
            onClear: () => setState(() => _location = null),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.paper,
                  ),
                )
              : Text(
                  _isEdit
                      ? S.of(context).saveChanges
                      : S.of(context).saveExpense,
                ),
        ),
      ),
    );
  }
}

/// `Hoy, 2 dic 2026` · `Ayer, 1 dic 2026` · `28 nov 2026`
String _dateLabel(DateTime d) {
  final rel = Fmt.relativeDay(d);
  return (rel == S.current.today || rel == S.current.yesterday)
      ? '$rel, ${Fmt.date(d)}'
      : Fmt.date(d);
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.controller,
    required this.currency,
    required this.autofocus,
    required this.error,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String currency;
  final bool autofocus;
  final bool error;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.money(size: 46, weight: FontWeight.w700);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: error ? AppColors.tomato : AppColors.line,
          width: error ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            error
                ? S.of(context).enterAmount
                : S.of(context).amountIn(currency),
            style: AppTypography.label(
              color: error ? AppColors.tomato : AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                Currencies.of(currency).symbol,
                style: style.copyWith(color: AppColors.inkFaint),
              ),
              const SizedBox(width: 6),
              IntrinsicWidth(
                child: TextField(
                  controller: controller,
                  autofocus: autofocus,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: Currencies.of(currency).decimals > 0,
                  ),
                  inputFormatters: [AmountInputFormatter(currency: currency)],
                  onChanged: (_) => onChanged(),
                  style: style,
                  cursorColor: AppColors.tomato,
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: style.copyWith(color: AppColors.line),
                    filled: false,
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({
    required this.categories,
    required this.selected,
    required this.error,
    required this.onSelect,
  });

  final List<Category> categories;
  final String? selected;
  final bool error;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in categories)
              Pressable(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(c.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: selected == c.id ? c.color : AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected == c.id ? c.color : AppColors.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        c.icon,
                        size: 17,
                        color: selected == c.id ? AppColors.card : c.color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        c.label,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: selected == c.id
                              ? AppColors.card
                              : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 2),
            child: Text(
              S.of(context).pickCategory,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.tomato),
            ),
          ),
      ],
    );
  }
}

class _ScanBanner extends StatelessWidget {
  const _ScanBanner({required this.scan});

  final ScanResult scan;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.mustardSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 54,
              height: 68,
              child: ReceiptImage(path: scan.imagePath),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkStamp(
                  text: scan.aiFailed
                      ? S.of(context).photoSaved
                      : S.of(context).readByAi,
                  angle: -0.04,
                ),
                const SizedBox(height: 8),
                Text(
                  scan.aiFailed
                      ? S.of(context).aiFailed
                      : S.of(context).checkBeforeSave,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mini mapa OSM: tocar marca el lugar del gasto.
class _LocationPicker extends StatelessWidget {
  const _LocationPicker({
    required this.location,
    required this.controller,
    required this.locating,
    required this.color,
    required this.onPick,
    required this.onUseMine,
    required this.onClear,
  });

  final LatLng? location;
  final MapController controller;
  final bool locating;
  final Color? color;
  final ValueChanged<LatLng> onPick;
  final VoidCallback onUseMine;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final here = location;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 190,
            child: OsmMap(
              controller: controller,
              center: here ?? OsmMap.latinAmerica,
              zoom: here == null ? 3 : 16,
              onTap: onPick,
              pins: [
                if (here != null)
                  MapPin(
                    point: here,
                    color: color ?? AppColors.tomato,
                    icon: AppIcons.mapPin,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          s.tapMapToPlace,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.inkFaint),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: locating ? null : onUseMine,
              icon: locating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(AppIcons.crosshair, size: 18),
              label: Text(s.useMyLocation),
            ),
            if (here != null)
              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(AppIcons.trash, size: 18),
                label: Text(s.removeLocation),
              ),
          ],
        ),
      ],
    );
  }
}

/// Sugerencias de comercios frecuentes (consulta SQL a la base local).
class _FrequentMerchants extends StatelessWidget {
  const _FrequentMerchants({required this.merchants, required this.onPick});

  final List<String> merchants;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    if (merchants.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            S.of(context).frequentMerchants.toUpperCase(),
            style: AppTypography.label(),
          ),
          for (final m in merchants)
            ActionChip(
              label: Text(m),
              visualDensity: VisualDensity.compact,
              onPressed: () => onPick(m),
            ),
        ],
      ),
    );
  }
}
