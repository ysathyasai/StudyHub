import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/calendar_event_model.dart';
import 'package:studyhub/screens/calendar/calendar_screen.dart';

Future<void> newEvent(
  WidgetTester tester, {
  required DateTime selected,
  required List<CalendarEventModel> saved,
  required VoidCallback onAuth,
}) async {
  tester.view.physicalSize = const Size(680, 880);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
      home: CalendarScreen(
        initialDate: selected,
        eventsStream: Stream.value([]),
        loadUserId: () async {
          onAuth();
          return 'fixture-user';
        },
        saveEvent: (event) async => saved.add(event),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.add));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextField, 'Title'),
    'Fixture event',
  );
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> choose(
  WidgetTester tester,
  String endpoint,
  DateTime date,
  String clock,
) async {
  final tile = find.text(endpoint);
  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
  final dateDialog = find.byType(DatePickerDialog);
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(of: dateDialog, matching: find.byType(TextField)),
    '${date.month}/${date.day}/${date.year}',
  );
  await tester.tap(find.descendant(of: dateDialog, matching: find.text('OK')));
  await tester.pumpAndSettle();

  final picker = find.byType(TimePickerDialog);
  await tester.tap(find.byTooltip('Switch to text input mode'));
  await tester.pumpAndSettle();
  final fields = find.descendant(of: picker, matching: find.byType(TextField));
  final parts = clock.split(':');
  await tester.enterText(fields.at(0), parts[0]);
  await tester.enterText(fields.at(1), parts[1]);
  await tester.tap(find.descendant(of: picker, matching: find.text('OK')));
  await tester.pumpAndSettle();
}

void main() {
  const rangeError = 'End time must be after start time.';
  testWidgets(
    'blocks equal and reversed events but accepts a corrected overnight event',
    (tester) async {
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, now.day, 21, 44, 54, 123);
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final saved = <CalendarEventModel>[];
      var auth = 0;
      await newEvent(tester, selected: day, saved: saved, onAuth: () => auth++);
      for (final clock in ['10:00', '09:59']) {
        await choose(tester, 'End Time', day, clock);
        await tester.tap(find.text('Add'));
        await tester.pumpAndSettle();
        expect(find.text(rangeError), findsOneWidget);
        expect(find.text('Fixture event'), findsOneWidget);
        expect(auth, 0);
        expect(saved, isEmpty);
      }
      await choose(tester, 'End Time', tomorrow, '00:10');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(auth, 1);
      expect(
        saved.single.startTime,
        DateTime(now.year, now.month, now.day, 10),
      );
      expect(
        saved.single.endTime,
        DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 0, 10),
      );
      expect(find.text('New Event'), findsNothing);
    },
  );

  for (final offset in [-400, 400]) {
    testWidgets(
      'opens picker on selected day offset $offset and cancellation preserves it',
      (tester) async {
        final now = DateTime.now();
        final date = DateTime(now.year, now.month, now.day + offset);
        await newEvent(tester, selected: date, saved: [], onAuth: () {});
        final original =
            tester
                    .widget<ListTile>(
                      find.widgetWithText(ListTile, 'Start Time'),
                    )
                    .subtitle
                as Text;
        await tester.tap(find.text('Start Time'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final picker = find.byType(DatePickerDialog);
        expect(picker, findsOneWidget);
        await tester.tap(
          find.descendant(of: picker, matching: find.text('Cancel')),
        );
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ListTile, original.data!), findsOneWidget);
      },
    );
  }
}
