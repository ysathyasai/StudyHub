import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyhub/models/certification_model.dart';
import 'package:studyhub/screens/career/certifications_screen.dart';
import 'package:studyhub/services/certification_service.dart';
import 'package:studyhub/services/storage_service.dart';

CertificationModel fixture(String name, String? link) => CertificationModel(
  id: name,
  userId: 'fixture',
  name: name,
  issuer: 'Example issuer',
  issueDate: DateTime(2025),
  createdAt: DateTime(2025),
  category: 'General',
  credentialUrl: link,
);

Future<void> open(
  WidgetTester tester, {
  List<CertificationModel> stored = const [],
  required Future<bool> Function(Uri) launcher,
}) async {
  SharedPreferences.setMockInitialValues({
    'certifications': jsonEncode(stored.map((cert) => cert.toJson()).toList()),
  });
  // Method-channel persistence is replaced by the test runner's in-memory store.
  await tester.runAsync(StorageService.init);
  await tester.pumpWidget(
    MaterialApp(home: CertificationsScreen(openCredentialLink: launcher)),
  );
  await tester.pumpAndSettle();
}

Future<void> input(WidgetTester tester, String label, String value) async {
  final field = find.widgetWithText(TextField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
}

void main() {
  const valid = 'https://credentials.example.test/issued/123';
  const linkField = 'Public HTTPS credential link (optional)';

  testWidgets('validates an optional credential link and persists it locally', (
    tester,
  ) async {
    final attempts = <Uri>[];
    await open(
      tester,
      launcher: (uri) async {
        attempts.add(uri);
        return true;
      },
    );
    await tester.tap(find.text('Add Certification'));
    await tester.pumpAndSettle();
    await input(tester, 'Certification Name', 'Synthetic certificate');
    await input(tester, 'Issuing Organization', 'Example issuer');
    await input(tester, linkField, 'javascript:unsupported');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a public HTTPS link without sign-in details.'),
      findsOneWidget,
    );
    expect(await CertificationService().getCertifications(), isEmpty);

    await input(tester, linkField, '  $valid  ');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(
      (await CertificationService().getCertifications()).single.credentialUrl,
      valid,
    );
    expect(attempts, isEmpty);
    await tester.tap(find.text('View Certificate'));
    await tester.pumpAndSettle();
    expect(attempts, [Uri.parse(valid)]);
  });

  testWidgets(
    'invalid legacy links cannot open; valid launch errors are visible',
    (tester) async {
      final attempts = <Uri>[];
      await open(
        tester,
        stored: [
          fixture(
            'Broken credential',
            'https://user:pass@credentials.example.test/123',
          ),
          fixture('Valid credential', valid),
        ],
        launcher: (uri) async {
          attempts.add(uri);
          return false;
        },
      );
      expect(find.text('Credential link unavailable'), findsOneWidget);
      expect(find.text('View Certificate'), findsOneWidget);
      expect(attempts, isEmpty);
      await tester.tap(find.text('View Certificate'));
      await tester.pumpAndSettle();
      expect(attempts, [Uri.parse(valid)]);
      expect(find.text('Could not open the credential link.'), findsOneWidget);
    },
  );
}
