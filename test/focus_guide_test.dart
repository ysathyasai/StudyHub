import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/screens/study/study_screen.dart';

void main() {
  Future<void> openGuide(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: StudyScreen()));
    final entry = find.textContaining(RegExp(r'^Focus (Guide|Mode)$'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
  }

  testWidgets('focus guide explains its limits without a fake device switch', (
    tester,
  ) async {
    await openGuide(tester, const Size(900, 1000));
    // On the old screen, the switch changes copy, not device behavior.
    final legacySwitch = find.byType(Switch);
    if (legacySwitch.evaluate().isNotEmpty) {
      await tester.tap(legacySwitch);
      await tester.pumpAndSettle();
    }
    expect(find.text('Distractions blocked'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Focus Guide'), findsOneWidget);
    expect(
      find.text('StudyHub does not mute notifications or block other apps.'),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Study Tools'), findsOneWidget);
    expect(find.text('Tips for a study session'), findsOneWidget);
  });

  testWidgets('quotes and all focus tips remain usable on a compact screen', (
    tester,
  ) async {
    await openGuide(tester, const Size(360, 570));
    final refresh = find.byIcon(Icons.refresh);
    await tester.scrollUntilVisible(refresh.hitTestable(), 120);
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(
      find.text("Don't watch the clock; do what it does. Keep going."),
      findsOneWidget,
    );
    final lastTip = find.text('Set clear goals');
    await tester.scrollUntilVisible(lastTip.hitTestable(), 140);
    expect(lastTip.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
