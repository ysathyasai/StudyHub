import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/screens/code_compiler/code_compiler_screen.dart';

void main() {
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
