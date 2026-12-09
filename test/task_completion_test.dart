import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/task_model.dart';
import 'package:studyhub/screens/tasks/tasks_screen.dart';
import 'package:studyhub/services/task_service.dart';

TaskModel task(String name, {bool completed = false}) => TaskModel(
  id: name,
  userId: 'fixture',
  title: name,
  isCompleted: completed,
  dueDate: DateTime(2027, 2, 1),
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Finder checkbox(String title) => find.descendant(
  of: find.widgetWithText(ListTile, title),
  matching: find.byType(Checkbox),
);

Future<void> open(
  WidgetTester tester,
  StreamController<List<TaskModel>> tasks,
  List<TaskModel> snapshot,
  Future<void> Function(String, bool) commit,
  Future<void> Function(TaskModel) save,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: TasksScreen(
        tasksStream: tasks.stream,
        setTaskCompleted: commit,
        saveTask: save,
      ),
    ),
  );
  tasks.add(snapshot);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'completion updates only its flag and timestamp for the given ID',
    () async {
      final updates = <(String, Map<String, dynamic>)>[];
      final service = TaskService(
        updateFields: (id, fields) async {
          updates.add((id, fields));
        },
      );
      await service.setTaskCompleted('existing-task', true);
      await service.setTaskCompleted('existing-task', false);
      expect(updates.map((update) => update.$1), [
        'existing-task',
        'existing-task',
      ]);
      expect(updates.map((update) => update.$2['isCompleted']), [true, false]);
      for (final (_, fields) in updates) {
        expect(fields.keys, unorderedEquals(['isCompleted', 'updatedAt']));
        expect(DateTime.tryParse(fields['updatedAt'] as String), isNotNull);
      }
    },
  );

  testWidgets('locks just the pending task and trusts the next snapshot', (
    tester,
  ) async {
    var subscriptions = 0;
    final tasks = StreamController<List<TaskModel>>(
      onListen: () => subscriptions++,
    );
    addTearDown(() {
      unawaited(tasks.close());
    });
    final a = Completer<void>();
    final b = Completer<void>();
    final calls = <(String, bool)>[];

    await open(
      tester,
      tasks,
      [task('Alpha'), task('Beta', completed: true)],
      (id, completed) {
        calls.add((id, completed));
        return id == 'Alpha' ? a.future : b.future;
      },
      (value) {
        calls.add((value.id, value.isCompleted));
        return a.future;
      },
    );

    await tester.tap(checkbox('Alpha'));
    await tester.tap(checkbox('Alpha'));
    await tester.pump();
    expect(calls, [('Alpha', true)]);
    expect(tester.widget<Checkbox>(checkbox('Alpha')).value, isFalse);
    expect(tester.widget<Checkbox>(checkbox('Alpha')).onChanged, isNull);
    expect(tester.widget<Checkbox>(checkbox('Beta')).onChanged, isNotNull);
    await tester.tap(checkbox('Beta'));
    await tester.pump();
    expect(calls, [('Alpha', true), ('Beta', false)]);

    a.complete();
    tasks.add([task('Alpha', completed: true), task('Beta', completed: true)]);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox('Alpha')).value, isTrue);
    expect(tester.widget<Checkbox>(checkbox('Alpha')).onChanged, isNotNull);
    expect(tester.widget<Checkbox>(checkbox('Beta')).onChanged, isNull);
    b.complete();
    await tester.pumpAndSettle();
    expect(subscriptions, 1);
  });

  testWidgets('failure keeps stream state and lets the user retry', (
    tester,
  ) async {
    final tasks = StreamController<List<TaskModel>>();
    addTearDown(() {
      unawaited(tasks.close());
    });
    final calls = <(String, bool)>[];
    Future<void> commit(String id, bool completed) async {
      calls.add((id, completed));
      if (calls.length == 1) throw StateError('Synthetic failure');
    }

    await open(
      tester,
      tasks,
      [task('Alpha')],
      commit,
      (value) => commit(value.id, value.isCompleted),
    );
    await tester.tap(checkbox('Alpha'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Could not update this task. Try again.'), findsOneWidget);
    expect(tester.widget<Checkbox>(checkbox('Alpha')).value, isFalse);
    await tester.tap(checkbox('Alpha'));
    await tester.pumpAndSettle();
    expect(calls, [('Alpha', true), ('Alpha', true)]);
  });
}
