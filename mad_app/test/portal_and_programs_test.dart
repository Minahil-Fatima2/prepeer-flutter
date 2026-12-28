import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/utils/university_programs.dart';
import 'package:mad_app/widgets/program_picker_field.dart';

void main() {
  testWidgets('ProgramPickerField lists all 17 university programs and supports custom text input', (tester) async {
    expect(UniversityPrograms.all.length, 17);
    final ctrl = TextEditingController(text: UniversityPrograms.defaultProgram);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ProgramPickerField(controller: ctrl),
          ),
        ),
      ),
    );

    // Open dropdown sheet
    await tester.tap(find.byIcon(Icons.arrow_drop_down_circle_outlined));
    await tester.pumpAndSettle();

    expect(find.text('BS Software Engineering'), findsOneWidget);
    expect(find.text('BS Mathematics with Data Science'), findsOneWidget);

    await tester.tap(find.text('BS Software Engineering'));
    await tester.pumpAndSettle();
    expect(ctrl.text, 'BS Software Engineering');

    // Custom text input
    await tester.enterText(find.byType(TextField), 'BS Artificial Intelligence');
    expect(ctrl.text, 'BS Artificial Intelligence');
  });
}
