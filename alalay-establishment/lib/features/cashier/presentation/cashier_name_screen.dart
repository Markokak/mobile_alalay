import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/widgets/auth_hero.dart';
import '../data/current_cashier.dart';

/// Sign-in, step 2 of 2 (design 01): the cashier on duty types his or her
/// name. Also opened from Settings ("Change cashier").
class CashierNameScreen extends ConsumerStatefulWidget {
  const CashierNameScreen({super.key});

  @override
  ConsumerState<CashierNameScreen> createState() => _CashierNameScreenState();
}

class _CashierNameScreenState extends ConsumerState<CashierNameScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fieldKey = GlobalKey();
  final _name = TextEditingController();

  /// Who was on duty when the screen opened; null during sign-in.
  String? _onDuty;

  @override
  void initState() {
    super.initState();
    _onDuty = ref.read(currentCashierProvider);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validate(AppLocalizations l10n, String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return l10n.cashierNameRequired;
    if (name.length > AppConfig.cashierNameMaxLength) {
      return l10n.cashierNameTooLong(AppConfig.cashierNameMaxLength);
    }
    return null;
  }

  Future<void> _proceed() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      scrollIntoView(_fieldKey);
      return;
    }
    await ref.read(currentCashierProvider.notifier).setName(_name.text);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final store = ref.watch(authSessionProvider)?.establishment;
    final onDuty = _onDuty;

    final form = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.dutyTitle,
              style: AppTextStyles.headline.copyWith(color: palette.primary),
            ),
          ),
          if (store != null) ...[
            const SizedBox(height: 4),
            Text(
              [
                store.name,
                store.branch,
              ].where((s) => s.trim().isNotEmpty).join(' · '),
              style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            l10n.dutyIntro,
            style: AppTextStyles.body.copyWith(color: palette.textSecondary),
          ),
          if (onDuty != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.dutyNow(onDuty),
              style: AppTextStyles.body.copyWith(color: palette.text),
            ),
          ],
          const SizedBox(height: 20),
          LabeledField(
            key: _fieldKey,
            label: l10n.cashierNameLabel,
            child: TextFormField(
              controller: _name,
              autocorrect: false,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => _validate(l10n, v),
              onFieldSubmitted: (_) => _proceed(),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: l10n.dutyProceed,
            icon: Icons.arrow_forward,
            onPressed: _proceed,
          ),
          if (onDuty == null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => ref.read(authSessionProvider.notifier).logout(),
              icon: const Icon(Icons.logout),
              label: Text(l10n.dutySignOut),
            ),
          ],
        ],
      ),
    );

    // "Change cashier": a normal page with the header and a back button.
    if (onDuty != null) {
      return AppScaffold(onBack: () => context.pop(), body: form);
    }

    return Scaffold(
      backgroundColor: palette.background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHero(caption: l10n.signInStep(2, 2)),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppDimens.pagePadding + 4,
                4,
                AppDimens.pagePadding + 4,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: form,
            ),
          ],
        ),
      ),
    );
  }
}
