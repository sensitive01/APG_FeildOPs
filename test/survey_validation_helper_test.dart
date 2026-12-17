import 'package:flutter_test/flutter_test.dart';
import 'package:fieldops/presentation/survey_screen/survey_screen.dart';
import 'package:fieldops/presentation/survey_screen/utils/survey_validation_helper.dart';

SurveyQuestion _q({
  required String id,
  required String sectionId,
  required String sectionTitle,
  String? code,
  String text = 'Sample question',
  bool required = true,
}) {
  return SurveyQuestion(
    id: id,
    sectionId: sectionId,
    sectionTitle: sectionTitle,
    questionCode: code,
    questionText: text,
    type: QuestionType.text,
    isRequired: required,
  );
}

void main() {
  group('SurveyValidationHelper', () {
    test('flags missing core Section A fields when hasASection is true', () {
      final missing = SurveyValidationHelper.findMissingFields(
        questions: const [],
        answers: {'A3_respondent_name': 'Man Sangey'},
        isQuestionVisible: (_) => true,
        hasASection: true,
        aSectionId: 'sec-a',
      );

      expect(missing.length, 3);
      expect(missing.every((m) => m.groupId == 'A-C'), isTrue);
      expect(missing.every((m) => m.sectionCode == 'A'), isTrue);
      expect(
        missing.map((m) => m.fieldLabel),
        containsAll(['A5: Village Name', 'A5: Block / Subdivision', 'A5: District']),
      );
    });

    test('ignores hidden conditional questions and optional questions', () {
      final questions = [
        _q(
          id: 'q1',
          sectionId: 'sec-u',
          sectionTitle: 'U: Skill and Training',
          code: 'U-01',
          text: 'Need training?',
          required: true,
        ),
        _q(
          id: 'q2',
          sectionId: 'sec-u',
          sectionTitle: 'U: Skill and Training',
          code: 'U-02',
          text: 'Optional notes',
          required: false,
        ),
      ];

      final missing = SurveyValidationHelper.findMissingFields(
        questions: questions,
        answers: {},
        isQuestionVisible: (q) => q.id != 'q1', // q1 is hidden conditionally
      );

      expect(missing, isEmpty);
    });

    test('flags multipleChoice with Other selected when specifyText is blank', () {
      final questions = [
        _q(
          id: 'q_mc',
          sectionId: 'sec-q',
          sectionTitle: 'Q: Gender',
          code: 'Q-01',
          text: 'Decision maker',
          required: true,
        ),
      ];

      final missing = SurveyValidationHelper.findMissingFields(
        questions: questions,
        answers: {
          'q_mc': {
            'selections': ['Other (specify)'],
            'specifyText': '   ',
          },
        },
        isQuestionVisible: (_) => true,
        orderedSections: [
          {'id': 'sec-q', 'code': 'Q', 'title': 'Q: Gender'},
        ],
      );

      expect(missing.length, 1);
      expect(missing.first.groupId, 'Q');
      expect(missing.first.questionIndex, 0);
    });
  });
}
