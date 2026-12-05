import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/main.dart' as app;
import 'package:studyhub/screens/code_compiler/code_compiler_screen.dart';

void main() {
  testWidgets('the Firebase template shows setup guidance at startup', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await app.main();
      await tester.pumpAndSettle();
      expect(find.text('StudyHub setup'), findsOneWidget);
      expect(find.textContaining('Firebase is not configured'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('scratchpad edits text locally without a Run control', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CodeCompilerScreen()));
    final editor = find.byType(TextField);
    expect(find.text('Code scratchpad'), findsOneWidget);
    expect(
      find.textContaining('Online compilation is not available'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.play_arrow), findsNothing);
    await tester.enterText(editor, 'print(42)');
    expect(find.text('print(42)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
