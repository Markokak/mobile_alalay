import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/primary_button.dart';
import 'verify_screen.dart';

class ManualEntryView extends ConsumerStatefulWidget {
  const ManualEntryView({super.key});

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
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Semantics(
          header: true,
          child: Text('Type the ID number', style: AppTextStyles.subtitle),
        ),
        const SizedBox(height: 4),
        Text(
          'Use this when the QR code will not scan.',
          style: AppTextStyles.muted,
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _controller,
            enabled: !_busy,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
              _UpperCaseFormatter(),
            ],
            style: AppTextStyles.subtitle.copyWith(letterSpacing: 1),
            decoration: const InputDecoration(
              labelText: 'ID number',
              hintText: 'SC-XXXX-0000-0000',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: (value) {
              final v = (value ?? '').trim().toUpperCase();
              if (v.isEmpty) return 'Enter the ID number.';
              if (!AppConfig.idNumberRegExp.hasMatch(v)) {
                return AppConfig.idNumberHint;
              }
              return null;
            },
            onFieldSubmitted: (_) => _verify(),
          ),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Verify ID',
          icon: Icons.verified_user_outlined,
          loading: _busy,
          onPressed: _verify,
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
