import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/flashcard_model.dart';
import 'package:studyhub/models/note_model.dart';
import 'package:studyhub/models/task_model.dart';
import 'package:studyhub/screens/home/home_screen.dart';
import 'package:studyhub/screens/study_timer/study_timer_screen.dart';

Future<void> open(WidgetTester tester, Size size, double scale) async {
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
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
      home: HomeScreen(
        loadDashboard:
            () async => (
              tasks: <TaskModel>[],
              notes: <NoteModel>[],
              flashcards: <FlashcardModel>[],
            ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('large text fits a compact dashboard and shortcuts still open', (
    tester,
  ) async {
    await open(tester, const Size(320, 640), 1.7);
    expect(tester.takeException(), isNull);

    final shortcut = find.text('Study Timer').hitTestable();
    if (shortcut.evaluate().isEmpty) {
      await tester.scrollUntilVisible(shortcut, 200);
    }
    expect(find.text('Study Timer').hitTestable(), findsOneWidget);
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(find.byType(StudyTimerScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'overview and quick actions keep multiple columns at wide widths',
    (tester) async {
      await open(tester, const Size(960, 1000), 1);
      final tasks = find.text('Tasks').first;
      final timer = find.text('Open study timer');
      expect(
        tester.getTopLeft(tasks).dx,
        lessThan(tester.getTopLeft(timer).dx),
      );
      final note = find.text('New Note');
      final timetable = find.text('Timetable');
      expect(tester.getTopLeft(note).dy, tester.getTopLeft(timetable).dy);
      expect(tester.takeException(), isNull);
    },
  );
}
