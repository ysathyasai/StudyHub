import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/note_model.dart';
import 'package:studyhub/screens/notes/notes_screen.dart';

NoteModel fixture(
  String title, {
  String content = '',
  List<String> tags = const [],
}) {
  return NoteModel(
    id: title,
    userId: 'fixture',
    title: title,
    content: content,
    tags: tags,
    createdAt: DateTime(2025),
    updatedAt: DateTime(2025),
  );
}

void main() {
  late StreamController<List<NoteModel>> controller;
  late int listens;

  setUp(() {
    listens = 0;
    controller = StreamController<List<NoteModel>>(onListen: () => listens++);
  });

  tearDown(() {
    unawaited(controller.close());
  });

  Future<void> open(WidgetTester tester, List<NoteModel> notes) async {
    await tester.pumpWidget(
      MaterialApp(home: NotesScreen(notesStream: controller.stream)),
    );
    controller.add(notes);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
  }

  testWidgets('matches title, content and tag locally on one subscription', (
    tester,
  ) async {
    await open(tester, [
      fixture('Algorithms'),
      fixture('Networking', content: 'Ingress and egress'),
      fixture('Lecture', tags: ['Storage']),
    ]);
    await search(tester, '  aLG  ');
    expect(find.text('Algorithms'), findsOneWidget);
    expect(find.text('Networking'), findsNothing);
    await search(tester, 'eGrEss');
    expect(find.text('Networking'), findsOneWidget);
    expect(find.text('Algorithms'), findsNothing);
    await search(tester, 'STORAGE');
    expect(find.text('Lecture'), findsOneWidget);
    expect(find.text('Networking'), findsNothing);
    await search(tester, 'unknown');
    expect(find.text('No matching notes'), findsOneWidget);
    expect(find.text('No notes yet'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Algorithms'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Algorithms')).dy,
      lessThan(tester.getTopLeft(find.text('Networking')).dy),
    );
    expect(listens, 1);
  });

  testWidgets(
    'filters live updates, keeps the result linked, and closes search',
    (tester) async {
      await open(tester, []);
      expect(find.text('No notes yet'), findsOneWidget);
      await search(tester, 'CACHE');
      expect(find.text('No notes yet'), findsOneWidget);
      controller.add([fixture('Other')]);
      await tester.pumpAndSettle();
      expect(find.text('No matching notes'), findsOneWidget);
      controller.add([
        fixture('Other'),
        fixture('Cache notes', content: 'A result'),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Cache notes'), findsOneWidget);
      expect(find.text('Other'), findsNothing);

      await tester.tap(find.text('Cache notes'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Note'), findsOneWidget);
      expect(find.text('A result'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Other'), findsNothing);
      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Other'), findsOneWidget);
      expect(listens, 1);
    },
  );
}
