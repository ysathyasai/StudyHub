import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/timetable_model.dart';
import 'package:studyhub/screens/timetable/add_timetable_entry_screen.dart';

void main() {
  late Directory directory;
  late File originalPdf, originalImage, selectedPdf, selectedImage;
  late List<TimetableEntry> writes;
  late TimetableEntry oldEntry;
  late Set<String> nullCopies, failedCopies;
  late List<String> copies;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('timetable-test-');
    File fixture(String name, String contents) =>
        File('${directory.path}/$name')..writeAsStringSync(contents);
    originalPdf = fixture('original.pdf', 'old PDF');
    originalImage = fixture('original.png', 'old image');
    selectedPdf = fixture('selected.pdf', 'replacement PDF');
    selectedImage = fixture('selected.png', 'replacement image');
    oldEntry = TimetableEntry(
      id: 'entry',
      userId: 'test-user',
      courseName: 'Systems',
      dayOfWeek: 1,
      startTime: '09:00',
      endTime: '10:00',
      pdfPath: originalPdf.path,
      imagePath: originalImage.path,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    nullCopies = {};
    failedCopies = {};
    writes = [];
    copies = [];
  });

  tearDown(() => directory.deleteSync(recursive: true));

  Future<void> open(WidgetTester tester, {bool editing = true}) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final form = AddTimetableEntryScreen(
      entry: editing ? oldEntry : null,
      loadUserId: () async => 'test-user',
      pickPdf: () async => selectedPdf,
      pickImage: () async => selectedImage,
      copyAttachment: (user, entry, source, type) async {
        expect(user, 'test-user');
        if (editing) expect(entry, 'entry');
        copies.add(type);
        if (failedCopies.contains(type)) {
          throw const FileSystemException();
        }
        if (nullCopies.contains(type)) return null;
        return source.copySync('${directory.path}/copy-$type').path;
      },
      writeEntry: (entry) async => writes.add(entry),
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
                    ).push(MaterialPageRoute<bool>(builder: (_) => form)),
                child: const Text('Open form'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    if (!editing) {
      await tester.enterText(find.byType(TextFormField).first, 'Systems');
    }
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) =>
      tap(tester, find.byIcon(Icons.check));
  void expectOriginalsIntact() {
    expect(originalPdf.readAsStringSync(), 'old PDF');
    expect(originalImage.readAsStringSync(), 'old image');
  }

  testWidgets('new class stays open when selected PDF cannot be copied', (
    tester,
  ) async {
    await open(tester, editing: false);
    nullCopies.add('pdf');
    await tap(tester, find.text('Add PDF'));
    await save(tester);
    expect(writes, isEmpty);
    expect(find.text('Add Class'), findsOneWidget);
    expect(find.text('Systems'), findsOneWidget);
    expect(
      find.text('Could not copy the PDF. Choose it again and retry.'),
      findsOneWidget,
    );
  });

  testWidgets('failed replacement keeps class open and succeeds on retry', (
    tester,
  ) async {
    await open(tester);
    nullCopies.add('pdf');
    await tap(tester, find.text('Change PDF'));
    await save(tester);
    expect(writes, isEmpty);
    expect(find.text('Edit Class'), findsOneWidget);
    expectOriginalsIntact();
    nullCopies.clear();
    await save(tester);
    expect(writes.single.imagePath, originalImage.path);
    expect(File(writes.single.pdfPath!).readAsStringSync(), 'replacement PDF');
    expect(find.text('Edit Class'), findsNothing);
    expectOriginalsIntact();
  });

  testWidgets('second copy failing does not commit the first replacement', (
    tester,
  ) async {
    await open(tester);
    nullCopies.add('image');
    await tap(tester, find.text('Change PDF'));
    await tap(tester, find.text('Change Image'));
    await save(tester);
    expect(copies, ['pdf', 'image']);
    expect(writes, isEmpty);
    expect(
      find.text('Could not copy the image. Choose it again and retry.'),
      findsOneWidget,
    );
    expectOriginalsIntact();
  });

  testWidgets('copy exception shows actionable error without saving', (
    tester,
  ) async {
    await open(tester);
    failedCopies.add('image');
    await tap(tester, find.text('Change Image'));
    await save(tester);
    expect(writes, isEmpty);
    expect(
      find.text('Could not copy the image. Choose it again and retry.'),
      findsOneWidget,
    );
    expectOriginalsIntact();
  });

  testWidgets('explicit removal clears just that link without a copy', (
    tester,
  ) async {
    await open(tester);
    await tap(
      tester,
      find.descendant(
        of: find.widgetWithText(ListTile, 'Existing PDF'),
        matching: find.byIcon(Icons.close),
      ),
    );
    await save(tester);
    expect(copies, isEmpty);
    expect(writes.single.pdfPath, isNull);
    expect(writes.single.imagePath, originalImage.path);
    expectOriginalsIntact();
  });
}
