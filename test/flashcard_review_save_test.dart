import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/flashcard_model.dart';
import 'package:studyhub/screens/flashcards/flashcard_study_screen.dart';

FlashcardModel card(String id, {int reviews = 0}) => FlashcardModel(
  id: id,
  userId: 'fixture',
  question: 'Question $id',
  answer: 'Answer $id',
  reviewCount: reviews,
  createdAt: DateTime(2024),
  updatedAt: DateTime(2024),
);

Future<void> openPractice(
  WidgetTester tester,
  List<FlashcardModel> cards,
  Future<void> Function(FlashcardModel) save,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: FlashcardStudyScreen(flashcards: cards, saveReview: save),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('waits for a save before advancing and locks practice controls', (
    tester,
  ) async {
    final pending = Completer<void>();
    final writes = <FlashcardModel>[];
    await openPractice(tester, [card('A'), card('B')], (value) {
      writes.add(value);
      return pending.future;
    });

    await tap(tester, find.text('Question A'));
    await tap(tester, find.text('Got it'));
    expect(find.text('Answer A'), findsOneWidget);
    expect(find.text('Question B'), findsNothing);
    expect(writes.single.id, 'A');
    expect(writes.single.reviewCount, 1);

    final saveButton = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Saving…'),
        matching: find.byWidgetPredicate((w) => w is ElevatedButton),
      ),
    );
    expect(saveButton.onPressed, isNull);
    for (final icon in [Icons.shuffle, Icons.arrow_back, Icons.arrow_forward]) {
      final control = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(icon),
          matching: find.byWidgetPredicate((w) => w is IconButton),
        ),
      );
      expect(control.onPressed, isNull);
    }
    await tap(tester, find.text('Answer A'));
    expect(find.text('Answer A'), findsOneWidget);
    expect(writes, hasLength(1));

    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Question B'), findsOneWidget);
  });

  testWidgets('a failed save keeps the revealed answer and permits retry', (
    tester,
  ) async {
    var attempts = 0;
    await openPractice(tester, [card('A'), card('B')], (_) async {
      attempts++;
      if (attempts == 1) throw StateError('Offline fixture');
    });
    await tap(tester, find.text('Question A'));
    await tap(tester, find.text('Got it'));
    expect(find.text('Answer A'), findsOneWidget);
    expect(find.text('Could not save this review. Try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tap(tester, find.text('Got it'));
    expect(find.text('Question B'), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets(
    'successful repeated reviews increment from the latest saved count',
    (tester) async {
      final cards = List<FlashcardModel>.unmodifiable([card('A', reviews: 3)]);
      final writes = <FlashcardModel>[];
      await openPractice(tester, cards, (value) async => writes.add(value));
      for (var n = 0; n < 2; n++) {
        await tap(tester, find.text('Question A'));
        await tap(tester, find.text('Got it'));
      }
      expect(writes.map((value) => value.reviewCount), [4, 5]);
      expect(writes.every((value) => value.lastReviewed != null), isTrue);
      expect(cards.single.reviewCount, 3);
    },
  );

  testWidgets('shuffles the session without mutating the supplied cards', (
    tester,
  ) async {
    final cards = List<FlashcardModel>.unmodifiable([card('A'), card('B')]);
    await openPractice(tester, cards, (_) async {});
    await tap(tester, find.byIcon(Icons.shuffle));
    expect(find.text('1 / 2'), findsOneWidget);
    expect(cards.map((value) => value.id), ['A', 'B']);
    expect(tester.takeException(), isNull);
  });
}
