import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/timetable_model.dart';
import 'package:studyhub/screens/timetable/add_timetable_entry_screen.dart';

void main() {
  const warning = 'End time must be after start time on the same day.';
  late List<TimetableEntry> writes;
  late int authCalls, copyCalls;

  setUp(() {
    writes = [];
    authCalls = 0;
    copyCalls = 0;
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final screen = AddTimetableEntryScreen(
      loadUserId: () async {
        authCalls++;
        return 'test-user';
      },
      pickPdf: () async => File('/synthetic/lecture.pdf'),
      copyAttachment: (_, _, _, _) async {
        copyCalls++;
        return '/synthetic/copied.pdf';
      },
      writeEntry: (entry) async => writes.add(entry),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(alwaysUse24HourFormat: true),
              child: child!,
            ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed:
                    () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute<bool>(builder: (_) => screen)),
                child: const Text('Open timetable'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open timetable'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Systems');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Future<void> setTime(WidgetTester tester, String field, String time) async {
    await tester.tap(find.text(field));
    await tester.pumpAndSettle();
    final dialog = find.byType(TimePickerDialog);
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.byIcon(Icons.keyboard_outlined),
      ),
    );
    await tester.pumpAndSettle();
    final inputs = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );
    expect(inputs, findsNWidgets(2));
    final parts = time.split(':');
    await tester.enterText(inputs.at(0), parts[0]);
    await tester.enterText(inputs.at(1), parts[1]);
    await tester.tap(find.descendant(of: dialog, matching: find.text('OK')));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, field),
        matching: find.text(time),
      ),
      findsOneWidget,
    );
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
  }

  void expectRejected() {
    expect(authCalls, 0);
    expect(copyCalls, 0);
    expect(writes, isEmpty);
    expect(find.text(warning), findsOneWidget);
    expect(find.text('Systems'), findsOneWidget);
  }

  testWidgets('rejects a zero-length class before authentication', (
    tester,
  ) async {
    await open(tester);
    await setTime(tester, 'Start Time', '10:00');
    await save(tester);
    expectRejected();
  });

  testWidgets('rejects reversed times and saves once after a corrected retry', (
    tester,
  ) async {
    await open(tester);
    await setTime(tester, 'Start Time', '10:00');
    await setTime(tester, 'End Time', '09:00');
    final pdf = find.text('Add PDF');
    await tester.ensureVisible(pdf);
    await tester.tap(pdf);
    await tester.pumpAndSettle();
    await save(tester);
    expectRejected();
    expect(find.text('PDF Selected'), findsOneWidget);

    await setTime(tester, 'End Time', '10:01');
    await save(tester);
    expect(authCalls, 1);
    expect(copyCalls, 1);
    expect(writes.single.startTime, '10:00');
    expect(writes.single.endTime, '10:01');
    expect(writes.single.pdfPath, '/synthetic/copied.pdf');
  });

  for (final start in ['09:00', '09:59']) {
    testWidgets('accepts $start to 10:00', (tester) async {
      await open(tester);
      if (start != '09:00') await setTime(tester, 'Start Time', start);
      await save(tester);
      expect(authCalls, 1);
      expect(copyCalls, 0);
      expect(writes.single.startTime, start);
      expect(writes.single.endTime, '10:00');
    });
  }
}
