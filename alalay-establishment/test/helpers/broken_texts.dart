import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The words on screen that are broken between two lines, and the texts
/// that are cut off with "…". Needs the app's own fonts: the default test
/// font is wider than any phone font.
///
/// A break after a hyphen ("mag-log in") is a normal one, and so is one at
/// a zero-width space. [mayBeCut] lists texts that show only their start on
/// purpose.
Set<String> brokenTexts(
  WidgetTester tester, {
  bool Function(String text)? mayBeCut,
}) {
  final broken = <String>{};

  void check(String text, List<ui.TextBox> Function(TextSelection) boxesOf) {
    for (final word in RegExp(r'[^\s\-–—\u200B\uFFFC]+').allMatches(text)) {
      final lines = {
        for (final box in boxesOf(
          TextSelection(baseOffset: word.start, extentOffset: word.end),
        ))
          box.top.round(),
      };
      if (lines.length > 1) broken.add('split: "${word[0]}" in "$text"');
    }
  }

  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    final text = paragraph.text.toPlainText(includeSemanticsLabels: false);
    if (paragraph.didExceedMaxLines) {
      if (!(mayBeCut?.call(text) ?? false)) broken.add('cut off: "$text"');
      continue;
    }
    check(
      text,
      (selection) => paragraph.getBoxesForSelection(
        selection,
        boxHeightStyle: ui.BoxHeightStyle.max,
      ),
    );
  }

  // Selectable text is drawn like a field with many lines.
  for (final element in find.byType(EditableText).evaluate()) {
    final state = (element as StatefulElement).state as EditableTextState;
    if (state.widget.maxLines == 1) continue;
    check(
      state.textEditingValue.text,
      state.renderEditable.getBoxesForSelection,
    );
  }
  return broken;
}
