import '../survey_screen.dart';

/// Represents a single missing required field detected before survey submission.
class MissingFieldItem {
  final String groupId;
  final String sectionId;
  final String sectionTitle;
  final String fieldLabel;
  final int? questionIndex;
  final String? sectionCode;

  const MissingFieldItem({
    required this.groupId,
    required this.sectionId,
    required this.sectionTitle,
    required this.fieldLabel,
    this.questionIndex,
    this.sectionCode,
  });
}

/// Shared validator used by both [SurveyReviewWidget] (to highlight missing
/// sections/fields on the last review page) and [SurveyScreen._submitSurvey]
/// (to block submission until all required fields are filled).
class SurveyValidationHelper {
  SurveyValidationHelper._();

  /// Maps a section code and title to its review accordion group ID.
  static String groupKeyForSection(String code, String title) {
    final c = code.toUpperCase();
    final t = title.toLowerCase();
    if (c == 'A' ||
        c == 'SEC-A' ||
        c.startsWith('A-') ||
        c == 'B' ||
        c == 'SEC-B' ||
        c.startsWith('B-') ||
        c == 'B1' ||
        c == 'SEC-B1' ||
        c == 'C' ||
        c == 'SEC-C' ||
        c.startsWith('C-') ||
        c == 'C10' ||
        c == 'SEC-C10') {
      return 'A-C';
    }
    if (c == 'D' ||
        c == 'SEC-D' ||
        c.startsWith('D-') ||
        c == 'E' ||
        c == 'SEC-E' ||
        t.contains('livestock') ||
        t.contains('crop')) {
      return 'D-E';
    }
    if (c == 'F' ||
        c == 'SEC-F' ||
        t.contains('climate') ||
        c == 'G' ||
        c == 'SEC-G' ||
        t.contains('organic') ||
        t.contains('soil')) {
      return 'F-G';
    }
    if (c == 'H' ||
        c == 'SEC-H' ||
        t.contains('itk') ||
        t.contains('indigenous') ||
        c == 'I' ||
        c == 'SEC-I' ||
        t.contains('processing')) {
      return 'H-I';
    }
    if (c == 'J' ||
        c == 'SEC-J' ||
        t.contains('income') ||
        c == 'K' ||
        c == 'SEC-K' ||
        t.contains('seasonality') ||
        t.contains('employment') ||
        c == 'L' ||
        c == 'SEC-L' ||
        t.contains('marketing')) {
      return 'J-L';
    }
    if (c == 'M' ||
        c == 'SEC-M' ||
        t.contains('seed') ||
        c == 'N' ||
        c == 'SEC-N' ||
        t.contains('scheme') ||
        c == 'O' ||
        c == 'SEC-O' ||
        t.contains('extension') ||
        c == 'P' ||
        c == 'SEC-P' ||
        t.contains('financial')) {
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
    if (c == 'U' ||
        c == 'SEC-U' ||
        c == 'P2' ||
        c == 'SEC-P2' ||
        t.contains('training') ||
        t.contains('skill')) {
      return 'U';
    }
    if (c == 'V' || c == 'SEC-V' || t.contains('border')) {
      return 'V';
    }
    if (c == 'W' ||
        c == 'SEC-W' ||
        c == 'Y' ||
        c == 'SEC-Y' ||
        t.contains('priority needs')) {
      return 'W';
    }
    if (c == 'X' ||
        c == 'SEC-X' ||
        c == 'Z' ||
        c == 'SEC-Z' ||
        t.contains('enumerator observation')) {
      return 'X';
    }
    return 'OTHER';
  }

  /// Returns true when [ans] is considered unanswered/empty (including
  /// multipleChoice maps with "Other" selected and an empty specifyText).
  static bool isAnswerEmpty(dynamic ans) {
    if (ans == null) return true;
    if (ans is String) return ans.trim().isEmpty;
    if (ans is List) return ans.isEmpty;
    if (ans is Map && ans.containsKey('selections')) {
      final selections = (ans['selections'] as List?) ?? [];
      if (selections.isEmpty) return true;
      final otherSelected = selections.any(
        (s) => s.toString().trim().toLowerCase().startsWith('other'),
      );
      if (otherSelected) {
        final specifyText = (ans['specifyText'] as String?) ?? '';
        return specifyText.trim().isEmpty;
      }
      return false;
    }
    return false;
  }

  /// Evaluates all missing required fields across generic questions and core
  /// structured sections (such as Section A Respondent Details).
  static List<MissingFieldItem> findMissingFields({
    required List<SurveyQuestion> questions,
    required Map<String, dynamic> answers,
    required bool Function(SurveyQuestion q) isQuestionVisible,
    Set<String> skippedSectionIds = const {},
    Set<String> skippedSectionTitles = const {},
    bool hasASection = false,
    bool hasBSection = false,
    String aSectionId = '',
    List<Map<String, dynamic>> orderedSections = const [],
  }) {
    final missing = <MissingFieldItem>[];

    // Map sectionId -> sectionCode for fast lookup
    final sectionCodeById = <String, String>{};
    for (final sec in orderedSections) {
      final id = (sec['id'] ?? '').toString();
      final code = (sec['code'] ?? '').toString();
      if (id.isNotEmpty) sectionCodeById[id] = code;
    }

    // 1. Core Section A (Respondent & Location) required fields
    if (hasASection) {
      const aRequired = <MapEntry<String, String>>[
        MapEntry('A3_respondent_name', 'A3: Respondent Name'),
        MapEntry('A5_village', 'A5: Village Name'),
        MapEntry('A5_block', 'A5: Block / Subdivision'),
        MapEntry('A5_district', 'A5: District'),
      ];
      for (final entry in aRequired) {
        final val = answers[entry.key]?.toString().trim() ?? '';
        if (val.isEmpty) {
          missing.add(
            MissingFieldItem(
              groupId: 'A-C',
              sectionId: aSectionId,
              sectionTitle: 'Section A: Respondent Details',
              fieldLabel: entry.value,
              sectionCode: 'A',
            ),
          );
        }
      }
    }

    // 2. Generic template questions with isRequired == true
    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      if (!q.isRequired) continue;
      if (!isQuestionVisible(q)) continue;
      if (skippedSectionIds.contains(q.sectionId)) continue;
      if (skippedSectionTitles.contains(q.sectionTitle)) continue;

      if (hasASection &&
          (q.sectionTitle.toLowerCase().contains('respondent') ||
              q.sectionTitle.startsWith('A:') ||
              q.sectionTitle.startsWith('A -') ||
              (q.questionCode != null && q.questionCode!.startsWith('A-')))) {
        continue;
      }
      if (hasBSection &&
          (q.sectionTitle.toLowerCase().contains('household profile') ||
              q.sectionTitle.startsWith('B:') ||
              q.sectionTitle.startsWith('B -') ||
              (q.questionCode != null && q.questionCode!.startsWith('B-')) ||
              q.id.startsWith('B1_'))) {
        continue;
      }

      if (isAnswerEmpty(answers[q.id])) {
        final secCode = sectionCodeById[q.sectionId] ?? '';
        final codePrefix =
            (q.questionCode != null && q.questionCode!.isNotEmpty)
            ? '${q.questionCode}: '
            : '';
        missing.add(
          MissingFieldItem(
            groupId: groupKeyForSection(secCode, q.sectionTitle),
            sectionId: q.sectionId,
            sectionTitle: q.sectionTitle,
            fieldLabel: '$codePrefix${q.questionText}',
            questionIndex: i,
            sectionCode: secCode.isNotEmpty ? secCode : null,
          ),
        );
      }
    }

    return missing;
  }
}
