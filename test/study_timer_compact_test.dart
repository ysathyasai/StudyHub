import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/screens/study/study_screen.dart';

Future<void> openCompactTimer(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
      home: const StudyScreen(),
    ),
  );
  final entry = find.text('Study Timer').hitTestable();
  if (entry.evaluate().isEmpty) {
    await tester.scrollUntilVisible(entry, 120);
  }
  await tester.tap(entry);
  await tester.pumpAndSettle();
}

Future<void> scrollAndPress(WidgetTester tester, String label) async {
  final buttonText = find.text(label).hitTestable();
  if (buttonText.evaluate().isEmpty) {
    await tester.scrollUntilVisible(buttonText, 100);
  }
  await tester.tap(buttonText);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('timer actions are reachable on a short screen', (tester) async {
    await openCompactTimer(tester, const Size(360, 570));
    expect(tester.takeException(), isNull);
    expect(find.text('Start').hitTestable(), findsNothing);

    await scrollAndPress(tester, 'Start');
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('24:58'), findsOneWidget);
    await scrollAndPress(tester, 'Pause');
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('24:58'), findsOneWidget);

    await scrollAndPress(tester, 'Resume');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('24:57'), findsOneWidget);
    await scrollAndPress(tester, 'Reset');
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Start').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('timer stays usable with larger text on a narrow screen', (
    tester,
  ) async {
    await openCompactTimer(tester, const Size(320, 550), textScale: 1.7);
    expect(tester.takeException(), isNull);
    await scrollAndPress(tester, 'Start');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('24:59'), findsOneWidget);
    await scrollAndPress(tester, 'Pause');
    await scrollAndPress(tester, 'Reset');
    expect(find.text('25:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
