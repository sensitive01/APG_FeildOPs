import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../survey_screen.dart';
import '../utils/survey_validation_helper.dart';

class SurveyReviewWidget extends StatefulWidget {
  final List<SurveyQuestion> questions;
  final Map<String, dynamic> answers;
  final ValueChanged<int>? onEditQuestion;
  final ValueChanged<String>? onEditSection;
  final List<MissingFieldItem>? missingItems;
  final List<MissingFieldItem>? unfilledItems;
  final bool isReadOnly;
  final String? householdId;
  final String? surveyStatus;
  final String? enumeratorName;
  final String? clusterLocation;
  final bool isConfirmed;
  final ValueChanged<bool>? onConfirmationChanged;

  /// Ordered list of all active sections from survey_sections, each entry:
  /// { 'id': String, 'title': String, 'code': String, 'displayOrder': int }
  /// Used to position [pestWidget] at its correct display_order slot.
  final List<Map<String, dynamic>> orderedSections;

  /// The Section E structured widget (PestDiseaseSectionWidget).
  /// Rendered at the position of the section with section_code == 'E'.
  final Widget? pestWidget;

  /// The Section F structured widget (LivestockPestDiseaseSectionWidget).
  /// Rendered at the position of the section with section_code == 'SEC-F'.
  final Widget? livestockWidget;

  /// The Section O combined widget (SchemeMatrixSectionWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'O' or 'SEC-O'.
  final Widget? schemeMatrixWidget;

  /// The Section P combined widget (P2TrainingNeedsSectionWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'P' or 'SEC-P'.
  final Widget? p2TrainingNeedsWidget;

  /// The Section R combined widget (GenderDecisionMakingReviewWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'R' or 'SEC-R'.
  final Widget? genderDecisionMakingWidget;

  /// The Section S combined widget (HouseholdExpenditureReviewWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'S' or 'SEC-S'.
  final Widget? householdExpenditureWidget;

  /// The Section T combined widget (GenderWorkDistributionReviewWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'T' or 'SEC-T'.
  final Widget? genderWorkDistributionWidget;

  /// The Section X combined widget (BorderSpecificConstraintsReviewWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'X'.
  final Widget? borderSpecificConstraintsWidget;

  /// The Section Y combined widget (HouseholdPriorityNeedsReviewWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'Y'.
  final Widget? householdPriorityNeedsWidget;

  /// The Section Z combined widget (EnumeratorObservationReviewWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'Z'.
  final Widget? enumeratorObservationWidget;

  /// The Section A structured widget (RespondentDetailsSectionWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'A' or 'SEC-A'.
  final Widget? respondentDetailsWidget;

  /// The Section B structured widget (HouseholdProfileSectionWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'B' or 'SEC-B'.
  final Widget? householdProfileWidget;

  /// The Section C structured widget (HouseholdAssetsSectionWidget in read-only mode).
  /// Rendered at the position of the section with section_code == 'C' or 'SEC-C'.
  final Widget? householdAssetsWidget;
  final Widget? agriculturalInfoWidget;
  final Widget? climateChangeWidget;
  final Widget? organicFarmingWidget;
  final Widget? itkSectionWidget;
  final Widget? processingSectionWidget;
  final Widget? seedProductionWidget;
  final Widget? seasonalityWidget;
  final Widget? householdIncomeWidget;
  final Widget? produceMarketingWidget;
  final Widget? extensionServicesWidget;
  final Widget? financialInclusionWidget;
  final Widget? operationalGapWidget;
  final Widget? genderParticipationWidget;
  final Widget? foodSecurityWidget;

  const SurveyReviewWidget({
    super.key,
    required this.questions,
    required this.answers,
    this.onEditQuestion,
    this.onEditSection,
    this.missingItems,
    this.unfilledItems,
    this.isReadOnly = false,
    this.householdId,
    this.surveyStatus,
    this.enumeratorName,
    this.clusterLocation,
    this.isConfirmed = false,
    this.onConfirmationChanged,
    this.orderedSections = const [],
    this.pestWidget,
    this.livestockWidget,
    this.schemeMatrixWidget,
    this.p2TrainingNeedsWidget,
    this.genderDecisionMakingWidget,
    this.householdExpenditureWidget,
    this.genderWorkDistributionWidget,
    this.borderSpecificConstraintsWidget,
    this.householdPriorityNeedsWidget,
    this.enumeratorObservationWidget,
    this.respondentDetailsWidget,
    this.householdProfileWidget,
    this.householdAssetsWidget,
    this.agriculturalInfoWidget,
    this.climateChangeWidget,
    this.organicFarmingWidget,
    this.itkSectionWidget,
    this.processingSectionWidget,
    this.seedProductionWidget,
    this.seasonalityWidget,
    this.householdIncomeWidget,
    this.produceMarketingWidget,
    this.extensionServicesWidget,
    this.financialInclusionWidget,
    this.operationalGapWidget,
    this.genderParticipationWidget,
    this.foodSecurityWidget,
  });

  @override
  State<SurveyReviewWidget> createState() => _SurveyReviewWidgetState();
}

