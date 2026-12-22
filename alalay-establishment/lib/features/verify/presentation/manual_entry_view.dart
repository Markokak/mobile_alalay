import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/text_width.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../l10n/l10n.dart';
import 'verify_screen.dart';

/// "Enter ID number" tab (design 05). The typed number stays visible while
/// typing; it is masked on every result and record.
class ManualEntryView extends ConsumerStatefulWidget {
  const ManualEntryView({super.key, this.header});

  /// Shown above the form, scrolling with it (the Verify tabs).
  final Widget? header;

  @override
  ConsumerState<ManualEntryView> createState() => _ManualEntryViewState();
}

class _ManualEntryViewState extends ConsumerState<ManualEntryView> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    // Clear the raw number from memory with the field.
    _controller
      ..clear()
      ..dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await runVerification(
        context,
        ref,
        idNumber: _controller.text.trim().toUpperCase(),
      );
      _controller.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final header = widget.header;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        12,
        AppDimens.pagePadding,
        24,
      ),
      children: [
        if (header != null) ...[header, const SizedBox(height: 16)],
        InfoCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.typeTitle,
                    style: AppTextStyles.title.copyWith(color: palette.primary),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.typeIntro,
                  style: AppTextStyles.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                LabeledField(
                  label: l10n.idNumberLabel,
                  child: TextFormField(
                    controller: _controller,
                    enabled: !_busy,
                    autocorrect: false,
                    enableSuggestions: false,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[A-Za-z0-9-]'),
                      ),
                      _UpperCaseFormatter(),
                    ],
                    style: AppTextStyles.subtitle.copyWith(
                      color: palette.text,
                      letterSpacing: 1,
                    ),
                    decoration: InputDecoration(
                      hintText: breakAfterHyphens(AppConfig.idNumberExampleSc),
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                    validator: (value) {
                      final v = (value ?? '').trim().toUpperCase();
                      if (v.isEmpty) return l10n.idNumberRequired;
                      if (!AppConfig.idNumberRegExp.hasMatch(v)) {
                        return l10n.idNumberFormat(
                          breakAfterHyphens(AppConfig.idNumberExampleSc),
                          breakAfterHyphens(AppConfig.idNumberExamplePwd),
                        );
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) => _verify(),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: l10n.verifyIdButton,
                  icon: Icons.search,
                  loading: _busy,
                  loadingLabel: l10n.verifyChecking,
                  onPressed: _verify,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
