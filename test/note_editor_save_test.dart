import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/note_model.dart';
import 'package:studyhub/screens/notes/note_editor_screen.dart';

Future<void> openEditor(
  WidgetTester tester, {
  required Future<void> Function(NoteModel) save,
  Future<String?> Function()? user,
  NoteModel? note,
}) async {
  final editor = NoteEditorScreen(
    note: note,
    loadUserId: user ?? () async => 'fixture-user',
    saveNote: save,
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed:
                  () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute<void>(builder: (_) => editor)),
              child: const Text('Open editor'),
            );
          },
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open editor'));
  await tester.pumpAndSettle();
}

Future<void> typeDraft(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'Systems notes');
  await tester.enterText(find.byType(TextField).last, 'A synthetic draft.');
}

void main() {
  testWidgets('rapid taps start only one auth lookup and one note write', (
    tester,
  ) async {
    final auth = Completer<String?>();
    final ack = Completer<void>();
    var authCalls = 0;
    final writes = <NoteModel>[];
    await openEditor(
      tester,
      user: () {
        authCalls++;
        return auth.future;
      },
      save: (note) {
        writes.add(note);
        return ack.future;
      },
    );
    await typeDraft(tester);
    await tester.tap(find.byIcon(Icons.check));
    await tester.tap(find.byIcon(Icons.check));
    expect(authCalls, 1);
    auth.complete('fixture-user');
    await tester.pump();
    expect(writes, hasLength(1));
    expect(find.text('Systems notes'), findsOneWidget);
    ack.complete();
    await tester.pumpAndSettle();
    expect(find.text('Open editor'), findsOneWidget);
  });

  testWidgets(
    'failed save keeps the draft and retries the same note identity',
    (tester) async {
      final writes = <NoteModel>[];
      await openEditor(
        tester,
        save: (note) async {
          writes.add(note);
          if (writes.length == 1) throw StateError('Synthetic connection loss');
        },
      );
      await typeDraft(tester);
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Could not save the note. Try again.'), findsOneWidget);
      expect(find.text('Systems notes'), findsOneWidget);
      expect(find.text('A synthetic draft.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(writes, hasLength(2));
      expect(writes.last.id, writes.first.id);
      expect(writes.last.createdAt, writes.first.createdAt);
      expect(writes.last.content, writes.first.content);
      expect(find.text('Open editor'), findsOneWidget);
    },
  );

  testWidgets('editing preserves the existing note identity and metadata', (
    tester,
  ) async {
    final original = NoteModel(
      id: 'existing-note',
      userId: 'fixture-user',
      title: 'Original',
      content: 'Original body',
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
      tags: ['class'],
      folderId: 'folder',
      isFavorite: true,
    );
    final writes = <NoteModel>[];
    await openEditor(
      tester,
      note: original,
      save: (note) async => writes.add(note),
    );
    await typeDraft(tester);
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(writes.single.id, original.id);
    expect(writes.single.createdAt, original.createdAt);
    expect(writes.single.tags, original.tags);
    expect(writes.single.folderId, original.folderId);
    expect(writes.single.isFavorite, isTrue);
    expect(writes.single.title, 'Systems notes');
    expect(find.text('Open editor'), findsOneWidget);
  });
}
