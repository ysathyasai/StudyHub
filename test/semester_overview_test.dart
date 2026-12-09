import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyhub/models/semester_result_model.dart';
import 'package:studyhub/screens/semester_overview/semester_overview_screen.dart';

SemesterResult report(int semester, double cgpa) {
  return SemesterResult(
    id: 'report-$semester',
    userId: 'fixture-user',
    pin: 'fixture-pin',
    studentName: 'Example Student',
    branch: 'CSE',
    semester: 'Semester $semester',
    collegeCode: 'EX',
    collegeName: 'Example College',
    examMonth: 'April',
    examYear: '2026',
    subjects: [
      SubjectResult(
        subjectCode: 'CS$semester',
        subjectName: 'Example course',
        courseCredits: 3,
        subjectTotal: 80,
        grade: 'A',
        gradePoints: 9,
        creditsEarned: 3,
        totalGradePoints: 27,
      ),
    ],
    sgpa: 9.25,
    cgpa: cgpa,
    totalCredits: 3,
    creditsEarned: 3,
    totalGradePoints: 27,
    result: 'Pass',
    uploadedAt: DateTime(2026, 6, semester),
  );
}

Future<void> openOverview(
  WidgetTester tester,
  List<SemesterResult> reports,
) async {
  await tester.pumpWidget(
    MaterialApp(home: SemesterOverviewScreen(loadReports: () async => reports)),
  );
  await tester.pumpAndSettle();
}

Future<void> openAnalytics(WidgetTester tester) async {
  await tester.tap(find.text('Analytics'));
  await tester.pumpAndSettle();
}

Finder statValue(String label, String value) {
  final stat =
      find.ancestor(of: find.text(label), matching: find.byType(Column)).first;
  return find.descendant(of: stat, matching: find.text(value));
}

void main() {
  testWidgets('keeps reported CGPAs separate and counts saved reports', (
    tester,
  ) async {
    // An older semester can be uploaded after a newer one.
    await openOverview(tester, [report(2, 9), report(1, 8)]);

    expect(find.text('CGPA'), findsNWidgets(2));
    expect(find.text('8.00'), findsOneWidget);
    expect(find.text('9.00'), findsOneWidget);

    await openAnalytics(tester);

    expect(find.text('8.50'), findsNothing);
    expect(find.text('Overall CGPA'), findsNothing);
    expect(statValue('Saved Reports', '2'), findsOneWidget);
    expect(statValue('Total Credits', '6'), findsOneWidget);
    expect(statValue('Avg %', '80.0%'), findsOneWidget);
    expect(statValue('Subjects', '2'), findsOneWidget);
  });

  testWidgets('counts a single report without calling its CGPA overall', (
    tester,
  ) async {
    await openOverview(tester, [report(1, 8)]);
    await openAnalytics(tester);

    expect(find.text('Overall CGPA'), findsNothing);
    expect(statValue('Saved Reports', '1'), findsOneWidget);
  });

  testWidgets('keeps the empty analytics state before any report is saved', (
    tester,
  ) async {
    await openOverview(tester, []);
    await openAnalytics(tester);

    expect(find.text('No Analytics Available'), findsOneWidget);
    expect(find.text('Saved Reports'), findsNothing);
  });
}
