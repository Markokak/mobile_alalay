import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/alalay_header.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../data/cashier_list_repository.dart';
import '../data/establishment_repository.dart';
import '../domain/cashier_name.dart';

/// PIN-guarded editor for the cashier list. Reached from Settings
/// (`/settings/cashiers`) and from the cashier picker.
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
    Future.microtask(unlock.lock);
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
      title: 'Add cashier',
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
      title: 'Rename cashier',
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove cashier?'),
        content: Text('${cashier.name} will be removed from the list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.errorForeground,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _draft = _list.where((c) => c.id != cashier.id).toList());
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(cashierListProvider.notifier).applyDraft(_list);
      if (mounted) Navigator.of(context).pop();
    } on PinRequiredException catch (e) {
      setState(() => _error = e.userMessage);
    } on ApiException catch (e) {
      // The list now shows what the server saved; drop the stale draft.
      setState(() {
        _draft = null;
        _error = e.isConnectivity
            ? 'Changing the cashier list needs a connection. ${e.userMessage}'
            : e.userMessage;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when the stored list changes.
    ref.watch(cashierListProvider);
    final list = _list;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Discard changes?'),
            content: const Text(
              'Your edits to the cashier list are not saved.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Keep editing'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Discard'),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) {
          setState(() => _draft = null);
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AlalayHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 20, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Edit cashier list',
                        style: AppTextStyles.title,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error != null) ...[
                    StatusBanner(tone: BannerTone.error, title: _error!),
                    const SizedBox(height: 12),
                  ],
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'The list is empty. Add at least one cashier.',
                        style: AppTextStyles.muted,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final c in list)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AppDimens.radiusCard,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ListTile(
                        minVerticalPadding: 12,
                        title: Text(c.name, style: AppTextStyles.subtitle),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Rename ${c.name}',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: _saving ? null : () => _rename(c),
                            ),
                            IconButton(
                              tooltip: 'Remove ${c.name}',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.errorForeground,
                              ),
                              onPressed: _saving ? null : () => _delete(c),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedAppButton(
                    label: 'Add cashier',
                    icon: Icons.person_add_alt_1,
                    onPressed: _saving ? null : _add,
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: PrimaryButton(
                label: 'Save changes',
                loading: _saving,
                onPressed: _dirty && list.isNotEmpty ? _save : null,
              ),
            ),
          ],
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
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: CashierNameRules.maxLength,
          decoration: const InputDecoration(
            labelText: 'Cashier name',
            counterText: '',
          ),
          validator: (v) => CashierNameRules.validate(
            v ?? '',
            widget.existing,
            ignoreId: widget.ignoreId,
          ),
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
