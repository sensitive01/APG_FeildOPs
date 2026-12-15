import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fieldops/core/constants/survey_canonical_sections.dart';
import 'package:fieldops/presentation/survey_screen/widgets/survey_nav_bar_widget.dart';
import 'package:fieldops/presentation/survey_screen/widgets/survey_progress_header_widget.dart';

void main() {
  group('Survey page numbering & canonical section order', () {
    test('SurveySectionHelper resolves all 24 canonical sections A..X', () {
      expect(SurveySectionHelper.totalCanonicalSections, 24);
      expect(SurveySectionHelper.resolveSectionOrder('A: Respondent Details'), 1);
      expect(SurveySectionHelper.resolveSectionOrder('B1: Household Profile & Members'), 2);
      expect(SurveySectionHelper.resolveSectionOrder('C: Household Assets'), 3);
      expect(SurveySectionHelper.resolveSectionOrder('D: Agricultural Information'), 4);
      expect(SurveySectionHelper.resolveSectionOrder('E: Livestock Inventory'), 5);
      expect(SurveySectionHelper.resolveSectionOrder('F: Climate Change'), 6);
      expect(SurveySectionHelper.resolveSectionOrder('N: Access to Government Schemes & Services'), 14);
      expect(SurveySectionHelper.resolveSectionOrder('O: Access to Extension Services'), 15);
      expect(SurveySectionHelper.resolveSectionOrder('P: Financial Inclusion / Access'), 16);
      expect(SurveySectionHelper.resolveSectionOrder('Q: Gender, Women & Youth Participation'), 17);
      expect(SurveySectionHelper.resolveSectionOrder('U: Skill-Based Need Assessment & Training'), 21);
      expect(SurveySectionHelper.resolveSectionOrder('V: Border-Specific Constraints'), 22);
      expect(SurveySectionHelper.resolveSectionOrder('W: Household Priority Needs'), 23);
      expect(SurveySectionHelper.resolveSectionOrder('X: Enumerator Observation & Survey Closure'), 24);
    });

    testWidgets('SurveyProgressHeaderWidget displays clean clamped page numbers', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SurveyProgressHeaderWidget(
              currentSection: 3,
              totalSections: 24,
              sectionTitle: 'C: Land Details (C1 – C10)',
              answeredCount: 2,
              totalQuestions: 32,
              progressPercent: 3 / 32,
              currentQuestionIndex: 2,
              totalInSection: 0,
            ),
          ),
        ),
      );

      expect(find.text('Section 3 of 24'), findsOneWidget);
      expect(find.text('Page 3 of 32'), findsOneWidget);
      expect(find.text('9% complete • 2 answered'), findsOneWidget);
      expect(find.text('30 remaining'), findsOneWidget);
    });

    testWidgets('SurveyProgressHeaderWidget clamps zero or out-of-range totals safely', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SurveyProgressHeaderWidget(
              currentSection: 1,
              totalSections: 24,
              sectionTitle: 'A: Respondent Details',
              answeredCount: 5,
              totalQuestions: 0,
              progressPercent: 0,
              currentQuestionIndex: -1,
              totalInSection: 0,
            ),
          ),
        ),
      );

      expect(find.text('Page 1 of 1'), findsOneWidget);
      expect(find.text('0% complete • 1 answered'), findsOneWidget);
      expect(find.text('0 remaining'), findsOneWidget);
    });

    testWidgets('SurveyNavBarWidget displays clean Page X / Y label', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SurveyNavBarWidget(
              currentIndex: 4,
              totalQuestions: 32,
              isReviewMode: false,
              isSubmitting: false,
              canGoNext: true,
              onPrev: () {},
              onNext: () {},
              onSaveDraft: () {},
            ),
          ),
        ),
      );

      expect(find.text('Page 5 / 32'), findsOneWidget);
    });
  });
}
