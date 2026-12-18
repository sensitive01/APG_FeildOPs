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

    test('includeOptional returns both required and optional unfilled fields', () {
      final questions = [
        _q(
          id: 'q_req',
          sectionId: 'sec-u',
          sectionTitle: 'U: Skill and Training',
          code: 'U-01',
          text: 'Required question',
          required: true,
        ),
        _q(
          id: 'q_opt',
          sectionId: 'sec-u',
          sectionTitle: 'U: Skill and Training',
          code: 'U-02',
          text: 'Optional notes',
          required: false,
        ),
        _q(
          id: 'q_hidden',
          sectionId: 'sec-u',
          sectionTitle: 'U: Skill and Training',
          code: 'U-03',
          text: 'Hidden optional',
          required: false,
        ),
      ];

      final unfilled = SurveyValidationHelper.findMissingFields(
        questions: questions,
        answers: {},
        isQuestionVisible: (q) => q.id != 'q_hidden',
        includeOptional: true,
        orderedSections: [
          {'id': 'sec-u', 'code': 'U', 'title': 'U: Skill and Training'},
        ],
      );

      expect(unfilled.length, 2);
      expect(unfilled.where((m) => m.isRequired).length, 1);
      expect(unfilled.where((m) => !m.isRequired).length, 1);
      expect(unfilled.last.fieldLabel, 'U-02: Optional notes');
    });

    test('includeOptional flags individual unfilled fields in custom sections and respects conditions', () {
      final sections = [
        {'id': 'sec-f', 'code': 'F', 'title': 'F: Climate Change'},
        {'id': 'sec-w', 'code': 'W', 'title': 'W: Household priority needs'},
        {'id': 'sec-x', 'code': 'X', 'title': 'X: Enumerator observation and closure'},
      ];

      final unfilled = SurveyValidationHelper.findMissingFields(
        questions: const [],
        answers: {
          'F-CLIMATE-CHANGE': {
            'F1_observed_change': 'No',
            // F4_changes_observed should NOT be flagged because F1 is No
            // F2_crop_loss, F5_impacts_experienced, F7_adopted_practices are missing
          },
          'Y-HOUSEHOLD-PRIORITY-NEEDS': {
            'rank1': 'Irrigation / water facilities',
            // rank2 and rank3 are missing
          },
          'Z-ENUMERATOR-OBSERVATION': {
            'rank1': 'Irrigation / water facilities',
            'rank2': 'Market access',
            'rank3': 'Roads',
            'gps_latitude': '27.5',
            'remarks': 'Verified',
            'respondent_declaration': true,
            // enumerator_declaration is false/missing
          },
        },
        isQuestionVisible: (_) => true,
        skippedSectionIds: {'sec-f', 'sec-w', 'sec-x'},
        orderedSections: sections,
        includeOptional: true,
      );

      final labels = unfilled.map((m) => m.fieldLabel).toList();
      expect(labels, containsAll([
        'F2: Experienced Crop Loss',
        'F5: Climatic Impacts Experienced',
        'F7: Adopted Coping Practices',
        'W2: Rank 2 Priority Need',
        'W3: Rank 3 Priority Need',
        'X7: Enumerator Declaration',
      ]));
      expect(labels, isNot(contains('F4: Specific Climate Changes Observed')));
      expect(labels, isNot(contains('W1: Rank 1 Priority Need')));
      expect(unfilled.every((m) => !m.isRequired), isTrue);
    });

    test('findMissingFields returns items in strict canonical A -> X order', () {
      final sections = [
        {'id': 'sec-x', 'code': 'X', 'title': 'X: Enumerator observation'},
        {'id': 'sec-s', 'code': 'S', 'title': 'S: Operational Gap'},
        {'id': 'sec-k', 'code': 'K', 'title': 'K: Seasonality'},
        {'id': 'sec-a', 'code': 'A', 'title': 'A: Respondent Details'},
      ];
      final questions = [
        _q(
          id: 'u1',
          sectionId: 'sec-s',
          sectionTitle: 'S: Operational Gap',
          code: 'U-01',
          text: 'Inputs on time?',
          required: false,
        ),
      ];

      final unfilled = SurveyValidationHelper.findMissingFields(
        questions: questions,
        answers: {'A3_respondent_name': 'Test'},
        isQuestionVisible: (_) => true,
        skippedSectionIds: {'sec-k', 'sec-x'},
        hasASection: true,
        aSectionId: 'sec-a',
        orderedSections: sections,
        includeOptional: true,
      );

      final codes = unfilled.map((m) => m.sectionCode).toList();
      final firstA = codes.indexOf('A');
      final firstK = codes.indexOf('K');
      final firstS = codes.indexOf('S');
      final firstX = codes.indexOf('X');

      expect(firstA, greaterThanOrEqualTo(0));
      expect(firstA, lessThan(firstK));
      expect(firstK, lessThan(firstS));
      expect(firstS, lessThan(firstX));
    });
  });
}
