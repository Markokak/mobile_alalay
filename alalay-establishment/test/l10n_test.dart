import 'dart:convert';
import 'dart:io';

import 'package:capstone_alalay/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> readArb(String name) =>
    jsonDecode(File('lib/l10n/$name').readAsStringSync())
        as Map<String, dynamic>;

Iterable<String> messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@'));

/// `{name}` and `{name, plural, ...}`, not the `{...}` of plural branches.
final _placeholder = RegExp(r'(?<![\w=])\{(\w+)[},]');

Set<String> placeholders(String message) => {
  for (final m in _placeholder.allMatches(message)) m.group(1)!,
};

void main() {
  final en = readArb('app_en.arb');
  final fil = readArb('app_fil.arb');

  test('Filipino has every English message and no others', () {
    expect(messageKeys(fil).toSet(), messageKeys(en).toSet());
  });

  test('placeholders are the same in both languages', () {
    for (final key in messageKeys(en)) {
      expect(
        placeholders(fil[key] as String),
        placeholders(en[key] as String),
        reason: key,
      );
    }
  });

  test('the Filipino file is marked for a check by a fluent speaker', () {
    expect(fil['@@x-review'], isA<String>());
    expect(File('lib/l10n/FILIPINO_REVIEW.md').existsSync(), isTrue);
  });

  test('counts show the number in both languages', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      for (final n in [1, 2, 3, 5, 11, 21]) {
        expect(l10n.transactionCount(n), contains('$n'), reason: '$locale');
        expect(l10n.receiptCount(n), contains('$n'), reason: '$locale');
        expect(l10n.totalLeftOut(n), contains('$n'), reason: '$locale');
      }
    }
    final english = lookupAppLocalizations(const Locale('en'));
    expect(english.transactionCount(1), '1 transaction');
    expect(english.transactionCount(2), '2 transactions');
  });

  test('no sample, demo, removed or out-of-scope wording in the app words', () {
    final words = [
      for (final arb in [en, fil])
        for (final key in messageKeys(arb)) (arb[key] as String).toLowerCase(),
    ].join('\n');
    for (final banned in [
      'barcode',
      'sc-demo',
      'demo:',
      'simulated',
      'gallery',
      'skip for now',
      'fake',
      'forged',
      'counterfeit',
      // Gone with paper v7.2: the store PIN, flags and typed values.
      'pin.',
      'flag',
      'weekly bnpc limit',
      'type the values',
    ]) {
      expect(words, isNot(contains(banned)), reason: banned);
    }
  });
}
