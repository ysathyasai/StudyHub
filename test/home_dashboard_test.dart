import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/flashcard_model.dart';
import 'package:studyhub/models/note_model.dart';
import 'package:studyhub/models/task_model.dart';
import 'package:studyhub/screens/home/home_screen.dart';
import 'package:studyhub/screens/study_timer/study_timer_screen.dart';
import 'package:studyhub/widgets/stat_card.dart';

void main() {
  Future<void> openDashboard(
    WidgetTester tester,
    HomeDashboardData data,
  ) async {
    tester.view.physicalSize = const Size(800, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(loadDashboard: () async => data)),
    );
    await tester.pumpAndSettle();
  }

  StatCard card(WidgetTester tester, String title) =>
      tester.widget<StatCard>(find.widgetWithText(StatCard, title));

  testWidgets(
    'shows real overview totals without claiming untracked activity',
    (tester) async {
      final today = DateTime.now();
      final old = today.subtract(const Duration(days: 14));
      await openDashboard(tester, (
        tasks: [
          for (final completed in [false, true])
            TaskModel(
              id: 'task-$completed',
              userId: 'fixture',
              title: 'Task fixture',
              isCompleted: completed,
              dueDate: today,
              createdAt: today,
              updatedAt: today,
            ),
        ],
        notes: [
          for (final updated in [today, old])
            NoteModel(
              id: 'note-$updated',
              userId: 'fixture',
              title: 'Note fixture',
              content: 'Example',
              createdAt: old,
              updatedAt: updated,
            ),
        ],
        flashcards: [
          FlashcardModel(
            id: 'flashcard',
            userId: 'fixture',
            question: 'Question',
            answer: 'Answer',
            createdAt: today,
            updatedAt: today,
          ),
        ],
      ));

      expect(card(tester, 'Tasks').value, '2');
      expect(card(tester, 'Tasks').subtitle, '1 due today');
      expect(card(tester, 'Notes').value, '2');
      expect(card(tester, 'Notes').subtitle, '1 recent');
      expect(card(tester, 'Flashcards').value, '1');
      expect(card(tester, 'Flashcards').subtitle, 'Saved cards');
      expect(find.text('Study Hours'), findsNothing);
      expect(find.text('0.0h'), findsNothing);
      expect(find.textContaining('to review'), findsNothing);
    },
  );

  testWidgets(
    'empty totals are distinguishable from the working timer shortcut',
    (tester) async {
      await openDashboard(tester, (tasks: [], notes: [], flashcards: []));
      expect(card(tester, 'Flashcards').value, '0');
      final openTimer = find.text('Open study timer');
      expect(openTimer.hitTestable(), findsOneWidget);
      await tester.tap(openTimer);
      await tester.pumpAndSettle();
      expect(find.byType(StudyTimerScreen), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(openTimer, findsOneWidget);
    },
  );
}
