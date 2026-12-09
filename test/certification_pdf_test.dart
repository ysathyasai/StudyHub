import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_filex/open_filex.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyhub/models/certification_model.dart';
import 'package:studyhub/screens/career/certifications_screen.dart';
import 'package:studyhub/services/storage_service.dart';

Future<void> loadAttachment(
  WidgetTester tester,
  File file,
  Future<OpenResult> Function(String) open,
) async {
  final date = DateTime(2025);
  final cert = CertificationModel(
    id: 'certificate',
    userId: 'fixture',
    name: 'Synthetic certificate',
    issuer: 'Fixture',
    issueDate: date,
    createdAt: date,
    category: 'General',
    filePath: file.path,
  );
  SharedPreferences.setMockInitialValues({
    'certifications': jsonEncode([cert.toJson()]),
  });
  await tester.runAsync(StorageService.init);
  await tester.pumpWidget(
    MaterialApp(home: CertificationsScreen(openCertificatePdf: open)),
  );
  await tester.pumpAndSettle();
}

Future<void> tapFile(WidgetTester tester, bool Function() outcome) async {
  await tester.runAsync(() => tester.tap(find.textContaining('View File:')));
  for (var attempt = 0; attempt < 30; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 12)),
    );
    await tester.pump();
    if (outcome()) break;
  }
  await tester.pumpAndSettle();
}

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('studyhub-synthetic-');
  });
  tearDown(() {
    dir.deleteSync(recursive: true);
  });

  testWidgets('only an explicit tap sends a local PDF to the viewer', (
    tester,
  ) async {
    final pdf = File('${dir.path}/certificate.PDF')
      ..writeAsStringSync('%PDF-1.4\n');
    final calls = <String>[];
    await loadAttachment(tester, pdf, (path) async {
      calls.add(path);
      return OpenResult();
    });
    expect(calls, isEmpty);
    await tapFile(tester, () => calls.isNotEmpty);
    expect(calls, [pdf.path]);
  });

  for (final (name, contents, message) in <(String, String?, String)>[
    ('missing.pdf', null, 'This PDF is no longer available. Attach it again.'),
    ('script.txt', '%PDF-1.4\n', 'Only PDF attachments can be opened here.'),
    ('invalid.pdf', 'Not a PDF', 'This attachment is not a PDF.'),
  ]) {
    testWidgets('$name shows an error and does not open', (tester) async {
      final file = File('${dir.path}/$name');
      if (contents != null) file.writeAsStringSync(contents);
      var calls = 0;
      await loadAttachment(tester, file, (_) async {
        calls++;
        return OpenResult();
      });
      final hint = find.text(message);
      await tapFile(tester, () => hint.evaluate().isNotEmpty);
      expect(hint, findsOneWidget);
      expect(calls, 0);
    });
  }

  testWidgets('reports when no viewer can handle a PDF', (tester) async {
    final pdf = File('${dir.path}/certificate.pdf')
      ..writeAsStringSync('%PDF-1.4\n');
    await loadAttachment(
      tester,
      pdf,
      (_) async => OpenResult(type: ResultType.noAppToOpen),
    );
    final hint = find.text('No PDF viewer is available on this device.');
    await tapFile(tester, () => hint.evaluate().isNotEmpty);
    expect(hint, findsOneWidget);
  });
}
