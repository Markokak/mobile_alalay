import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Scrolls the page to a message or field right after it changed, for
/// buttons that sit far from it. [key] goes on the widget to show, with the
/// space above it included; its top goes to the top of the page, or under
/// the phone's status bar on a page without a fixed header.
void scrollIntoView(GlobalKey key) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final target = key.currentContext;
    if (target == null) return;
    final page = Scrollable.maybeOf(target);
    final box = target.findRenderObject();
    if (page == null || box == null) return;

    final pageTop = (page.context.findRenderObject()! as RenderBox)
        .localToGlobal(Offset.zero)
        .dy;
    final covered = math.max(0.0, MediaQuery.paddingOf(target).top - pageTop);
    final offset =
        RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset -
        covered;
    final position = page.position;
    unawaited(
      position.animateTo(
        offset.clamp(position.minScrollExtent, position.maxScrollExtent),
        duration: const Duration(milliseconds: 200),
        curve: Curves.ease,
      ),
    );
  });
}
