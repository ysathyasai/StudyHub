import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/calendar_event_model.dart';
import 'package:studyhub/screens/calendar/calendar_screen.dart';

Finder daysStrip() => find.byWidgetPredicate(
  (widget) => widget is ListView && widget.scrollDirection == Axis.horizontal,
);

int dayCount(WidgetTester tester) =>
    tester.widget<ListView>(daysStrip()).childrenDelegate.estimatedChildCount!;

Future<void> openCalendar(
  WidgetTester tester,
  DateTime date,
  Stream<List<CalendarEventModel>> events,
) async {
  await tester.pumpWidget(
    MaterialApp(home: CalendarScreen(initialDate: date, eventsStream: events)),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final (year, count) in [(2025, 28), (2024, 29)]) {
    testWidgets('February $year contains only its $count days', (tester) async {
      await openCalendar(tester, DateTime(year, 2), Stream.value([]));
      expect(find.text('February $year'), findsOneWidget);
      expect(dayCount(tester), count);
      final strip = find.descendant(
        of: daysStrip(),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('$count').hitTestable(),
        320,
        scrollable: strip,
      );
      await tester.tap(find.text('$count').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('February $year'), findsOneWidget);
    });
  }

  testWidgets(
    'a day 31 event is reachable and switching months resets the strip',
    (tester) async {
      final endOfMonth = DateTime(2025, 1, 31, 10);
      var subscriptions = 0;
      final events = StreamController<List<CalendarEventModel>>(
        onListen: () => subscriptions++,
      );
      addTearDown(() {
        unawaited(events.close());
      });
      events.add([
        CalendarEventModel(
          id: 'fixture',
          userId: 'fixture',
          title: 'Last day event',
          startTime: endOfMonth,
          endTime: endOfMonth.add(const Duration(hours: 1)),
          createdAt: endOfMonth,
          updatedAt: endOfMonth,
        ),
      ]);
      await openCalendar(tester, DateTime(2025, 1), events.stream);
      expect(dayCount(tester), 31);
      expect(find.text('Last day event'), findsNothing);
      final strip = find.descendant(
        of: daysStrip(),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('31').hitTestable(),
        320,
        scrollable: strip,
      );
      await tester.tap(find.text('31').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Last day event'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('February 2025'), findsOneWidget);
      expect(dayCount(tester), 28);
      expect(
        find
            .descendant(of: daysStrip(), matching: find.text('1'))
            .hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Last day event'), findsNothing);
      expect(subscriptions, 1);
    },
  );
}
