import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/screens/study_timer/study_timer_screen.dart';

const completionTitle = '🎉 Session Complete!';

Future<void> openTimer(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(900, 1000);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(const MaterialApp(home: StudyTimerScreen()));
}

Future<void> press(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
}

void main() {
  testWidgets('pausing freezes the countdown and resuming keeps it', (
    tester,
  ) async {
    await openTimer(tester);
    await press(tester, 'Start');
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('24:50'), findsOneWidget);

    await press(tester, 'Pause');
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('24:50'), findsOneWidget);

    final resumeLabel =
        find.text('Resume').evaluate().isNotEmpty ? 'Resume' : 'Start';
    await press(tester, resumeLabel);
    expect(find.text('24:50'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('24:49'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('finishes once at zero and can start another session', (
    tester,
  ) async {
    await openTimer(tester);
    await press(tester, 'Start');
    await tester.pump(const Duration(minutes: 24, seconds: 59));
    expect(find.text('00:01'), findsOneWidget);
    expect(find.text(completionTitle), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text(completionTitle), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(completionTitle), findsOneWidget);

    await press(tester, 'Start Another');
    await tester.pumpAndSettle();
    expect(find.text(completionTitle), findsNothing);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('24:59'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dismissed completion starts a fresh countdown on Start', (
    tester,
  ) async {
    await openTimer(tester);
    await press(tester, 'Start');
    await tester.pump(const Duration(minutes: 25));
    await tester.pumpAndSettle();
    expect(find.text(completionTitle), findsOneWidget);

    await press(tester, 'OK');
    await tester.pumpAndSettle();
    expect(find.text('00:00'), findsOneWidget);
    await press(tester, 'Start');
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a paused session can reset to the chosen duration', (
    tester,
  ) async {
    await openTimer(tester);
    await tester.tap(find.byType(DropdownButton<int>).first);
    await tester.pumpAndSettle();
    await press(tester, '5');
    await tester.pumpAndSettle();
    expect(find.text('05:00'), findsOneWidget);
    await press(tester, 'Start');
    await tester.pump(const Duration(seconds: 9));
    await press(tester, 'Pause');
    expect(find.text('04:51'), findsOneWidget);
    await press(tester, 'Reset');
    expect(find.text('05:00'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('05:00'), findsOneWidget);
    expect(find.text(completionTitle), findsNothing);
  });
}
