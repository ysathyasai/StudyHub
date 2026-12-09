import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/task_model.dart';
import 'package:studyhub/screens/tasks/tasks_screen.dart';

Future<void> openAdd(WidgetTester tester, List<TaskModel> writes) async {
  await tester.pumpWidget(
    MaterialApp(
      home: TasksScreen(
        tasksStream: Stream.value([]),
        loadUserId: () async => 'test-user',
        saveTask: (task) async => writes.add(task),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.add));
  await tester.pumpAndSettle();
  await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Study task');
}

Future<void> pickDate(WidgetTester tester, DateTime date) async {
  final due = find.byTooltip('Choose due date');
  await tester.ensureVisible(due);
  await tester.tap(due);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  final dialog = find.byType(DatePickerDialog);
  final input = find.descendant(of: dialog, matching: find.byType(TextField));
  await tester.enterText(input, '${date.month}/${date.day}/${date.year}');
  await tester.tap(find.descendant(of: dialog, matching: find.text('OK')));
  await tester.pumpAndSettle();
  expect(dialog, findsNothing);
}

Future<void> submit(WidgetTester tester) async {
  await tester.tap(find.text('Add'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('writes the chosen date as a local calendar day', (tester) async {
    final saved = <TaskModel>[];
    final today = DateTime.now();
    final date = DateTime(today.year, today.month + 1, 7);
    await openAdd(tester, saved);
    await pickDate(tester, date);
    await submit(tester);
    expect(saved.single.userId, 'test-user');
    expect(saved.single.title, 'Study task');
    expect(saved.single.dueDate, date);
    expect(saved.single.dueDate!.isUtc, isFalse);
    expect(saved.single.toJson()['dueDate'], date.toIso8601String());
  });

  testWidgets('cancelling the picker retains the date but clear removes it', (
    tester,
  ) async {
    final saved = <TaskModel>[];
    final today = DateTime.now();
    final date = DateTime(today.year, today.month + 1, 7);
    await openAdd(tester, saved);
    await pickDate(tester, date);
    final due = find.byTooltip('Choose due date');
    await tester.tap(due);
    await tester.pumpAndSettle();
    final dialog = find.byType(DatePickerDialog);
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Cancel')),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear due date'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear due date'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear due date'), findsNothing);
    await submit(tester);
    expect(saved.single.dueDate, isNull);
  });

  testWidgets('still saves a task when no date is selected', (tester) async {
    final saved = <TaskModel>[];
    await openAdd(tester, saved);
    await submit(tester);
    expect(saved.single.dueDate, isNull);
  });
}
