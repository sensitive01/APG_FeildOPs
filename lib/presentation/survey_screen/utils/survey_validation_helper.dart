import '../../../core/constants/survey_canonical_sections.dart';
import '../survey_screen.dart';

/// Represents a single unfilled field detected before survey submission.
class MissingFieldItem {
  final String groupId;
  final String sectionId;
  final String sectionTitle;
  final String fieldLabel;
  final int? questionIndex;
  final String? sectionCode;
  final bool isRequired;

  const MissingFieldItem({
    required this.groupId,
    required this.sectionId,
    required this.sectionTitle,
    required this.fieldLabel,
    this.questionIndex,
    this.sectionCode,
    this.isRequired = true,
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

  /// Evaluates all unfilled fields across generic questions and core
  /// structured sections (such as Section A Respondent Details).
  /// When [includeOptional] is true, unfilled non-required fields are also
  /// returned with `isRequired: false`.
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
    bool includeOptional = false,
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

    // 2. Generic template questions
    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      if (!includeOptional && !q.isRequired) continue;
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
            isRequired: q.isRequired,
          ),
        );
      }
    }

    // 1b. Optional Section A fields when includeOptional == true
    if (includeOptional && hasASection) {
      const aOptional = <_CustomFieldSpec>[
        _CustomFieldSpec('A2_salutation', 'A2: Salutation'),
        _CustomFieldSpec('A4_relationship_to_head', 'A4: Relationship to Household Head'),
        _CustomFieldSpec('A4_head_name', 'A4: Household Head Full Name'),
        _CustomFieldSpec('A4_head_age', 'A4: Household Head Age'),
        _CustomFieldSpec('A4_head_sex', 'A4: Household Head Sex'),
        _CustomFieldSpec('A5_state', 'A5: State'),
        _CustomFieldSpec('A6_mobile_number', 'A6: Mobile Number'),
        _CustomFieldSpec('A7_aadhaar_number', 'A7: Aadhaar Number'),
        _CustomFieldSpec('A8_survey_date', 'A8: Survey Date'),
        _CustomFieldSpec('A9_preferred_language', 'A9: Preferred Language'),
      ];
      _appendMissingFromMap(
        missing: missing,
        specs: aOptional,
        data: answers,
        allAnswers: answers,
        groupId: 'A-C',
        sectionId: aSectionId,
        sectionTitle: 'Section A: Respondent Details',
        sectionCode: 'A',
      );
    }

    // 3. Field-level checks for custom-handled sections (B1–X) when includeOptional == true
    if (includeOptional && orderedSections.isNotEmpty) {
      final sectionsWithQuestions = questions.map((q) => q.sectionId).toSet();
      final seenSectionIds = <String>{};
      for (final sec in orderedSections) {
        final secId = (sec['id'] ?? '').toString();
        final secCode = (sec['code'] ?? '').toString().trim();
        final secTitle = (sec['title'] ?? '').toString().trim();
        if (secId.isEmpty || !seenSectionIds.add(secId)) continue;

        final isCustomSkipped = skippedSectionIds.contains(secId) ||
            skippedSectionTitles.contains(secTitle) ||
            !sectionsWithQuestions.contains(secId);
        if (!isCustomSkipped) continue;

        final upperCode = secCode.toUpperCase().replaceFirst('SEC-', '');
        if (upperCode == 'A') continue; // Section A handled in steps 1 & 1b

        _collectCustomSectionMissingFields(
          missing: missing,
          code: upperCode,
          rawCode: secCode,
          sectionId: secId,
          sectionTitle: secTitle.isNotEmpty ? secTitle : 'Section $secCode',
          answers: answers,
        );
      }
    }

    // Sort all items stably in canonical A -> X section order.
    final indexed = missing.asMap().entries.toList()
      ..sort((a, b) {
        final orderCmp = _canonicalSectionOrder(a.value)
            .compareTo(_canonicalSectionOrder(b.value));
        return orderCmp != 0 ? orderCmp : a.key.compareTo(b.key);
      });
    return indexed.map((e) => e.value).toList();
  }

  static int _canonicalSectionOrder(MissingFieldItem item) {
    var code = (item.sectionCode ?? '').trim().toUpperCase().replaceFirst('SEC-', '');
    if (code == 'B') code = 'B1';
    if (code == 'Y') code = 'W';
    if (code == 'Z') code = 'X';
    if (code == 'P2') code = 'U';
    if (code.isNotEmpty) {
      for (final def in kApgCanonicalSections) {
        if (def.shortCode.toUpperCase() == code) {
          return def.order;
        }
      }
    }
    final titleLower = item.sectionTitle.toLowerCase();
    for (final def in kApgCanonicalSections) {
      if (titleLower.startsWith('${def.shortCode.toLowerCase()}:') ||
          titleLower.startsWith('section ${def.shortCode.toLowerCase()}:')) {
        return def.order;
      }
    }
    return 999;
  }

  static void _appendMissingFromMap({
    required List<MissingFieldItem> missing,
    required List<_CustomFieldSpec> specs,
    required Map<String, dynamic> data,
    required Map<String, dynamic> allAnswers,
    required String groupId,
    required String sectionId,
    required String sectionTitle,
    required String sectionCode,
  }) {
    for (final spec in specs) {
      if (spec.when != null && !spec.when!(data, allAnswers)) continue;
      final val = data[spec.key];
      final bool isFilled;
      if (spec.requireTrue) {
        isFilled = val == true;
      } else if (spec.presenceOnly) {
        isFilled = data.containsKey(spec.key) && val != null;
      } else {
        isFilled = _hasNonEmptyData(val);
      }
      if (!isFilled) {
        missing.add(
          MissingFieldItem(
            groupId: groupId,
            sectionId: sectionId,
            sectionTitle: sectionTitle,
            fieldLabel: spec.label,
            sectionCode: sectionCode.isNotEmpty ? sectionCode : null,
            isRequired: false,
          ),
        );
      }
    }
  }

  static Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  static bool _isYes(dynamic val) =>
      val != null && val.toString().trim().toLowerCase() == 'yes';

  static void _collectCustomSectionMissingFields({
    required List<MissingFieldItem> missing,
    required String code,
    required String rawCode,
    required String sectionId,
    required String sectionTitle,
    required Map<String, dynamic> answers,
  }) {
    final t = sectionTitle.toLowerCase();
    final groupId = groupKeyForSection(rawCode, sectionTitle);

    void checkMap(Map<String, dynamic> data, List<_CustomFieldSpec> specs) {
      _appendMissingFromMap(
        missing: missing,
        specs: specs,
        data: data,
        allAnswers: answers,
        groupId: groupId,
        sectionId: sectionId,
        sectionTitle: sectionTitle,
        sectionCode: rawCode,
      );
    }

    if (code == 'B' || code == 'B1' || t.contains('household profile')) {
      checkMap(answers, const [
        _CustomFieldSpec('B1_household_type', 'B1: Household Type'),
        _CustomFieldSpec('B2_head_status', 'B2: Household Head Status'),
        _CustomFieldSpec('B3_house_type', 'B3: Type of House'),
        _CustomFieldSpec('B4_religion', 'B4: Religion'),
        _CustomFieldSpec('B5_social_category', 'B5: Social Category'),
        _CustomFieldSpec('B8_members', 'B8: Household Members'),
      ]);
      return;
    }

    if (code == 'C' || code == 'C10' || t.contains('asset')) {
      final lw = _asMap(answers['C-LAND-WATER']);
      checkMap(lw, [
        const _CustomFieldSpec('C1_land_availability', 'C1: Land Availability'),
        _CustomFieldSpec(
          'C2_total_land_owned',
          'C2: Total Land Owned',
          when: (d, _) => _isYes(d['C1_land_availability']),
        ),
        _CustomFieldSpec(
          'C3_cultivated_land',
          'C3: Cultivated Land Area',
          when: (d, _) => _isYes(d['C1_land_availability']),
        ),
        _CustomFieldSpec(
          'C4_fallow_land',
          'C4: Fallow Land Area',
          when: (d, _) => _isYes(d['C1_land_availability']),
        ),
        _CustomFieldSpec(
          'C11_irrigation_sources',
          'C11: Irrigation Sources',
          when: (d, _) => _isYes(d['C1_land_availability']),
        ),
        _CustomFieldSpec(
          'C12_water_availability',
          'C12: Water Availability',
          when: (d, _) => _isYes(d['C1_land_availability']),
        ),
        _CustomFieldSpec(
          'C13_water_constraints',
          'C13: Water Constraints',
          when: (d, _) => _isYes(d['C1_land_availability']),
        ),
      ]);
      if (!_hasNonEmptyData(answers['C-ASSETS'])) {
        missing.add(
          MissingFieldItem(
            groupId: groupId,
            sectionId: sectionId,
            sectionTitle: sectionTitle,
            fieldLabel: 'C: Agricultural & Household Assets',
            sectionCode: rawCode.isNotEmpty ? rawCode : null,
            isRequired: false,
          ),
        );
      }
      return;
    }

    if (code == 'D' || t.contains('agricultural') || t.contains('cropping')) {
      checkMap(_asMap(answers['D-AGRICULTURAL-INFORMATION']), const [
        _CustomFieldSpec('D1_farming_experience', 'D1: Farming Experience'),
        _CustomFieldSpec('D2_farming_practices', 'D2: Farming Practices'),
        _CustomFieldSpec('D3_dominant_farming_system', 'D3: Dominant Farming System'),
        _CustomFieldSpec('D4_agricultural_seasons', 'D4: Agricultural Seasons'),
        _CustomFieldSpec('D4_seed_sources', 'D4: Primary Seed Sources'),
        _CustomFieldSpec('D5_seed_replacement_frequency', 'D5: Seed Replacement Frequency'),
        _CustomFieldSpec('D6_used_improved_varieties', 'D6: Used Improved Varieties'),
        _CustomFieldSpec('D7_preferred_variety_characteristics', 'D7: Preferred Variety Characteristics'),
        _CustomFieldSpec('D8_changed_cropping_pattern', 'D8: Changed Cropping Pattern'),
      ]);
      return;
    }

    if (code == 'E' || t.contains('livestock')) {
      checkMap(_asMap(answers['E-LIVESTOCK-MANAGEMENT']), const [
        _CustomFieldSpec('parasite_control_methods', 'E5: Parasite Control Methods'),
        _CustomFieldSpec('vet_service_providers', 'E6: Veterinary Service Providers'),
        _CustomFieldSpec('vaccination_regularity', 'E7: Vaccination Regularity'),
        _CustomFieldSpec('deworming_regularity', 'E7: Deworming Regularity'),
        _CustomFieldSpec('e8_mortality_status', 'E8: Livestock Mortality Status'),
        _CustomFieldSpec('feeding_practices', 'E10: Feeding Practices'),
        _CustomFieldSpec('rearing_difficulties', 'E11: Rearing Difficulties'),
        _CustomFieldSpec('breeding_methods', 'E12: Breeding Methods'),
        _CustomFieldSpec('primary_support_choice', 'E13: Primary Support Required'),
      ]);
      return;
    }

    if (code == 'F' || t.contains('climate')) {
      checkMap(_asMap(answers['F-CLIMATE-CHANGE']), [
        const _CustomFieldSpec('F1_observed_change', 'F1: Observed Climate Change'),
        _CustomFieldSpec(
          'F4_changes_observed',
          'F4: Specific Climate Changes Observed',
          when: (d, _) => _isYes(d['F1_observed_change']),
        ),
        const _CustomFieldSpec('F2_crop_loss', 'F2: Experienced Crop Loss'),
        _CustomFieldSpec(
          'F2_affected_crops',
          'F2: Affected Crops',
          when: (d, _) => _isYes(d['F2_crop_loss']),
        ),
        const _CustomFieldSpec('F5_impacts_experienced', 'F5: Climatic Impacts Experienced'),
        const _CustomFieldSpec('F7_adopted_practices', 'F7: Adopted Coping Practices'),
        _CustomFieldSpec(
          'F8_adaptation_strategies',
          'F8: Adaptation Strategies',
          when: (d, _) => _isYes(d['F7_adopted_practices']),
        ),
      ]);
      return;
    }

    if (code == 'G' || t.contains('organic')) {
      checkMap(_asMap(answers['G-ORGANIC-FARMING']), const [
        _CustomFieldSpec('G1_heard_about', 'G1: Organic Farming Awareness'),
        _CustomFieldSpec('G2_understanding', 'G2: Understanding of Organic Farming'),
        _CustomFieldSpec('G3_inputs_used', 'G3: Organic Inputs / Practices Used'),
        _CustomFieldSpec('G4_certification_aware', 'G4: Certification Awareness'),
        _CustomFieldSpec('G5_registered', 'G5: Organic Registration Status'),
      ]);
      return;
    }

    if (code == 'H' || t.contains('itk') || t.contains('indigenous')) {
      checkMap(_asMap(answers['H-ITK-SECTION']), [
        const _CustomFieldSpec('H1_aware', 'H1: Aware of ITK Practices'),
        const _CustomFieldSpec('H2_still_use', 'H2: Still Uses ITK Practices'),
        _CustomFieldSpec(
          'H3_purposes',
          'H3: Purposes of ITK Use',
          when: (d, _) => _isYes(d['H2_still_use']),
        ),
        const _CustomFieldSpec('H4_effectiveness', 'H4: Perceived Effectiveness'),
        const _CustomFieldSpec('H5_constraints', 'H5: Main Constraints'),
        const _CustomFieldSpec('H7_has_holders', 'H7: Knowledge Holders Present'),
        const _CustomFieldSpec('H8_has_docs', 'H8: Written Documentation Available'),
        const _CustomFieldSpec('H9_support_required', 'H9: Support Required'),
      ]);
      return;
    }

    if (code == 'I' || t.contains('processing')) {
      checkMap(_asMap(answers['I-PROCESSING-VALUE-ADDITION']), [
        const _CustomFieldSpec('I1_interest', 'I1: Interest in Processing / Value Addition'),
        _CustomFieldSpec(
          'I2_products',
          'I2: Target Value-Added Products',
          when: (d, _) => _isYes(d['I1_interest']),
        ),
        _CustomFieldSpec(
          'I3_facility_preference',
          'I3: Preferred Processing Facility',
          when: (d, _) => _isYes(d['I1_interest']),
        ),
        _CustomFieldSpec(
          'I4_support_required',
          'I4: Processing Support Required',
          when: (d, _) => _isYes(d['I1_interest']),
        ),
      ]);
      return;
    }

    if (code == 'J' || t.contains('income')) {
      checkMap(_asMap(answers['J-HOUSEHOLD-INCOME']), const [
        _CustomFieldSpec('total_annual_income', 'J: Total Annual Income'),
        _CustomFieldSpec('contributing_earners_count', 'J: Contributing Earners'),
        _CustomFieldSpec('main_income_source', 'J: Primary Income Source'),
        _CustomFieldSpec('peak_months', 'J: Peak Income Months'),
        _CustomFieldSpec('shortage_months', 'J: Income Shortage Months'),
        _CustomFieldSpec('coping_activities', 'J: Coping Activities'),
        _CustomFieldSpec('income_controller', 'J: Primary Income Controller'),
        _CustomFieldSpec('income_trend', 'J: 3-Year Income Trend'),
      ]);
      return;
    }

    if (code == 'K' || t.contains('seasonality') || t.contains('employment')) {
      if (!_hasAnyKey(answers, const ['employment_seasonality'], prefixes: const ['K_', 'L_'])) {
        missing.add(
          MissingFieldItem(
            groupId: groupId,
            sectionId: sectionId,
            sectionTitle: sectionTitle,
            fieldLabel: 'K: Seasonality / Employment Calendar',
            sectionCode: rawCode.isNotEmpty ? rawCode : null,
            isRequired: false,
          ),
        );
      }
      return;
    }

    if (code == 'L' || t.contains('marketing')) {
      checkMap(_asMap(answers['L-PRODUCE-MARKETING']), const [
        _CustomFieldSpec('sells_produce', 'L: Sells Farm Produce', presenceOnly: true),
        _CustomFieldSpec('nearest_market_distance', 'L: Distance to Nearest Market'),
        _CustomFieldSpec('transport_mode', 'L: Primary Mode of Transport'),
        _CustomFieldSpec('price_decider', 'L: Who Decides Selling Price'),
        _CustomFieldSpec('price_satisfaction', 'L: Satisfaction with Price'),
        _CustomFieldSpec('marketing_constraints', 'L: Major Marketing Constraints'),
        _CustomFieldSpec('input_purchase_place', 'L: Where Inputs Are Purchased'),
        _CustomFieldSpec('income_spending_place', 'L: Where Income Is Mainly Spent'),
      ]);
      return;
    }

    if (code == 'M' || t.contains('seed')) {
      checkMap(_asMap(answers['M-SEED-PRODUCTION']), [
        const _CustomFieldSpec('M1_produces_seed', 'M1: Produces / Sells Seeds'),
        _CustomFieldSpec(
          'M2_categories',
          'M2: Seed Categories Produced',
          when: (d, _) => _isYes(d['M1_produces_seed']),
        ),
        _CustomFieldSpec(
          'M2b_selling_channels',
          'M2b: Seed Selling Channels',
          when: (d, _) => _isYes(d['M1_produces_seed']),
        ),
        const _CustomFieldSpec('M3_received_training', 'M3: Received Seed Training'),
        const _CustomFieldSpec('M4_interested_training', 'M4: Interested in Seed Training'),
      ]);
      return;
    }

    if (code == 'N' || t.contains('scheme')) {
      if (!_hasAnyKey(answers, const [], prefixes: const ['O-SCHEME', 'N-SCHEME'])) {
        missing.add(
          MissingFieldItem(
            groupId: groupId,
            sectionId: sectionId,
            sectionTitle: sectionTitle,
            fieldLabel: 'N: Government Schemes & Services',
            sectionCode: rawCode.isNotEmpty ? rawCode : null,
            isRequired: false,
          ),
        );
      }
      return;
    }

    if (code == 'O' || t.contains('extension')) {
      checkMap(_asMap(answers['O-EXTENSION-SERVICES']), const [
        _CustomFieldSpec('o1_access', 'O1: Access to Extension Services'),
        _CustomFieldSpec('o2_frequency', 'O2: Extension Meeting Frequency'),
        _CustomFieldSpec('o3_training', 'O3: Attendance at Trainings'),
        _CustomFieldSpec('o4_sources', 'O4: Agricultural Information Sources'),
        _CustomFieldSpec('o5_mobile_use', 'O5: Uses Mobile / WhatsApp for Agri Info'),
        _CustomFieldSpec('o5_3_network_quality', 'O5.3: Mobile Network Quality'),
        _CustomFieldSpec('o5_4_languages', 'O5.4: Preferred Advisory Languages'),
        _CustomFieldSpec('o5_5_formats', 'O5.5: Preferred Information Formats'),
      ]);
      return;
    }

    if (code == 'P' || t.contains('financial')) {
      checkMap(_asMap(answers['P-FINANCIAL-INCLUSION']), const [
        _CustomFieldSpec('p1_bank_account', 'P1: Bank Account Available'),
        _CustomFieldSpec('p2_loan_availed', 'P2: Availed Loan in Last 3 Years'),
        _CustomFieldSpec('p3_kcc_status', 'P3: KCC Status'),
        _CustomFieldSpec('p4_insurance_types', 'P4: Insurance Coverage Types'),
        _CustomFieldSpec('p5_digital_payments', 'P5: Digital Payment Frequency'),
        _CustomFieldSpec('p6_bank_distance', 'P6: Distance to Nearest Bank'),
        _CustomFieldSpec('p7_difficulties', 'P7: Banking / Credit Difficulties'),
        _CustomFieldSpec('p10_support_required', 'P10: Financial Support Required'),
      ]);
      return;
    }

    if (code == 'Q' || t.contains('gender')) {
      checkMap(_asMap(answers['Q-GENDER-PARTICIPATION']), const [
        _CustomFieldSpec('women_market_mobility', 'Q2: Women Market Mobility'),
        _CustomFieldSpec('women_training_mobility', 'Q2: Women Training Mobility'),
        _CustomFieldSpec('productive_resources', 'Q2: Productive Resources Access'),
        _CustomFieldSpec('women_interested', 'Q3: Women Enterprise Interest'),
        _CustomFieldSpec('youth_interested', 'Q3: Youth Enterprise Interest'),
      ]);
      return;
    }

    if (code == 'R' || t.contains('expenditure')) {
      checkMap(_asMap(answers['S-HOUSEHOLD-EXPENDITURE']), const [
        _CustomFieldSpec('s01', 'R1: Household Expenditure Categories'),
        _CustomFieldSpec('s03', 'R3: Higher Expense Months'),
        _CustomFieldSpec('s04', 'R4: Difficulty Meeting Expenses'),
        _CustomFieldSpec('s05', 'R5: Managing Expense Shortfalls'),
      ]);
      return;
    }

    if (code == 'S' || t.contains('operational')) {
      checkMap(_asMap(answers['S-OPERATIONAL-GAP']), const [
        _CustomFieldSpec('s1_inputs', 'S1: Timely Access to Farm Inputs'),
        _CustomFieldSpec('s2_labour_shortage', 'S2: Peak Season Labour Shortage'),
        _CustomFieldSpec('s3_constraints', 'S3: Major Operational Constraints'),
        _CustomFieldSpec('s4_electricity', 'S4: Electricity Availability'),
        _CustomFieldSpec('s5_weather', 'S5: Timely Access to Weather Info'),
        _CustomFieldSpec('s6_affected_operations', 'S6: Affected Operations'),
        _CustomFieldSpec('s7_impacts', 'S7: Operational Constraint Impacts'),
      ]);
      return;
    }

    if (code == 'T' || t.contains('food security')) {
      checkMap(_asMap(answers['T-FOOD-SECURITY']), const [
        _CustomFieldSpec('year_round_sufficiency', 'T1: Year-Round Food Sufficiency', presenceOnly: true),
        _CustomFieldSpec('meals_per_day', 'T2: Meals Taken Per Day'),
        _CustomFieldSpec('acquisition_matrix', 'T3: Food Acquisition Sources'),
        _CustomFieldSpec('vegetable_frequency', 'T4: Vegetable Consumption Frequency'),
        _CustomFieldSpec('fruit_frequency', 'T5: Fruit Consumption Frequency'),
        _CustomFieldSpec('has_kitchen_garden', 'T6: Kitchen Garden Available', presenceOnly: true),
      ]);
      return;
    }

    if (code == 'U' || code == 'P2' || t.contains('training') || t.contains('skill')) {
      checkMap(_asMap(answers['U-TRAINING-EXTRAS']), const [
        _CustomFieldSpec('received_past_training', 'U1: Received Past Training', presenceOnly: true),
        _CustomFieldSpec('preferred_training_modes', 'U3: Preferred Training Modes'),
        _CustomFieldSpec('training_barrier', 'U4: Main Barrier to Training'),
        _CustomFieldSpec('household_willing_to_train', 'U5: Household Willing to Train'),
        _CustomFieldSpec('interested_in_startup', 'U6: Interested in Startup / Expansion'),
        _CustomFieldSpec('willing_to_invest_own_funds', 'U10: Willing to Invest Own Funds'),
      ]);
      return;
    }

    if (code == 'V' || t.contains('border')) {
      checkMap(_asMap(answers['X-BORDER-SPECIFIC-CONSTRAINTS']), [
        const _CustomFieldSpec('q1', 'V1: Border Location Affects Livelihood'),
        const _CustomFieldSpec('q2', 'V2: Agri Income Affected by Border Issues'),
        _CustomFieldSpec(
          'constraints',
          'V3: Border-Specific Constraints',
          when: (d, _) => _isYes(d['q1']) || _isYes(d['q2']),
        ),
      ]);
      return;
    }

    if (code == 'W' || code == 'Y' || t.contains('priority needs')) {
      checkMap(_asMap(answers['Y-HOUSEHOLD-PRIORITY-NEEDS']), const [
        _CustomFieldSpec('rank1', 'W1: Rank 1 Priority Need'),
        _CustomFieldSpec('rank2', 'W2: Rank 2 Priority Need'),
        _CustomFieldSpec('rank3', 'W3: Rank 3 Priority Need'),
      ]);
      return;
    }

    if (code == 'X' || code == 'Z' || t.contains('enumerator observation')) {
      checkMap(_asMap(answers['Z-ENUMERATOR-OBSERVATION']), const [
        _CustomFieldSpec('rank1', 'X1: Observed Rank 1 Need'),
        _CustomFieldSpec('rank2', 'X2: Observed Rank 2 Need'),
        _CustomFieldSpec('rank3', 'X3: Observed Rank 3 Need'),
        _CustomFieldSpec('gps_latitude', 'X4: GPS Coordinates'),
        _CustomFieldSpec('remarks', 'X5: Enumerator Remarks'),
        _CustomFieldSpec('respondent_declaration', 'X6: Respondent Declaration', requireTrue: true),
        _CustomFieldSpec('enumerator_declaration', 'X7: Enumerator Declaration', requireTrue: true),
      ]);
    }
  }

  static bool _hasNonEmptyData(dynamic val) {
    if (val == null) return false;
    if (val is bool) return val;
    if (val is num) return true;
    if (val is String) return val.trim().isNotEmpty;
    if (val is List) return val.any(_hasNonEmptyData);
    if (val is Map) {
      if (val.isEmpty) return false;
      return val.values.any(_hasNonEmptyData);
    }
    return true;
  }

  static bool _hasAnyKey(
    Map<String, dynamic> answers,
    List<String> exactKeys, {
    List<String> prefixes = const [],
  }) {
    for (final k in exactKeys) {
      if (_hasNonEmptyData(answers[k])) return true;
    }
    if (prefixes.isNotEmpty) {
      for (final entry in answers.entries) {
        if (prefixes.any((p) => entry.key.startsWith(p)) &&
            _hasNonEmptyData(entry.value)) {
          return true;
        }
      }
    }
    return false;
  }
}

class _CustomFieldSpec {
  final String key;
  final String label;
  final bool presenceOnly;
  final bool requireTrue;
  final bool Function(Map<String, dynamic> data, Map<String, dynamic> allAnswers)?
      when;

  const _CustomFieldSpec(
    this.key,
    this.label, {
    this.presenceOnly = false,
    this.requireTrue = false,
    this.when,
  });
}
