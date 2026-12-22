import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../data/cashier_list_repository.dart';
import '../data/establishment_repository.dart';
import '../domain/cashier_name.dart';

/// PIN-guarded editor for the cashier list. Reached from Settings
/// (`/settings/cashiers`, after the PIN) and from the cashier picker.
class EditCashierListScreen extends ConsumerStatefulWidget {
  const EditCashierListScreen({super.key});

  @override
  ConsumerState<EditCashierListScreen> createState() =>
      _EditCashierListScreenState();
}

class _EditCashierListScreenState extends ConsumerState<EditCashierListScreen> {
  List<CashierName>? _draft;
  bool _saving = false;
  String? _error;
  final _errorKey = GlobalKey();
  late final PinUnlockNotifier _pinUnlock;

  @override
  void initState() {
    super.initState();
    _pinUnlock = ref.read(pinUnlockProvider.notifier);
  }

  @override
  void dispose() {
    // Leaving the editor asks for the PIN again next time. Deferred so the
    // router is not notified while the tree is locked.
    final unlock = _pinUnlock;
    unawaited(Future.microtask(unlock.lock));
    super.dispose();
  }

  List<CashierName> get _list =>
      _draft ?? ref.read(cashierListProvider).value ?? const [];

  bool get _dirty {
    final original = ref.read(cashierListProvider).value ?? const [];
    final draft = _draft;
    if (draft == null) return false;
    if (draft.length != original.length) return true;
    for (var i = 0; i < draft.length; i++) {
      if (draft[i] != original[i]) return true;
    }
    return false;
  }

  Future<void> _add() async {
    final name = await showCashierNameDialog(
      context,
      title: context.l10n.dutyAddCashier,
      existing: _list,
    );
    if (name == null) return;
    setState(
      () => _draft = [
        ..._list,
        CashierName(id: CashierListRepository.newLocalId(), name: name),
      ],
    );
  }

  Future<void> _rename(CashierName cashier) async {
    final name = await showCashierNameDialog(
      context,
      title: context.l10n.cashierRenameTitle,
      existing: _list,
      initial: cashier.name,
      ignoreId: cashier.id,
    );
    if (name == null) return;
    setState(
      () => _draft = [
        for (final c in _list) c.id == cashier.id ? c.copyWith(name: name) : c,
      ],
    );
  }

  Future<void> _delete(CashierName cashier) async {
    final l10n = context.l10n;
    final palette = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.cashierRemoveTitle),
        content: Text(l10n.cashierRemoveBody(cashier.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: palette.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.cashierRemove),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _draft = _list.where((c) => c.id != cashier.id).toList());
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(cashierListProvider.notifier).applyDraft(_list);
      if (mounted) Navigator.of(context).pop();
    } on PinRequiredException {
      setState(() => _error = l10n.pinRequired);
      scrollIntoView(_errorKey);
    } on ApiException catch (e) {
      // The list now shows what the server saved; drop the stale draft.
      setState(() {
        _draft = null;
        _error = e.isConnectivity
            ? '${l10n.cashierListNeedsConnection} ${l10n.apiError(e)}'
            : l10n.apiError(e);
      });
      scrollIntoView(_errorKey);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmLeave() async {
    final l10n = context.l10n;
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardTitle),
        content: Text(l10n.discardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.keepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      setState(() => _draft = null);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    // Rebuild when the stored list changes.
    final stored = ref.watch(cashierListProvider);
    final list = _list;
    final notLoaded = _draft == null && stored.value == null;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: AppScaffold(
        title: l10n.cashierListTitle,
        onBack: () => Navigator.of(context).maybePop(),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.cashierListIntro,
              style: AppTextStyles.body.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              StatusBanner(
                key: _errorKey,
                tone: BannerTone.error,
                title: l10n.cashierListNotSaved,
                message: _error,
                liveRegion: true,
              ),
              const SizedBox(height: 12),
            ],
            if (stored.isLoading && _draft == null)
              const LoadingView()
            else if (notLoaded && stored.hasError)
              ErrorView(
                error: stored.error!,
                onRetry: () => ref.invalidate(cashierListProvider),
              )
            else if (list.isEmpty)
              StateMessage(
                icon: Icons.group_outlined,
                title: l10n.cashierListEmpty,
              ),
            for (final c in list)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(AppDimens.radiusCard),
                  border: Border.fromBorderSide(palette.borderSide),
                ),
                child: Row(
                  children: [
                    InitialsAvatar(name: c.name, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        c.name,
                        style: AppTextStyles.subtitle.copyWith(
                          color: palette.text,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.cashierRenameTooltip(c.name),
                      icon: Icon(Icons.edit_outlined, color: palette.primary),
                      onPressed: _saving ? null : () => _rename(c),
                    ),
                    IconButton(
                      tooltip: l10n.cashierRemoveTooltip(c.name),
                      icon: Icon(Icons.delete_outline, color: palette.error),
                      onPressed: _saving ? null : () => _delete(c),
                    ),
                  ],
                ),
              ),
            if (!notLoaded) ...[
              const SizedBox(height: 8),
              OutlinedAppButton(
                label: l10n.dutyAddCashier,
                icon: Icons.person_add_alt_1,
                onPressed: _saving ? null : _add,
              ),
            ],
          ],
        ),
        bottom: PrimaryButton(
          label: l10n.saveChanges,
          loading: _saving,
          onPressed: _dirty && list.isNotEmpty ? _save : null,
        ),
      ),
    );
  }
}

/// Text dialog for adding or renaming a cashier. Returns the trimmed name.
Future<String?> showCashierNameDialog(
  BuildContext context, {
  required String title,
  required List<CashierName> existing,
  String? initial,
  String? ignoreId,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _CashierNameDialog(
      title: title,
      existing: existing,
      initial: initial,
      ignoreId: ignoreId,
    ),
  );
}

class _CashierNameDialog extends StatefulWidget {
  const _CashierNameDialog({
    required this.title,
    required this.existing,
    this.initial,
    this.ignoreId,
  });

  final String title;
  final List<CashierName> existing;
  final String? initial;
  final String? ignoreId;

  @override
  State<_CashierNameDialog> createState() => _CashierNameDialogState();
}

class _CashierNameDialogState extends State<_CashierNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: LabeledField(
          label: l10n.cashierNameLabel,
          child: TextFormField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            maxLength: CashierNameRules.maxLength,
            decoration: const InputDecoration(counterText: ''),
            validator: (v) => switch (CashierNameRules.validate(
              v ?? '',
              widget.existing,
              ignoreId: widget.ignoreId,
            )) {
              null => null,
              CashierNameError.empty => l10n.cashierNameRequired,
              CashierNameError.tooLong => l10n.cashierNameTooLong(
                CashierNameRules.maxLength,
              ),
              CashierNameError.duplicate => l10n.cashierNameDuplicate,
            },
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}
