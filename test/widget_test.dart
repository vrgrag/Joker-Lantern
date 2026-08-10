import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lanterngame/app/app.dart';
import 'package:lanterngame/core/theme/lantern_theme.dart';

void main() {
  testWidgets('app boots with the Lantern theme extension installed', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: JokerLanternApp()));
    await tester.pump();

    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).extension<LanternTheme>(), isNotNull);
  });
}
