import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/calendar_event_model.dart';
import 'package:studyhub/screens/calendar/calendar_screen.dart';

CalendarEventModel event(
  String title,
  DateTime start,
  DateTime end, {
  bool allDay = false,
}) => CalendarEventModel(
  id: title,
  userId: 'fixture',
  title: title,
  startTime: start,
  endTime: end,
  isAllDay: allDay,
  createdAt: start,
  updatedAt: start,
);

Future<void> open(
  WidgetTester tester,
  DateTime date,
  List<CalendarEventModel> events,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: CalendarScreen(
        initialDate: date,
        eventsStream: Stream.value(events),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> day(WidgetTester tester, int day) async {
  final strip = find.byWidgetPredicate(
    (w) => w is ListView && w.scrollDirection == Axis.horizontal,
  );
  await tester.tap(find.descendant(of: strip, matching: find.text('$day')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('overnight event appears on both days with date labels', (
    tester,
  ) async {
    final start = DateTime(2025, 1, 1, 23, 30);
    final end = DateTime(2025, 1, 2, 0, 30);
    await open(tester, DateTime(2025, 1, 1), [
      event('Overnight', start.toUtc(), end.toUtc()),
    ]);
    expect(find.text('Overnight'), findsOneWidget);

    await day(tester, 2);
    expect(find.text('Overnight'), findsOneWidget);
    expect(find.text('Jan 1, 23:30 - Jan 2, 00:30'), findsOneWidget);
    await day(tester, 3);
    expect(find.text('Overnight'), findsNothing);
  });

  testWidgets('midnight end is exclusive while normal events still appear', (
    tester,
  ) async {
    await open(tester, DateTime(2025, 1, 1), [
      event('Ends at midnight', DateTime(2025, 1, 1, 18), DateTime(2025, 1, 2)),
      event(
        'Starts at midnight',
        DateTime(2025, 1, 2),
        DateTime(2025, 1, 2, 1),
      ),
      event(
        'During the day',
        DateTime(2025, 1, 2, 10),
        DateTime(2025, 1, 2, 11),
      ),
    ]);
    expect(find.text('Ends at midnight'), findsOneWidget);
    expect(find.text('Starts at midnight'), findsNothing);
    await day(tester, 2);
    expect(find.text('Ends at midnight'), findsNothing);
    expect(find.text('Starts at midnight'), findsOneWidget);
    expect(find.text('During the day'), findsOneWidget);
    expect(find.text('10:00 - 11:00'), findsOneWidget);
  });

  testWidgets(
    'legacy invalid and all-day records keep their original start day',
    (tester) async {
      await open(tester, DateTime(2025, 1, 1), [
        event(
          'Invalid legacy',
          DateTime(2025, 1, 1, 20),
          DateTime(2025, 1, 1, 19),
        ),
        event(
          'All-day legacy',
          DateTime(2025, 1, 1),
          DateTime(2025, 1, 3),
          allDay: true,
        ),
      ]);
      expect(find.text('Invalid legacy'), findsOneWidget);
      expect(find.text('All-day legacy'), findsOneWidget);
      await day(tester, 2);
      expect(find.text('Invalid legacy'), findsNothing);
      expect(find.text('All-day legacy'), findsNothing);
    },
  );
}