class _ReviewGroup {
  final String id;
  final String label;
  final List<Widget> children;

  const _ReviewGroup({
    required this.id,
    required this.label,
    required this.children,
  });
}

class _SurveyReviewWidgetState extends State<SurveyReviewWidget> {
  static const int _pageSize = 3;
  final Set<String> _expandedGroupIds = {};
  bool _expandAll = false;
  int _currentPage = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goToPage(int page, int totalPages) {
    final clamped = page.clamp(0, totalPages > 0 ? totalPages - 1 : 0);
    setState(() {
      _currentPage = clamped;
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _groupKeyForSection(String code, String title) {
    final c = code.toUpperCase();
    final t = title.toLowerCase();
    if (c == 'A' || c == 'SEC-A' || c.startsWith('A-') ||
        c == 'B' || c == 'SEC-B' || c.startsWith('B-') || c == 'B1' || c == 'SEC-B1' ||
        c == 'C' || c == 'SEC-C' || c.startsWith('C-') || c == 'C10' || c == 'SEC-C10') {
      return 'A-C';
    }
    if (c == 'D' || c == 'SEC-D' || c.startsWith('D-') ||
        c == 'E' || c == 'SEC-E' || t.contains('livestock') || t.contains('crop')) {
      return 'D-E';
    }
    if (c == 'F' || c == 'SEC-F' || t.contains('climate') ||
        c == 'G' || c == 'SEC-G' || t.contains('organic') || t.contains('soil')) {
      return 'F-G';
    }
    if (c == 'H' || c == 'SEC-H' || t.contains('itk') || t.contains('indigenous') ||
        c == 'I' || c == 'SEC-I' || t.contains('processing')) {
      return 'H-I';
    }
    if (c == 'J' || c == 'SEC-J' || t.contains('income') ||
        c == 'K' || c == 'SEC-K' || t.contains('seasonality') || t.contains('employment') ||
        c == 'L' || c == 'SEC-L' || t.contains('marketing')) {
      return 'J-L';
    }
    if (c == 'M' || c == 'SEC-M' || t.contains('seed') ||
        c == 'N' || c == 'SEC-N' || t.contains('scheme') ||
        c == 'O' || c == 'SEC-O' || t.contains('extension') ||
        c == 'P' || c == 'SEC-P' || t.contains('financial')) {
      return 'M-P';
    }
    if (c == 'Q' || c == 'SEC-Q' || t.contains('gender') || t.contains('women')) {
      return 'Q';
    }
    if (c == 'R' || c == 'SEC-R' || t.contains('expenditure')) {
      return 'R';
    }
    if (c == 'S' || c == 'SEC-S' || t.contains('operational')) {
      return 'S';
    }
    if (c == 'T' || c == 'SEC-T' || t.contains('food security')) {
      return 'T';
    }
    if (c == 'U' || c == 'SEC-U' || c == 'P2' || c == 'SEC-P2' || t.contains('training') || t.contains('skill')) {
      return 'U';
    }
    if (c == 'V' || c == 'SEC-V' || t.contains('border')) {
      return 'V';
    }
    if (c == 'W' || c == 'SEC-W' || c == 'Y' || c == 'SEC-Y' || t.contains('priority needs')) {
      return 'W';
    }
    if (c == 'X' || c == 'SEC-X' || c == 'Z' || c == 'SEC-Z' || t.contains('enumerator observation')) {
      return 'X';
    }
    return 'OTHER';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questions = widget.questions;
    final answers = widget.answers;
    final orderedSections = widget.orderedSections;
    final respondentDetailsWidget = widget.respondentDetailsWidget;
    final householdProfileWidget = widget.householdProfileWidget;
    final householdAssetsWidget = widget.householdAssetsWidget;
    final agriculturalInfoWidget = widget.agriculturalInfoWidget;
    final livestockWidget = widget.livestockWidget;
    final climateChangeWidget = widget.climateChangeWidget;
    final organicFarmingWidget = widget.organicFarmingWidget;
    final itkSectionWidget = widget.itkSectionWidget;
    final processingSectionWidget = widget.processingSectionWidget;
    final householdIncomeWidget = widget.householdIncomeWidget;
    final seasonalityWidget = widget.seasonalityWidget;
    final produceMarketingWidget = widget.produceMarketingWidget;
    final seedProductionWidget = widget.seedProductionWidget;
    final schemeMatrixWidget = widget.schemeMatrixWidget;
    final extensionServicesWidget = widget.extensionServicesWidget;
    final financialInclusionWidget = widget.financialInclusionWidget;
    final genderParticipationWidget = widget.genderParticipationWidget;
    final genderDecisionMakingWidget = widget.genderDecisionMakingWidget;
    final genderWorkDistributionWidget = widget.genderWorkDistributionWidget;
    final householdExpenditureWidget = widget.householdExpenditureWidget;
    final operationalGapWidget = widget.operationalGapWidget;
    final foodSecurityWidget = widget.foodSecurityWidget;
    final p2TrainingNeedsWidget = widget.p2TrainingNeedsWidget;
    final borderSpecificConstraintsWidget =
        widget.borderSpecificConstraintsWidget;
    final householdPriorityNeedsWidget = widget.householdPriorityNeedsWidget;
    final enumeratorObservationWidget = widget.enumeratorObservationWidget;
    final pestWidget = widget.pestWidget;

    // Mirror the same conditional-visibility logic used in survey_screen.dart.
    bool isVisible(SurveyQuestion q) {
      final parentId = q.conditionalOnQuestionId;
      final requiredValue = q.conditionalOnValue;
      if (parentId == null || parentId.isEmpty) return true;
      if (requiredValue == null || requiredValue.isEmpty) return true;
      final parentAnswer = answers[parentId];
      if (parentAnswer == null) return false;
      final parentStr = parentAnswer.toString().trim().toLowerCase();
      return parentStr == requiredValue.trim().toLowerCase();
    }

    final visibleQuestions = questions.where(isVisible).toList();

    // Build a map: sectionTitle → questions (preserving section order from DB)
    // When schemeMatrixWidget is provided, exclude O-01 and O-02 from the
    // regular question map (they are rendered inside schemeMatrixWidget).
    final oQuestionIds = schemeMatrixWidget != null
        ? const {
            'cf094f24-5672-42be-8de1-9752cc08d93c',
            'd4f5d4b5-505d-4046-aacc-4ef39210da52',
          }
        : const <String>{};
    final sections = <String, List<SurveyQuestion>>{};
    for (final q in visibleQuestions) {
      if (oQuestionIds.contains(q.id)) continue;
      if (respondentDetailsWidget != null &&
          (q.sectionTitle.toLowerCase().contains('respondent') ||
           q.sectionTitle.startsWith('A:') ||
           q.sectionTitle.startsWith('A -') ||
           (q.questionCode != null && q.questionCode!.startsWith('A-')))) {
        continue;
      }
      if (householdProfileWidget != null &&
          (q.sectionTitle.toLowerCase().contains('household profile') ||
           q.sectionTitle.startsWith('B:') ||
           q.sectionTitle.startsWith('B -') ||
           (q.questionCode != null && q.questionCode!.startsWith('B-')) ||
           q.id.startsWith('B1_'))) {
        continue;
      }
      sections.putIfAbsent(q.sectionTitle, () => []).add(q);
    }

    // Build the ordered list of section slivers, inserting pestWidget at the
    // correct position according to orderedSections display_order.
    //
    // Strategy:
    //   1. Walk orderedSections in display_order order.
    //   2. For each section:
    //      a. If section_code == 'E' and pestWidget != null → emit pestWidget sliver.
    //      b. Otherwise, if the section title exists in the questions map → emit
    //         the normal question-list sliver.
    //      c. Sections with no questions AND no special widget are skipped.
    //   3. Any section titles in `sections` that were NOT matched by orderedSections
    //      are appended at the end (safety fallback).

    final Map<String, List<Widget>> groupedChildren = {};
    final handledTitles = <String>{};

    void addToGroup(String code, String title, Widget child) {
      final gid = _groupKeyForSection(code, title);
      groupedChildren.putIfAbsent(gid, () => []).add(child);
    }

    if (orderedSections.isNotEmpty) {
      for (final sec in orderedSections) {
        final code = (sec['code'] as String? ?? '').toUpperCase();
        final title = sec['title'] as String? ?? '';

        // Section A: render the combined respondent details widget
        if ((code == 'A' || code == 'SEC-A' || code.startsWith('A-')) &&
            respondentDetailsWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: respondentDetailsWidget,
            ),
          );
          continue;
        }

        // Section B: render the combined household profile widget
        if ((code == 'B' || code == 'SEC-B' || code.startsWith('B-') || code == 'B1' || code == 'SEC-B1') &&
            householdProfileWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: householdProfileWidget,
            ),
          );
          continue;
        }

        // Section C: render the combined household assets / land / livestock widget
        if ((code == 'C' || code == 'SEC-C' || code.startsWith('C-') || code == 'C10' || code == 'SEC-C10') &&
            householdAssetsWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: householdAssetsWidget,
            ),
          );
          continue;
        }

