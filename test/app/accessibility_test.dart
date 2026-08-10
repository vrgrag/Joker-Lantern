import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/app/sections.dart';
import 'package:lanterngame/core/widgets/lantern_rail.dart';

import '../support/pump.dart';

void main() {
  testWidgets('the shell meets tap target and labelling guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    handle.dispose();
  });

  testWidgets('each rail slot is announced with its state and purpose', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);

    for (final section in AppSection.values) {
      // Scoped to the rail: section names also appear in page headings, which
      // carry no hint and no selection state.
      final node = tester.getSemantics(
        find.descendant(
          of: find.byType(LanternRail),
          matching: find.bySemanticsLabel(section.label),
        ),
      );
      expect(node.hint, section.tooltip, reason: section.label);
      expect(
        node.getSemanticsData().flagsCollection.isSelected,
        section == AppSection.catalog ? Tristate.isTrue : Tristate.isFalse,
        reason: '${section.label} selection state',
      );
      expect(
        node.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
        reason: '${section.label} must be activatable by a screen reader',
      );
    }

    handle.dispose();
  });
}
