import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fieldops/presentation/survey_screen/survey_screen.dart';
import 'package:fieldops/presentation/survey_screen/widgets/question_card_widget.dart';

void main() {
  group('Admin-added dynamic survey questions', () {
    test('SurveyQuestion.fromDbRow parses A1.1 and Q1 correctly', () {
      final a11Row = {
        'id': 'q-a11-uuid',
        'section_id': 'sec-a-uuid',
        'question_code': 'A1.1',
        'question_text': 'Alternate Contact Name',
        'question_type': 'text',
        'required': true,
        'display_order': 99,
        'help_text': 'Enter alternate contact',
        'survey_sections': {'section_title': 'A: Respondent Details'},
        'survey_question_options': <dynamic>[],
      };

      final qA11 = SurveyQuestion.fromDbRow(a11Row);
      expect(qA11.id, 'q-a11-uuid');
      expect(qA11.sectionId, 'sec-a-uuid');
      expect(qA11.questionCode, 'A1.1');
      expect(qA11.questionText, 'Alternate Contact Name');
      expect(qA11.type, QuestionType.text);
      expect(qA11.isRequired, true);

      final zQ1Row = {
        'id': 'q-z1-uuid',
        'section_id': 'sec-z-uuid',
        'question_code': 'Q1',
        'question_text': 'How are uh?',
        'question_type': 'text',
        'required': true,
        'display_order': 1,
        'survey_sections': {'section_title': 'Enumerator Observation'},
        'survey_question_options': <dynamic>[],
      };

      final qZ1 = SurveyQuestion.fromDbRow(zQ1Row);
      expect(qZ1.questionCode, 'Q1');
      expect(qZ1.questionText, 'How are uh?');
      expect(qZ1.isRequired, true);
    });

    testWidgets('QuestionCardWidget renders admin-added A1.1 text question', (
      tester,
    ) async {
      dynamic capturedAnswer;
      final qA11 = SurveyQuestion(
        id: 'q-a11-uuid',
        sectionId: 'sec-a-uuid',
        sectionTitle: 'A: Respondent Details',
        questionText: 'Alternate Contact Name',
        questionCode: 'A1.1',
        type: QuestionType.text,
        isRequired: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: QuestionCardWidget(
                question: qA11,
                answer: null,
                onAnswer: (val) => capturedAnswer = val,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Alternate Contact Name'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'John Doe');
      await tester.pump();
      expect(capturedAnswer, 'John Doe');
    });
  });
}