        // Section D: render the combined agricultural information / cropping widget
        if ((code == 'D' || code == 'SEC-D' || code.startsWith('D-')) &&
            agriculturalInfoWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: agriculturalInfoWidget,
            ),
          );
          continue;
        }

        // Section E: render the Livestock Inventory & Management widget
        if ((code == 'E' || code == 'SEC-E' || title.contains('Livestock')) && livestockWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: livestockWidget,
            ),
          );
          continue;
        }

        // Section F: render the Climate Change widget
        if ((code == 'F' || code == 'SEC-F' || title.contains('Climate Change')) &&
            climateChangeWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: climateChangeWidget,
            ),
          );
          continue;
        }

        // Section G: render the Organic & Natural Farming widget
        if ((code == 'G' || code == 'SEC-G' || title.contains('Organic')) &&
            organicFarmingWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: organicFarmingWidget,
            ),
          );
          continue;
        }

        // Section H: render the Indigenous Technical Knowledge (ITK) widget
        if ((code == 'H' || code == 'SEC-H' || title.contains('Indigenous Technical Knowledge') || title.contains('ITK')) &&
            itkSectionWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: itkSectionWidget,
            ),
          );
          continue;
        }

        // Section I: render the Processing & Value Addition widget
        if ((code == 'I' || code == 'SEC-I' || title.contains('Processing') || title.contains('Value Addition')) &&
            processingSectionWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: processingSectionWidget,
            ),
          );
          continue;
        }

        // Section M: render Seed Production widget
        if ((code == 'M' || code == 'SEC-M' || title.contains('Seed Production')) &&
            seedProductionWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: seedProductionWidget,
            ),
          );
          continue;
        }

        // Section J: render Household Income widget
        if ((code == 'J' || code == 'SEC-J' || title.contains('Income')) &&
            householdIncomeWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: householdIncomeWidget,
            ),
          );
          continue;
        }

        // Section K: render Seasonality / Employment Calendar widget
        if ((code == 'K' || code == 'SEC-K' || title.contains('Seasonality') || title.contains('Employment Calendar')) &&
            seasonalityWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: seasonalityWidget,
            ),
          );
          continue;
        }

        // Section L: render Produce Marketing widget
        if ((code == 'L' || code == 'SEC-L' || title.contains('Marketing') || title.contains('Farm Produce')) &&
            produceMarketingWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: produceMarketingWidget,
            ),
          );
          continue;
        }

        // Section N / O: render the combined scheme matrix widget (Govt Schemes)
        if ((code == 'N' || code == 'SEC-N' || (code == 'O' && title.contains('Scheme')) || title.contains('Schemes')) && schemeMatrixWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: schemeMatrixWidget,
            ),
          );
          continue;
        }

        // Section U: render the training needs widget
        if ((code == 'U' || code == 'SEC-U' || code == 'P2' || code == 'SEC-P2' || title.contains('Training') || title.contains('Need Assessment')) && p2TrainingNeedsWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: p2TrainingNeedsWidget,
            ),
          );
          continue;
        }

        // Section Q: render unified gender participation widget (Q1, Q2, Q3)
        if ((code == 'Q' || code == 'SEC-Q' || title.contains('Gender') || title.contains('Women & Youth')) &&
            (genderParticipationWidget != null || genderDecisionMakingWidget != null || genderWorkDistributionWidget != null)) {
          handledTitles.add(title);
          if (genderParticipationWidget != null) {
            addToGroup(
              code,
              title,
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: genderParticipationWidget,
              ),
            );
          } else {
            if (genderDecisionMakingWidget != null) {
              addToGroup(code, title, genderDecisionMakingWidget);
            }
            if (genderWorkDistributionWidget != null) {
              addToGroup(code, title, genderWorkDistributionWidget);
            }
          }
          continue;
        }

        // Section O (Extension Services): render read-only ExtensionServicesSectionWidget
        if ((code == 'O' || code == 'SEC-O') &&
            !title.toLowerCase().contains('scheme') &&
            extensionServicesWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: extensionServicesWidget,
            ),
          );
          continue;
        }

        // Section P (Financial Inclusion): render read-only FinancialInclusionSectionWidget
        if ((code == 'P' || code == 'SEC-P') &&
            !title.toLowerCase().contains('training') &&
            !title.toLowerCase().contains('skill') &&
            financialInclusionWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: financialInclusionWidget,
            ),
          );
          continue;
        }

        // Section S (Operational Gap): render read-only OperationalGapSectionWidget
        if ((code == 'S' || code == 'SEC-S') &&
            !title.toLowerCase().contains('expenditure') &&
            operationalGapWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: operationalGapWidget,
            ),
          );
          continue;
        }

        // Section R (or legacy S Expenditure): render the household expenditure widget
        if ((code == 'R' || code == 'SEC-R' || title.contains('Expenditure')) &&
            householdExpenditureWidget != null) {
          handledTitles.add(title);
          addToGroup(code, title, householdExpenditureWidget);
          continue;
        }

        // Section T: render Food Security & Nutrition widget
        if ((code == 'T' || code == 'SEC-T' || title.contains('Food Security')) && foodSecurityWidget != null) {
          handledTitles.add(title);
          addToGroup(
            code,
            title,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: foodSecurityWidget,
            ),
          );
          continue;
        }

        // Section V: render the border-specific constraints widget
        if ((code == 'V' || code == 'SEC-V' || title.contains('Border')) && borderSpecificConstraintsWidget != null) {
          handledTitles.add(title);
          addToGroup(code, title, borderSpecificConstraintsWidget);
          continue;
        }

        // Section W / Y: render the household priority needs widget
        if ((code == 'W' || code == 'SEC-W' || code == 'Y' || code == 'SEC-Y' || title.contains('Priority Needs')) && householdPriorityNeedsWidget != null) {
          handledTitles.add(title);
          addToGroup(code, title, householdPriorityNeedsWidget);
          continue;
        }

        // Section X / Z: render the enumerator observation widget
        if ((code == 'X' || code == 'SEC-X' || code == 'Z' || code == 'SEC-Z' || title.contains('Enumerator Observation')) && enumeratorObservationWidget != null) {
          handledTitles.add(title);
          addToGroup(code, title, enumeratorObservationWidget);
          continue;
        }

        if (sections.containsKey(title)) {
          final sectionQs = sections[title]!;
          final filteredQs =
              (code == 'O' || code == 'SEC-O') && schemeMatrixWidget != null
              ? sectionQs
                    .where(
                      (q) =>
                          q.id != 'cf094f24-5672-42be-8de1-9752cc08d93c' &&
                          q.id != 'd4f5d4b5-505d-4046-aacc-4ef39210da52',
                    )
                    .toList()
              : sectionQs;
          if (filteredQs.isNotEmpty) {
            handledTitles.add(title);
            addToGroup(
              code,
              title,
              _buildSectionSliver(
                context,
                theme,
                title,
                filteredQs,
                visibleQuestions,
              ),
            );
          } else {
            handledTitles.add(title);
          }
        }
      }

      // Fallback: emit any section titles not covered by orderedSections
      for (final entry in sections.entries) {
        if (!handledTitles.contains(entry.key)) {
          addToGroup(
            '',
            entry.key,
            _buildSectionSliver(
              context,
              theme,
              entry.key,
              entry.value,
              visibleQuestions,
            ),
          );
        }
      }
    } else {
      for (final entry in sections.entries) {
        addToGroup(
          '',
          entry.key,
          _buildSectionSliver(
            context,
            theme,
            entry.key,
            entry.value,
            visibleQuestions,
          ),
        );
      }
      if (pestWidget != null) {
        addToGroup('D', 'Agriculture', pestWidget);
      }
      if (livestockWidget != null) {
        addToGroup('E', 'Livestock', livestockWidget);
      }
    }

    final missingItems = widget.missingItems ??
        SurveyValidationHelper.findMissingFields(
          questions: questions,
          answers: answers,
          isQuestionVisible: isVisible,
          skippedSectionTitles: handledTitles,
          hasASection: respondentDetailsWidget != null,
          hasBSection: householdProfileWidget != null,
          orderedSections: orderedSections,
        );
    final missingByGroup = <String, List<MissingFieldItem>>{};
    for (final item in missingItems) {
      missingByGroup.putIfAbsent(item.groupId, () => []).add(item);
    }
    final unansweredRequired = missingItems.length;

    final allUnfilledItems = widget.unfilledItems ??
        SurveyValidationHelper.findMissingFields(
          questions: questions,
          answers: answers,
          isQuestionVisible: isVisible,
          skippedSectionTitles: handledTitles,
          hasASection: respondentDetailsWidget != null,
          hasBSection: householdProfileWidget != null,
          orderedSections: orderedSections,
          includeOptional: true,
        );
    final optionalUnfilledItems =
        allUnfilledItems.where((i) => !i.isRequired).toList();
    final optionalUnfilledByGroup = <String, List<MissingFieldItem>>{};
    for (final item in optionalUnfilledItems) {
      optionalUnfilledByGroup.putIfAbsent(item.groupId, () => []).add(item);
    }

    const groupDefs = <Map<String, String>>[
      {'id': 'A-C', 'label': 'A–C: Household profile and assets'},
      {'id': 'D-E', 'label': 'D–E: Agriculture, crops and livestock'},
      {'id': 'F-G', 'label': 'F–G: Climate, natural farming and soil'},
      {'id': 'H-I', 'label': 'H–I: Other livelihood and processing'},
      {'id': 'J-L', 'label': 'J–L: Income, seasonality and markets'},
      {'id': 'M-P', 'label': 'M–P: Seed, schemes, extension and finance'},
      {'id': 'Q', 'label': 'Q: Gender, women and youth'},
      {'id': 'R', 'label': 'R: Major household expenditure'},
      {'id': 'S', 'label': 'S: Operational gaps'},
      {'id': 'T', 'label': 'T: Food security and nutrition'},
      {'id': 'U', 'label': 'U: Skill and training needs'},
      {'id': 'V', 'label': 'V: Border-specific constraints'},
      {'id': 'W', 'label': 'W: Household priority needs'},
      {'id': 'X', 'label': 'X: Enumerator observation and closure'},
      {'id': 'OTHER', 'label': 'Additional survey questions'},
    ];

    final reviewGroups = <_ReviewGroup>[
      for (final def in groupDefs)
        if ((groupedChildren[def['id']!] ?? const []).isNotEmpty)
          _ReviewGroup(
            id: def['id']!,
            label: def['label']!,
            children: groupedChildren[def['id']!]!,
          ),
    ];

    final hhIdDisplay = (widget.householdId?.isNotEmpty == true)
        ? widget.householdId!
        : '—';
    final statusDisplay = (widget.surveyStatus?.isNotEmpty == true)
        ? widget.surveyStatus!
        : (widget.isReadOnly ? 'Submitted' : 'Draft');
    final enumeratorDisplay = (widget.enumeratorName?.isNotEmpty == true)
        ? widget.enumeratorName!
        : 'Assigned ID';
    final clusterDisplay = (widget.clusterLocation?.isNotEmpty == true)
        ? widget.clusterLocation!
        : 'Assigned location';

    final totalGroups = reviewGroups.length;
    final totalPages = totalGroups == 0 ? 1 : (totalGroups / _pageSize).ceil();
    final safePage = _currentPage.clamp(0, totalPages - 1);
    final startIdx = totalGroups == 0 ? 0 : safePage * _pageSize;
    final endIdx = totalGroups == 0
        ? 0
        : (startIdx + _pageSize).clamp(0, totalGroups);
    final pagedGroups = reviewGroups.sublist(startIdx, endIdx);

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── HOUSEHOLD SURVEY SUMMARY Card ──────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'HOUSEHOLD SURVEY SUMMARY',
                              style: GoogleFonts.manrope(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F0FE),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Review before submit',
                              style: GoogleFonts.manrope(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1A73E8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _summaryMetaCell(
                              'Household ID',
                              hhIdDisplay,
                              theme,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _summaryMetaCell(
                              'Survey status',
                              statusDisplay,
                              theme,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _summaryMetaCell(
                              'Enumerator ID',
                              enumeratorDisplay,
                              theme,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _summaryMetaCell(
                              'Cluster / Village',
                              clusterDisplay,
                              theme,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 28),

                      if (unansweredRequired > 0 && !widget.isReadOnly) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF5F5),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.error.withAlpha(140),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: AppTheme.error,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '$unansweredRequired required field(s) missing. Complete the highlighted sections below before submitting.',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.error,
                                  ),
                                ),
                              ),
                              if (missingItems.first.questionIndex != null &&
                                  widget.onEditQuestion != null)
                                TextButton(
                                  onPressed: () => widget.onEditQuestion!(
                                    missingItems.first.questionIndex!,
                                  ),
                                  child: Text(
                                    'Fill Now',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.error,
                                    ),
                                  ),
                                )
                              else if (missingItems.first.sectionCode != null &&
                                  widget.onEditSection != null)
                                TextButton(
                                  onPressed: () => widget.onEditSection!(
                                    missingItems.first.sectionCode!,
                                  ),
                                  child: Text(
                                    'Fill Now',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.error,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],

                      // ── Section-wise review header ───────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Section-wise review',
                                  style: GoogleFonts.manrope(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                if (totalGroups > 0)
                                  Text(
                                    'Showing ${startIdx + 1}–$endIdx of $totalGroups sections • Page ${safePage + 1} of $totalPages',
                                    style: GoogleFonts.manrope(
                                      fontSize: 11.5,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _expandAll = !_expandAll;
                                if (_expandAll) {
                                  _expandedGroupIds
                                      .addAll(pagedGroups.map((g) => g.id));
                                } else {
                                  for (final g in pagedGroups) {
                                    _expandedGroupIds.remove(g.id);
                                  }
                                }
                              });
                            },
                            icon: Icon(
                              _expandAll
                                  ? Icons.unfold_less_rounded
                                  : Icons.unfold_more_rounded,
                              size: 16,
                            ),
                            label: Text(
                              _expandAll ? 'Collapse page' : 'Expand page',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (totalPages > 1) ...[
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(totalPages, (pIdx) {
                              final isSel = pIdx == safePage;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    'Page ${pIdx + 1}',
                                    style: GoogleFonts.manrope(
                                      fontSize: 11.5,
                                      fontWeight: isSel
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSel
                                          ? Colors.white
                                          : theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  selected: isSel,
                                  selectedColor: AppTheme.primary,
                                  backgroundColor: const Color(0xFFF4F6F8),
                                  side: BorderSide(
                                    color: isSel
                                        ? AppTheme.primary
                                        : theme.colorScheme.outlineVariant,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) =>
                                      _goToPage(pIdx, totalPages),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      ...pagedGroups.asMap().entries.map((entry) {
                        final grp = entry.value;
                        final isExpanded = _expandedGroupIds.contains(grp.id);
                        final grpMissing = missingByGroup[grp.id] ?? const [];
                        final grpOptionalUnfilled =
                            optionalUnfilledByGroup[grp.id] ?? const [];
                        final hasMissing =
                            grpMissing.isNotEmpty && !widget.isReadOnly;
                        final hasOptionalUnfilled =
                            grpOptionalUnfilled.isNotEmpty &&
                            !widget.isReadOnly;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: hasMissing
                                ? const Color(0xFFFFF8F6)
                                : hasOptionalUnfilled
                                ? const Color(0xFFFFFBF2)
                                : isExpanded
                                ? const Color(0xFFFAFCFA)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: hasMissing
                                  ? AppTheme.error.withAlpha(170)
                                  : hasOptionalUnfilled
                                  ? AppTheme.warning.withAlpha(170)
                                  : isExpanded
                                  ? AppTheme.primary.withAlpha(110)
                                  : theme.colorScheme.outlineVariant,
                              width: (hasMissing || hasOptionalUnfilled)
                                  ? 1.5
                                  : (isExpanded ? 1.3 : 1),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedGroupIds.remove(grp.id);
                                    } else {
                                      _expandedGroupIds.add(grp.id);
                                    }
                                  });
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          grp.id,
                                          style: GoogleFonts.manrope(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          grp.label,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.manrope(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: hasMissing
                                              ? const Color(0xFFFFEBEE)
                                              : hasOptionalUnfilled
                                              ? const Color(0xFFFFF3E0)
                                              : isExpanded
                                              ? AppTheme.primary
                                              : const Color(0xFFE8F5E9),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              hasMissing
                                                  ? '${grpMissing.length} Missing'
                                                  : hasOptionalUnfilled
                                                  ? '${grpOptionalUnfilled.length} Unfilled'
                                                  : (isExpanded ? 'Hide' : 'Review'),
                                              style: GoogleFonts.manrope(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: hasMissing
                                                    ? AppTheme.error
                                                    : hasOptionalUnfilled
                                                    ? AppTheme.warning
                                                    : isExpanded
                                                    ? Colors.white
                                                    : const Color(0xFF2E7D32),
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Icon(
                                              isExpanded
                                                  ? Icons.keyboard_arrow_up
                                                  : Icons.keyboard_arrow_down,
                                              size: 14,
                                              color: hasMissing
                                                  ? AppTheme.error
                                                  : hasOptionalUnfilled
                                                  ? AppTheme.warning
                                                  : isExpanded
                                                  ? Colors.white
                                                  : const Color(0xFF2E7D32),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isExpanded) ...[
                                Divider(
                                  height: 1,
                                  color: theme.colorScheme.outlineVariant
                                      .withAlpha(120),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: grp.children,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                      if (totalPages > 1) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            OutlinedButton.icon(
                              onPressed: safePage > 0
                                  ? () => _goToPage(safePage - 1, totalPages)
                                  : null,
                              icon: const Icon(Icons.chevron_left, size: 18),
                              label: const Text('Prev'),
                            ),
                            Text(
                              'Page ${safePage + 1} / $totalPages',
                              style: GoogleFonts.manrope(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: safePage < totalPages - 1
                                  ? () => _goToPage(safePage + 1, totalPages)
                                  : null,
                              icon: const Icon(Icons.chevron_right, size: 18),
                              label: const Text('Next'),
                            ),
                          ],
                        ),
                      ],

                      const Divider(height: 28),

                      // ── Completeness check & Live validation ─────────────
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Completeness check',
                              style: GoogleFonts.manrope(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: unansweredRequired > 0
                                  ? AppTheme.warningContainer
                                  : const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Live validation',
                              style: GoogleFonts.manrope(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: unansweredRequired > 0
                                    ? AppTheme.warning
                                    : const Color(0xFF2E7D32),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        unansweredRequired > 0
                            ? '$unansweredRequired required field(s) need to be filled before submitting:'
                            : optionalUnfilledItems.isNotEmpty
                            ? '${optionalUnfilledItems.length} unfilled field(s) found across the survey (highlighted below):'
                            : 'All required questions answered across ${reviewGroups.length} section groups. Ready for confirmation.',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: (unansweredRequired > 0 ||
                                  optionalUnfilledItems.isNotEmpty)
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: unansweredRequired > 0
                              ? AppTheme.error
                              : optionalUnfilledItems.isNotEmpty
                              ? AppTheme.warning
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (missingItems.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF5F5),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.error.withAlpha(110),
                            ),
                          ),
                          child: Column(
                            children: missingItems.asMap().entries.map((e) {
                              final idx = e.key;
                              final item = e.value;
                              final canGoToQuestion =
                                  item.questionIndex != null &&
                                  item.questionIndex! >= 0 &&
                                  widget.onEditQuestion != null;
                              final canGoToSection =
                                  !canGoToQuestion &&
                                  item.sectionCode != null &&
                                  widget.onEditSection != null;
                              return Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.sectionTitle,
                                                style: GoogleFonts.manrope(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.error,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.fieldLabel,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.manrope(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: theme
                                                      .colorScheme.onSurface,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (canGoToQuestion ||
                                            canGoToSection) ...[
                                          const SizedBox(width: 8),
                                          OutlinedButton(
                                            onPressed: () {
                                              if (canGoToQuestion) {
                                                widget.onEditQuestion!(
                                                  item.questionIndex!,
                                                );
                                              } else if (canGoToSection) {
                                                widget.onEditSection!(
                                                  item.sectionCode!,
                                                );
                                              }
                                            },
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              side: BorderSide(
                                                color: AppTheme.error,
                                              ),
                                            ),
                                            child: Text(
                                              'Go to',
                                              style: GoogleFonts.manrope(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.error,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (idx < missingItems.length - 1)
                                    Divider(
                                      height: 1,
                                      color: AppTheme.error.withAlpha(60),
                                    ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      if (optionalUnfilledItems.isNotEmpty &&
                          !widget.isReadOnly) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBF2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.warning.withAlpha(130),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${optionalUnfilledItems.length} unfilled optional field(s):',
                                style: GoogleFonts.manrope(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.warning,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 320),
                                child: SingleChildScrollView(
                                  child: Column(
                                    children: optionalUnfilledItems.asMap().entries.map((e) {
                                final idx = e.key;
                                final item = e.value;
                                final canGoToQuestion =
                                    item.questionIndex != null &&
                                    item.questionIndex! >= 0 &&
                                    widget.onEditQuestion != null;
                                final canGoToSection =
                                    !canGoToQuestion &&
                                    item.sectionCode != null &&
                                    widget.onEditSection != null;
                                return Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.sectionTitle,
                                                  style: GoogleFonts.manrope(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppTheme.warning,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  item.fieldLabel,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.manrope(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: theme
                                                        .colorScheme.onSurface,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (canGoToQuestion ||
                                              canGoToSection) ...[
                                            const SizedBox(width: 8),
                                            OutlinedButton(
                                              onPressed: () {
                                                if (canGoToQuestion) {
                                                  widget.onEditQuestion!(
                                                    item.questionIndex!,
                                                  );
                                                } else if (canGoToSection) {
                                                  widget.onEditSection!(
                                                    item.sectionCode!,
                                                  );
                                                }
                                              },
                                              style: OutlinedButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                minimumSize: Size.zero,
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                side: BorderSide(
                                                  color: AppTheme.warning,
                                                ),
                                              ),
                                              child: Text(
                                                'Go to',
                                                style: GoogleFonts.manrope(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.warning,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    if (idx < optionalUnfilledItems.length - 1)
                                      Divider(
                                        height: 1,
                                        color: AppTheme.warning.withAlpha(60),
                                      ),
                                  ],
                                );
                              }).toList(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!widget.isReadOnly) ...[
                        const SizedBox(height: 12),
                        Material(
                          color: Colors.transparent,
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: widget.isConfirmed,
                            onChanged: (val) =>
                                widget.onConfirmationChanged?.call(val ?? false),
                            title: Text(
                              'I have reviewed the complete household report and confirm that the information is correctly recorded to the best of my knowledge.',
                              style: GoogleFonts.manrope(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _summaryMetaCell(String label, String value, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 11,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionSliver(
    BuildContext context,
    ThemeData theme,
    String sectionTitle,
    List<SurveyQuestion> sectionQuestions,
    List<SurveyQuestion> visibleQuestions,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  sectionTitle,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: sectionQuestions.asMap().entries.map((e) {
                final idx = e.key;
                final q = e.value;
                final globalIndex = widget.questions.indexOf(q);
                final ans = widget.answers[q.id];
                final isAnswered = !SurveyValidationHelper.isAnswerEmpty(ans);

                return Column(
                  children: [
                    Container(
                      color: (!isAnswered && !widget.isReadOnly)
                          ? (q.isRequired
                              ? const Color(0xFFFFF5F5)
                              : const Color(0xFFFFFBF2))
                          : null,
                      child: InkWell(
                        onTap: widget.onEditQuestion != null &&
                                !widget.isReadOnly &&
                                globalIndex >= 0
                            ? () => widget.onEditQuestion!(globalIndex)
                            : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(top: 5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: !isAnswered
                                    ? (q.isRequired
                                        ? AppTheme.error
                                        : AppTheme.warning)
                                    : AppTheme.success,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    q.questionText,
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  isAnswered
                                      ? Text(
                                          _formatAnswer(ans),
                                          style: GoogleFonts.manrope(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        )
                                      : Text(
                                          q.isRequired
                                              ? 'Not answered — Required'
                                              : 'Not answered — Optional',
                                          style: GoogleFonts.manrope(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: q.isRequired
                                                ? AppTheme.error
                                                : AppTheme.warning,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (!widget.isReadOnly)
                              Icon(
                                Icons.edit_rounded,
                                size: 14,
                                color: theme.colorScheme.outline,
                              ),
                          ],
                        ),
                      ),
                    ),
                    ),
                    if (idx < sectionQuestions.length - 1)
                      Divider(
                        height: 1,
                        indent: 32,
                        color: theme.colorScheme.outlineVariant,
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  String _formatAnswer(dynamic ans) {
    if (ans is List) return (ans).join(', ');
    if (ans is Map) {
      // Q-G-03 / Q-G-09 specify answer format
      if (ans.containsKey('selections')) {
        final selections = (ans['selections'] as List?)?.cast<String>() ?? [];
        final specifyText = (ans['specifyText'] as String?) ?? '';
        final base = selections.join(', ');
        if (specifyText.isNotEmpty) return '$base (Specify: $specifyText)';
        return base;
      }
      // GPS answer format
      if (ans.containsKey('lat')) {
        return 'GPS: ${(ans['lat'] as double).toStringAsFixed(4)}, ${(ans['lng'] as double).toStringAsFixed(4)}';
      }
    }
    if (ans is String && ans.startsWith('photo_captured_')) {
      return 'Photo captured ✓';
    }
    return ans.toString();
  }
}
