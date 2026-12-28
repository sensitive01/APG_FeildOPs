import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../services/supabase_service.dart';
import '../../services/local_database_service.dart';
import '../../services/connectivity_service.dart';
import '../../services/sync_service.dart';
import '../../theme/app_theme.dart';
import './widgets/respondent_details_section_widget.dart';
import './widgets/household_profile_section_widget.dart';
import './widgets/household_assets_section_widget.dart';
import './widgets/pest_disease_section_widget.dart';
import './widgets/employment_seasonality_section_widget.dart';
import './widgets/asset_matrix_section_widget.dart';
import './widgets/livestock_section_widget.dart';
import './widgets/cropping_pattern_section_widget.dart';
import './widgets/agricultural_information_section_widget.dart';
import './widgets/question_card_widget.dart';
import './widgets/itk_table_widget.dart';
import './widgets/scheme_matrix_section_widget.dart';
import './widgets/p2_training_needs_section_widget.dart';
import './widgets/gender_decision_making_section_widget.dart';
import './widgets/household_expenditure_section_widget.dart';
import './widgets/gender_work_distribution_section_widget.dart';
import './widgets/border_specific_constraints_section_widget.dart';
import './widgets/household_priority_needs_section_widget.dart';
import './widgets/enumerator_observation_section_widget.dart';
import './widgets/survey_nav_bar_widget.dart';
import './widgets/survey_progress_header_widget.dart';
import './utils/survey_validation_helper.dart';
import './widgets/survey_review_widget.dart';
import '../../core/constants/survey_canonical_sections.dart';
import '../../core/utils/privacy_mask_utils.dart';
import './widgets/household_income_section_widget.dart';
import './widgets/produce_marketing_section_widget.dart';
import './widgets/food_security_section_widget.dart';
import './widgets/gender_participation_section_widget.dart';
import './widgets/extension_services_section_widget.dart';
import './widgets/financial_inclusion_section_widget.dart';
import './widgets/operational_gap_section_widget.dart';
import './widgets/climate_change_section_widget.dart';
import './widgets/organic_farming_section_widget.dart';
import './widgets/itk_section_widget.dart';
import './widgets/processing_value_addition_section_widget.dart';
import './widgets/seed_production_section_widget.dart';

// --- DATA MODELS ---

enum QuestionType {
  text,
  number,
  yesNo,
  singleChoice,
  multipleChoice,
  date,
  photo,
  gps,
}

class SurveyQuestion {
  final String id;
  final String sectionId;
  final String sectionTitle;
  final String questionText;
  final QuestionType type;
  final bool isRequired;
  final List<String>? options;
  final String? hint;
  final String? questionCode;
  // Conditional logic fields (populated from DB)
  final String? conditionalOnQuestionId;
  final String? conditionalOnValue;

  /// Parallel list to [options]: stores the option_value for each option_text.
  /// Used to remap stored option_values back to option_texts on draft resume.
  final List<String>? optionValues;

  const SurveyQuestion({
    required this.id,
    required this.sectionId,
    required this.sectionTitle,
    required this.questionText,
    required this.type,
    this.isRequired = true,
    this.options,
    this.hint,
    this.questionCode,
    this.conditionalOnQuestionId,
    this.conditionalOnValue,
    this.optionValues,
  });

  factory SurveyQuestion.fromMap(Map<String, dynamic> map) {
    return SurveyQuestion(
      id: map['id'] as String,
      sectionId: map['sectionId'] as String,
      sectionTitle: map['sectionTitle'] as String,
      questionText: map['questionText'] as String,
      type: _typeFromString(map['type'] as String),
      isRequired: map['isRequired'] as bool? ?? true,
      options: (map['options'] as List?)?.cast<String>(),
      hint: map['hint'] as String?,
    );
  }

  /// Creates a SurveyQuestion from a Supabase DB row.
  /// The row must include the joined section title and answer options.
  factory SurveyQuestion.fromDbRow(Map<String, dynamic> row) {
    // Extract options from the nested survey_question_options join
    List<String>? options;
    List<String>? optionValues;
    final rawOptions = row['survey_question_options'];
    if (rawOptions is List && rawOptions.isNotEmpty) {
      // Sort by display_order and extract option_text
      final sorted =
          List<Map<String, dynamic>>.from(
            rawOptions.map((o) => Map<String, dynamic>.from(o as Map)),
          )..sort(
            (a, b) => ((a['display_order'] as int?) ?? 0).compareTo(
              (b['display_order'] as int?) ?? 0,
            ),
          );
      final active = sorted.where((o) => o['is_active'] == true).toList();
      options = active
          .map((o) => (o['option_text'] as String?) ?? '')
          .where((t) => t.isNotEmpty)
          .toList();
      optionValues = active
          .map((o) => (o['option_value'] as String?) ?? '')
          .toList();
    }

    // Extract section title from the nested survey_sections join
    final sectionRow = row['survey_sections'];
    final sectionTitle =
        (sectionRow is Map ? (sectionRow['section_title'] as String?) : null) ??
        'Survey';
    final sectionId = (row['section_id'] as String?) ?? '';

    return SurveyQuestion(
      id: (row['id'] as String?) ?? '',
      sectionId: sectionId,
      sectionTitle: sectionTitle,
      questionText: (row['question_text'] as String?) ?? '',
      type: _typeFromString((row['question_type'] as String?) ?? 'text'),
      isRequired: (row['required'] as bool?) ?? false,
      options: options,
      hint: row['help_text'] as String?,
      questionCode: row['question_code'] as String?,
      conditionalOnQuestionId: row['conditional_on_question_id'] as String?,
      conditionalOnValue: row['conditional_on_value'] as String?,
      optionValues: optionValues,
    );
  }

  static QuestionType _typeFromString(String v) {
    switch (v) {
      case 'number':
        return QuestionType.number;
      case 'yes_no':
      case 'yesNo':
        return QuestionType.yesNo;
      case 'single_choice':
      case 'singleChoice':
        return QuestionType.singleChoice;
      case 'multiple_choice':
      case 'multipleChoice':
        return QuestionType.multipleChoice;
      case 'date':
        return QuestionType.date;
      case 'photo':
        return QuestionType.photo;
      case 'gps':
        return QuestionType.gps;
      default:
        return QuestionType.text;
    }
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'sectionId': sectionId,
    'sectionTitle': sectionTitle,
    'questionText': questionText,
    'type': type.name,
    'isRequired': isRequired,
    'options': options,
    'hint': hint,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// B.1 HOUSEHOLD COMPOSITION — Virtual question builder
// ─────────────────────────────────────────────────────────────────────────────

/// Sentinel section ID used for all B.1 virtual questions.
const String _kB1SectionId = 'VIRTUAL_B1';
const String _kB1SectionTitle = 'B.1: Household Composition';

/// I-07 question UUID — rendered as a dynamic ITK table instead of a plain text input.
const String _kI07QuestionId = '93aefa43-08d1-499b-a2e6-b0ee251d6d8f';

/// The response key used to store the Section O scheme matrix in surveys.responses.
const String _kOSchemeMatrixKey = 'O-SCHEME-MATRIX';

/// O-01 question UUID (Awareness of Govt. schemes).
const String _kO01QuestionId = 'cf094f24-5672-42be-8de1-9752cc08d93c';

/// O-02 question UUID (Have you availed any scheme?).
const String _kO02QuestionId = 'd4f5d4b5-505d-4046-aacc-4ef39210da52';

/// The response key used to store the P2 training needs matrix in surveys.responses.
const String _kP2TrainingNeedsKey = 'P2-TRAINING-NEEDS';

/// The response key used to store the Section R gender/decision-making data in surveys.responses.
const String _kRGenderDecisionMakingKey = kGenderDecisionMakingKey;

/// The response key used to store the Section S household expenditure data in surveys.responses.
const String _kSHouseholdExpenditureKey = kHouseholdExpenditureKey;

/// The response key used to store the Section T gender work distribution data in surveys.responses.
const String _kTGenderWorkDistributionKey = kGenderWorkDistributionKey;

/// The response key used to store the Section X border-specific constraints data in surveys.responses.
const String _kXBorderSpecificConstraintsKey = kBorderSpecificConstraintsKey;

/// The response key used to store the Section Y household priority needs data in surveys.responses.
const String _kYHouseholdPriorityNeedsKey = kHouseholdPriorityNeedsKey;

/// The response key used to store the Section Z enumerator observation data in surveys.responses.
const String _kZEnumeratorObservationKey = kEnumeratorObservationKey;

// ─────────────────────────────────────────────────────────────────────────────
// SPECIALIZED NAVIGATION REGISTRY
// ─────────────────────────────────────────────────────────────────────────────

/// Describes a specialized screen that is inserted into the navigation sequence
/// immediately after a specific trigger question.
///
/// To add a new specialized screen, register a new [_SpecializedNavEntry] in
/// [_SurveyScreenState._specializedScreenRegistry]. No changes to [_goNext] or
/// [_goPrev] are required.
class _SpecializedNavEntry {
  /// The question ID after which this screen is inserted.
  final String triggerQuestionId;

  /// A human-readable key (also used as the responses map key).
  final String key;

  /// Returns true when this specialized screen is currently active.
  final bool Function() isActive;

  /// Activates this specialized screen.
  final void Function() activate;

  /// Deactivates this specialized screen.
  final void Function() deactivate;

  /// Advances past this specialized screen (called from _goNext while active).
  /// Should deactivate the screen and navigate to the next position.
  final void Function() onNext;

  /// Goes back from this specialized screen (called from _goPrev while active).
  /// Should deactivate the screen and navigate to the previous position.
  final void Function() onPrev;

  _SpecializedNavEntry({
    required this.triggerQuestionId,
    required this.key,
    required this.isActive,
    required this.activate,
    required this.deactivate,
    required this.onNext,
    required this.onPrev,
  });
}

// --- SCREEN ---

class SurveyScreen extends StatefulWidget {
  final String householdId;
  final String householdName;
  final String? surveyId;

  /// 'start'      – no existing survey, open blank editable questionnaire
  /// 'edit'       – existing draft, resume with saved answers (editable)
  /// 'correction' – correction_required, load saved answers, allow edit+resubmit
  /// 'submitted'  – submitted/under_review, show answers read-only (awaiting review)
  /// 'view'       – approved, show answers read-only
  final String surveyMode;

  /// When true, this survey is opened by a HOUSEHOLD user for read-only viewing.
  /// Hides all Field Agent-specific status chips and controls in the app bar.
  final bool isHouseholdView;

  /// Longitudinal survey round: 'baseline' | 'mid_term' | 'end_line'
  final String surveyRound;

  /// Optional reference to the prior approved survey when conducting a re-survey.
  final String? parentSurveyId;

  final String? initialState;
  final String? initialDistrict;
  final String? initialBlock;

  const SurveyScreen({
    super.key,
    required this.householdId,
    required this.householdName,
    this.surveyId,
    this.surveyMode = 'start',
    this.isHouseholdView = false,
    this.surveyRound = 'baseline',
    this.parentSurveyId,
    this.initialState,
    this.initialDistrict,
    this.initialBlock,
  });

  static SurveyScreen create({
    required String householdId,
    required String householdName,
    String? surveyId,
    String surveyMode = 'start',
    bool isHouseholdView = false,
    String surveyRound = 'baseline',
    String? parentSurveyId,
  }) {
    return SurveyScreen(
      householdId: householdId,
      householdName: householdName,
      surveyId: surveyId,
      surveyMode: surveyMode,
      isHouseholdView: isHouseholdView,
      surveyRound: surveyRound,
      parentSurveyId: parentSurveyId,
    );
  }

  @override
  State<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends State<SurveyScreen> {
  /// The full ordered question list including injected B.1 virtual questions.
  late List<SurveyQuestion> _questions;

  /// DB-loaded questions (without B.1 virtual questions).
  /// Used as the stable base when rebuilding B.1 on family-size changes.
  List<SurveyQuestion> _dbQuestions = [];

  final Map<String, dynamic> _answers = {};
  int _currentQuestionIndex = 0;
  bool _isReviewMode = false;
  bool _isReviewConfirmed = false;
  bool _isSubmitting = false;
  bool _isLoadingAnswers = false;
  bool _exitedViaAppBar = false;
  bool _isSavingDraft = false;
  // Dynamic question loading state
  bool _isLoadingQuestions = true;
  String? _questionLoadError;

  /// Ordered sections from survey_sections (display_order ascending).
  /// Each entry: { 'id': String, 'title': String, 'code': String, 'displayOrder': int }
  List<Map<String, dynamic>> _orderedSections = [];

  /// True when the questionnaire is showing Section E (PestDiseaseSectionWidget)
  /// between section D's last question and section G's first question.
  bool _isPestSectionMode = false;

  /// True when the questionnaire is showing Section F (LivestockPestDiseaseSectionWidget).
  /// Completely independent of _isPestSectionMode — Section E is never affected.
  bool _isFSectionMode = false;

  /// True when the questionnaire is showing Section C (Asset Matrix)
  /// as a single structured matrix screen.
  bool _isAssetMatrixMode = false;

  /// Sub-page index for Section C (0: Land, 1: Water, 2: Assets, 3: Livestock).
  int _cSectionPageIndex = 0;

  /// True when the questionnaire is showing C-10 (Livestock / Enterprises owned)
  /// as a single structured screen, immediately after the Asset Matrix.
  bool _isLivestockSectionMode = false;

  /// True when the questionnaire is showing Section D Q9 (Cropping Pattern)
  /// as a single structured screen, after the last D question.
  bool _isCroppingPatternMode = false;

  /// True when the questionnaire is showing Section K (Household Income Distribution)
  /// as a single grouped screen with all active K numeric questions.
  bool _isKSectionMode = false;

  /// True when the questionnaire is showing Section L (Employment Seasonality)
  /// as a single structured matrix screen.
  bool _isLSectionMode = false;

  /// True when the questionnaire is showing Section O (Government Schemes)
  /// scheme matrix as a single structured screen, after O-01 and O-02.
  bool _isOSectionMode = false;

  /// True when the questionnaire is showing Section P (Extension Services)
  /// P2 training needs matrix as a single structured screen.
  bool _isPSectionMode = false;

  /// True when the questionnaire is showing Section Q (Gender, Women & Youth)
  /// as a standalone specialized mode (when SEC-Q has 0 rows in _questions).
  bool _isQSectionModeFlag = false;

  /// True when the questionnaire is showing Section R (Gender & Decision Making)
  /// as a single structured screen.
  bool _isRSectionMode = false;

  /// True when the questionnaire is showing Section S (Major Household Expenditure)
  /// as a single structured screen.
  bool _isSSectionMode = false;

  /// True when the questionnaire is showing Section T (Gender Work Distribution)
  /// as a single structured screen.
  bool _isTSectionMode = false;

  /// True when the questionnaire is showing Section X (Border-Specific Constraints)
  /// as a single structured screen.
  bool _isXSectionMode = false;

  /// True when the questionnaire is showing Section Y (Household Priority Needs)
  /// as a single structured screen.
  bool _isYSectionMode = false;

  /// True when the questionnaire is showing Section Z (Enumerator Observation)
  /// as a single structured screen.
  bool _isZSectionMode = false;

  /// GlobalKey for the Section L widget so we can call saveData() on draft save.
  final GlobalKey<EmploymentSeasonalitySectionWidgetState> _lSectionKey =
      GlobalKey<EmploymentSeasonalitySectionWidgetState>();

  /// GlobalKey for the Asset Matrix widget so we can call saveData() on draft save.
  final GlobalKey<AssetMatrixSectionWidgetState> _assetMatrixKey =
      GlobalKey<AssetMatrixSectionWidgetState>();

  /// GlobalKey for the C-10 Livestock widget so we can call saveData() on draft save.
  final GlobalKey<LivestockSectionWidgetState> _livestockSectionKey =
      GlobalKey<LivestockSectionWidgetState>();

  /// GlobalKey for the Q9 Cropping Pattern widget so we can call saveData() on draft save.
  final GlobalKey<CroppingPatternSectionWidgetState> _croppingPatternKey =
      GlobalKey<CroppingPatternSectionWidgetState>();

  /// GlobalKey for Section A (Respondent Details) widget so we can call saveData() / validateAndSave().
  final GlobalKey<RespondentDetailsSectionWidgetState> _respondentDetailsKey =
      GlobalKey<RespondentDetailsSectionWidgetState>();

  /// GlobalKey for Section B (Household Profile) widget so we can call saveData() / validateAndSave().
  final GlobalKey<HouseholdProfileSectionWidgetState> _householdProfileKey =
      GlobalKey<HouseholdProfileSectionWidgetState>();

  /// GlobalKey for Section C (Household Assets / Land / Livestock) widget.
  final GlobalKey<HouseholdAssetsSectionWidgetState> _householdAssetsKey =
      GlobalKey<HouseholdAssetsSectionWidgetState>();

  /// GlobalKey for Section D (Agricultural Information) widget.
  final GlobalKey<AgriculturalInformationSectionWidgetState>
  _agriculturalInfoKey = GlobalKey<AgriculturalInformationSectionWidgetState>();

  /// Sub-page index for Section D (0: Practices & Seeds, 1: Cropping Matrix & Crop Details).
  int _dSectionPageIndex = 0;

  /// Sub-page index for Section E (0: Inventory E1–E2, 1: Health & Mgmt E3–E13).
  int _eSectionPageIndex = 0;

  /// GlobalKey and sub-page index for Section Q (0: Q1, 1: Q2, 2: Q3).
  final GlobalKey<GenderParticipationSectionWidgetState>
  _genderParticipationKey = GlobalKey<GenderParticipationSectionWidgetState>();
  int _qSectionPageIndex = 0;

  /// GlobalKey for Section F (Climate Change) widget.
  final GlobalKey<ClimateChangeSectionWidgetState> _climateChangeKey =
      GlobalKey<ClimateChangeSectionWidgetState>();

  /// GlobalKey for Section G (Organic & Natural Farming) widget.
  final GlobalKey<OrganicFarmingSectionWidgetState> _organicFarmingKey =
      GlobalKey<OrganicFarmingSectionWidgetState>();

  /// GlobalKey for Section H (Indigenous Technical Knowledge) widget.
  final GlobalKey<ItkSectionWidgetState> _itkSectionKey =
      GlobalKey<ItkSectionWidgetState>();

  /// GlobalKey for Section I (Processing & Value Addition) widget.
  final GlobalKey<ProcessingValueAdditionSectionWidgetState>
  _processingSectionKey =
      GlobalKey<ProcessingValueAdditionSectionWidgetState>();

  /// GlobalKey for Section M (Seed Production) widget.
  final GlobalKey<SeedProductionSectionWidgetState> _seedProductionKey =
      GlobalKey<SeedProductionSectionWidgetState>();

  /// Scroll controller shared by the active survey body SingleChildScrollView.
  final ScrollController _bodyScrollController = ScrollController();

  /// Live sync state shown in the survey AppBar: Pending | Synchronised | Failed.
  String _syncStatus = 'Synchronised';

  Future<void> _refreshSyncStatus() async {
    if (!LocalDatabaseService.instance.isAvailable) {
      if (mounted) {
        setState(() {
          _syncStatus = ConnectivityService.instance.isOnline
              ? 'Synchronised'
              : 'Pending';
        });
      }
      return;
    }
    try {
      final ops = await LocalDatabaseService.instance
          .getPendingSyncOperations();
      final surveyId = _currentSurveyId;
      final relevant = surveyId == null || surveyId.isEmpty
          ? ops
          : ops.where((op) {
              final payload = (op['payload_json'] ?? '').toString();
              return payload.contains(surveyId);
            }).toList();
      String next = 'Synchronised';
      if (relevant.isNotEmpty) {
        final hasFailure = relevant.any(
          (op) =>
              ((op['retry_count'] as int?) ?? 0) > 0 &&
              (op['last_error']?.toString().isNotEmpty ?? false),
        );
        next = hasFailure ? 'Failed' : 'Pending';
      } else if (!ConnectivityService.instance.isOnline) {
        next = 'Pending';
      }
      if (mounted && _syncStatus != next) {
        setState(() => _syncStatus = next);
      }
    } catch (_) {}
  }

  /// Tracks the survey UUID for the current session.
  /// Initialised from widget.surveyId; updated after a new draft is created.
  String? _currentSurveyId;

  /// True when the field agent cannot edit answers (view / submitted modes).
  bool get _isReadOnly =>
      widget.surveyMode == 'view' || widget.surveyMode == 'submitted';

  /// True when this is a correction workflow (load answers, allow edit+resubmit).
  bool get _isCorrectionMode => widget.surveyMode == 'correction';

  /// Label shown in the app-bar subtitle.
  String get _modeLabel {
    switch (widget.surveyMode) {
      case 'view':
        return 'Approved Survey';
      case 'submitted':
        return 'Awaiting Review';
      case 'correction':
        return 'Correction Required';
      case 'edit':
        return 'Resume Draft';
      case 'resurvey':
        if (widget.surveyRound == 'mid_term') return 'Mid-term Re-Survey';
        if (widget.surveyRound == 'end_line') return 'End-line Re-Survey';
        return 'Re-Survey';
      default:
        return 'Socio-Economics Baseline Survey';
    }
  }

  // ── B.1 Household Composition helpers ─────────────────────────────────────

  /// Returns the question whose code is Q-BASIC-01 (family size question).
  SurveyQuestion? get _familySizeQuestion {
    for (final q in _dbQuestions) {
      if (q.questionCode == 'Q-BASIC-01') return q;
    }
    return null;
  }

  /// Returns the current family size from the answers map.
  /// Returns 0 if not answered or invalid.
  int get _currentFamilySize {
    final fsq = _familySizeQuestion;
    if (fsq == null) return 0;
    final ans = _answers[fsq.id];
    if (ans == null) return 0;
    final parsed = int.tryParse(ans.toString().trim());
    if (parsed == null || parsed <= 0) return 0;
    return parsed;
  }

  /// Rebuilds _questions by injecting B.1 virtual questions between
  /// Q-BASIC-01 and Q-B-OCC-01 based on the current family size answer.
  ///
  /// Preserves _currentQuestionIndex as best as possible.
  void _rebuildQuestionsWithB1({bool preserveIndex = true}) {
    final hasCurrent =
        preserveIndex &&
        _questions.isNotEmpty &&
        _currentQuestionIndex >= 0 &&
        _currentQuestionIndex < _questions.length;
    final currentId = hasCurrent ? _questions[_currentQuestionIndex].id : null;
    final currentSectionId = hasCurrent
        ? _questions[_currentQuestionIndex].sectionId
        : null;

    void restoreQuestionIndex() {
      if (!preserveIndex || _questions.isEmpty) {
        if (_currentQuestionIndex < 0) _currentQuestionIndex = 0;
        return;
      }
      if (currentId != null) {
        final newIdx = _questions.indexWhere((q) => q.id == currentId);
        if (newIdx >= 0) {
          _currentQuestionIndex = newIdx;
          return;
        }
      }
      if (currentSectionId != null) {
        final secIdx = _questions.indexWhere(
          (q) => q.sectionId == currentSectionId,
        );
        if (secIdx >= 0) {
          _currentQuestionIndex = secIdx;
          return;
        }
      }
      if (_currentQuestionIndex >= _questions.length) {
        _currentQuestionIndex = _questions.length - 1;
      }
      if (_currentQuestionIndex < 0) _currentQuestionIndex = 0;
    }

    // When Section B1 is rendered via the dedicated HouseholdProfileSectionWidget,
    // do not inject legacy VIRTUAL_B1 questions into _questions (prevents B1 from
    // appearing mid-survey if Q-BASIC-01 resides in a later DB section).
    if (_hasBSection) {
      _questions = List<SurveyQuestion>.from(_dbQuestions);
      restoreQuestionIndex();
      return;
    }

    final familySize = _currentFamilySize;
    final b1Questions = _buildB1VirtualQuestions(familySize);

    // Find insertion point: after Q-BASIC-01 in _dbQuestions
    int insertAfterIdx = -1;
    for (int i = 0; i < _dbQuestions.length; i++) {
      if (_dbQuestions[i].questionCode == 'Q-BASIC-01') {
        insertAfterIdx = i;
        break;
      }
    }

    final newQuestions = <SurveyQuestion>[];
    if (insertAfterIdx < 0) {
      // Q-BASIC-01 not found — just use DB questions as-is
      newQuestions.addAll(_dbQuestions);
    } else {
      newQuestions.addAll(_dbQuestions.sublist(0, insertAfterIdx + 1));
      newQuestions.addAll(b1Questions);
      newQuestions.addAll(_dbQuestions.sublist(insertAfterIdx + 1));
    }

    _questions = newQuestions;
    restoreQuestionIndex();
  }

  // ── B.1 virtual section helpers ────────────────────────────────────────────

  // ── Existing section helpers ───────────────────────────────────────────────

  /// Returns true when Section E (section_code == 'E') exists in the active
  /// sections list AND a valid survey ID is available (so records can be saved).
  bool get _hasPestSection =>
      _currentSurveyId != null &&
      _orderedSections.any((s) {
        final c = s['code'] as String;
        return c == 'E' || c == 'SEC-E';
      });

  /// The display_order of Section E, or -1 if not found.
  int get _pestSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = s['code'] as String;
      if (c == 'E' || c == 'SEC-E') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Returns the section_id of the last section whose display_order is strictly
  /// less than Section E's display_order (i.e. the section just before E).
  String? get _sectionBeforePest {
    final pestOrder = _pestSectionDisplayOrder;
    if (pestOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < pestOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Returns the section_id of the first section whose display_order is strictly
  /// greater than Section E's display_order (i.e. the section just after E).
  String? get _sectionAfterPest {
    final pestOrder = _pestSectionDisplayOrder;
    if (pestOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > pestOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section F (Livestock) helpers ─────────────────────────────────────────

  /// Returns true when Section F (section_code == 'SEC-F') exists and a
  /// valid survey ID is available. Does not affect Section E logic.
  bool get _hasFSection =>
      _currentSurveyId != null &&
      _orderedSections.any((s) {
        final c = s['code'] as String;
        return c == 'F' || c == 'SEC-F';
      });

  int get _fSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = s['code'] as String;
      if (c == 'F' || c == 'SEC-F') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// The section_id of Section F, or null if not found.
  String? get _fSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'F' || c == 'SEC-F') return s['id'] as String?;
    }
    return null;
  }

  /// Section immediately before SEC-F (by display_order).
  String? get _sectionBeforeF {
    final fOrder = _fSectionDisplayOrder;
    if (fOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < fOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Section immediately after SEC-F (by display_order).
  String? get _sectionAfterF {
    final fOrder = _fSectionDisplayOrder;
    if (fOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > fOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section J (Household Income Distribution) helpers ─────────────────────

  /// Returns true when Section J / Income section exists in the active sections.
  bool get _hasKSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'J' ||
        c == 'SEC-J' ||
        c == 'K' ||
        c == 'SEC-K' ||
        t.contains('income');
  });

  /// The section_id of Section J / Income section, or null if not found.
  String? get _kSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'J' ||
          c == 'SEC-J' ||
          (c == 'K' && t.contains('income')) ||
          t.contains('income distribution')) {
        return s['id'] as String?;
      }
    }
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'K' || c == 'SEC-K') return s['id'] as String?;
    }
    return null;
  }

  /// The display_order of Section J / Income section, or -1 if not found.
  int get _kSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'J' ||
          c == 'SEC-J' ||
          (c == 'K' && t.contains('income')) ||
          t.contains('income distribution')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'K' || c == 'SEC-K') return (s['displayOrder'] as int? ?? -1);
    }
    return -1;
  }

  /// Section immediately after Section J / Income (by display_order).
  String? get _sectionAfterK {
    final kOrder = _kSectionDisplayOrder;
    if (kOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > kOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section K (Employment Seasonality) helpers ────────────────────────────

  /// Returns true when Section K / Seasonality exists in the active sections.
  bool get _hasLSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'K' ||
        c == 'SEC-K' ||
        c == 'L' ||
        c == 'SEC-L' ||
        t.contains('seasonality') ||
        t.contains('calendar');
  });

  /// The section_id of Section K / Seasonality, or null if not found.
  String? get _lSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'K' ||
          c == 'SEC-K' ||
          (c == 'L' && t.contains('seasonality')) ||
          t.contains('seasonality') ||
          t.contains('calendar')) {
        return s['id'] as String?;
      }
    }
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'L' || c == 'SEC-L') return s['id'] as String?;
    }
    return null;
  }

  /// The display_order of Section K / Seasonality, or -1 if not found.
  int get _lSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'K' ||
          c == 'SEC-K' ||
          (c == 'L' && t.contains('seasonality')) ||
          t.contains('seasonality') ||
          t.contains('calendar')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'L' || c == 'SEC-L') return (s['displayOrder'] as int? ?? -1);
    }
    return -1;
  }

  /// Section immediately after Section L (by display_order).
  String? get _sectionAfterL {
    final lOrder = _lSectionDisplayOrder;
    if (lOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > lOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section A (Respondent Details) helpers ───────────────────────────────

  /// Returns true when Section A (section_code == 'SEC-A' or 'A') exists.
  bool get _hasASection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    return c == 'A' || c == 'SEC-A' || c.startsWith('A-');
  });

  /// The section_id of Section A, or null if not found.
  String? get _aSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'A' || c == 'SEC-A' || c.startsWith('A-')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section A, or -1 if not found.
  int get _aSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'A' || c == 'SEC-A' || c.startsWith('A-')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section A (by display_order).
  String? get _sectionAfterA {
    final aOrder = _aSectionDisplayOrder;
    if (aOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > aOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// True when any standalone/specialized section mode is active.
  /// Prevents questionnaire question-based section getters (A, B, C, D) from falsely intercepting.
  bool get _isAnySpecializedModeActive =>
      _isLivestockSectionMode ||
      _isPestSectionMode ||
      _isFSectionMode ||
      _isKSectionMode ||
      _isLSectionMode ||
      _isOSectionMode ||
      _isPSectionMode ||
      _isQSectionModeFlag ||
      _isRSectionMode ||
      _isSSectionMode ||
      _isTSectionMode ||
      _isXSectionMode ||
      _isYSectionMode ||
      _isZSectionMode;

  /// True when the questionnaire is showing Section A (Respondent Details)
  /// as a consolidated single page.
  bool get _isASectionMode {
    if (_isReviewMode || _isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final aId = _aSectionId;
    if (aId == null) return false;
    return _currentSectionId == aId;
  }

  // ── Section B (Household Profile) helpers ─────────────────────────────────

  /// Returns true when Section B exists in active sections.
  bool get _hasBSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    return c == 'B' ||
        c == 'SEC-B' ||
        c.startsWith('B-') ||
        c == 'B1' ||
        c == 'SEC-B1';
  });

  /// The section_id of Section B, or null if not found.
  String? get _bSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'B' ||
          c == 'SEC-B' ||
          c.startsWith('B-') ||
          c == 'B1' ||
          c == 'SEC-B1') {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section B, or -1 if not found.
  int get _bSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'B' ||
          c == 'SEC-B' ||
          c.startsWith('B-') ||
          c == 'B1' ||
          c == 'SEC-B1') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section B (by display_order).
  String? get _sectionAfterB {
    final bOrder = _bSectionDisplayOrder;
    if (bOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > bOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// True when the questionnaire is showing Section B (Household Profile)
  /// as a consolidated single page.
  bool get _isBSectionMode {
    if (_isReviewMode || _isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final bId = _bSectionId;
    if (bId == null) return false;
    return _currentSectionId == bId;
  }

  /// Returns true when Section C exists in the active sections.
  bool get _hasCSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    return c == 'C' ||
        c == 'SEC-C' ||
        c.startsWith('C-') ||
        c == 'C10' ||
        c == 'SEC-C10';
  });

  /// The section_id of Section C, or null if not found.
  String? get _cSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'C' ||
          c == 'SEC-C' ||
          c.startsWith('C-') ||
          c == 'C10' ||
          c == 'SEC-C10') {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section C, or -1 if not found.
  int get _cSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'C' ||
          c == 'SEC-C' ||
          c.startsWith('C-') ||
          c == 'C10' ||
          c == 'SEC-C10') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section C (by display_order).
  String? get _sectionAfterC {
    final cOrder = _cSectionDisplayOrder;
    if (cOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > cOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// True when the questionnaire is showing Section C (Household Assets / Land / Livestock)
  /// as a consolidated 4-page structured experience.
  bool get _isCSectionMode {
    if (_isReviewMode || _isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final cId = _cSectionId;
    if (cId == null) return false;
    return _currentSectionId == cId;
  }

  /// Returns true when Section D exists in the active sections.
  bool get _hasDSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    return c == 'D' || c == 'SEC-D' || c.startsWith('D-');
  });

  /// True when the questionnaire is showing Section D (Agricultural Information)
  /// as a unified 2-page experience (Practices/Seeds & Cropping Pattern/Repeatable Crops).
  bool get _isDSectionMode {
    if (_isReviewMode ||
        _isAnySpecializedModeActive ||
        _isLivestockSectionMode) {
      return false;
    }
    if (_questions.isEmpty) return false;
    final dId = _dSectionId;
    if (dId == null) return false;
    return _currentSectionId == dId;
  }

  /// True when the questionnaire is showing Section F (Climate Change).
  bool get _isClimateSectionMode {
    if (_isReviewMode ||
        _isAnySpecializedModeActive ||
        _isLivestockSectionMode) {
      return false;
    }
    if (_questions.isEmpty) return false;
    final fId = _fSectionId;
    if (fId == null) return false;
    return _currentSectionId == fId;
  }

  String? get _gSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'G' || c == 'SEC-G') return s['id'] as String?;
    }
    return null;
  }

  int get _gSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'G' || c == 'SEC-G') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// True when the questionnaire is showing Section G (Organic & Natural Farming).
  bool get _isOrganicSectionMode {
    if (_isReviewMode ||
        _isAnySpecializedModeActive ||
        _isLivestockSectionMode) {
      return false;
    }
    if (_questions.isEmpty) return false;
    final gId = _gSectionId;
    if (gId == null) return false;
    return _currentSectionId == gId;
  }

  String? get _hSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'H' || c == 'SEC-H') return s['id'] as String?;
    }
    return null;
  }

  int get _hSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'H' || c == 'SEC-H') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// True when the questionnaire is showing Section H (ITK).
  bool get _isItkSectionMode {
    if (_isReviewMode ||
        _isAnySpecializedModeActive ||
        _isLivestockSectionMode) {
      return false;
    }
    if (_questions.isEmpty) return false;
    final hId = _hSectionId;
    if (hId == null) return false;
    return _currentSectionId == hId;
  }

  String? get _iSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'I' || c == 'SEC-I') return s['id'] as String?;
    }
    return null;
  }

  int get _iSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'I' || c == 'SEC-I') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// True when the questionnaire is showing Section I (Processing & Value Addition).
  bool get _isProcessingSectionMode {
    if (_isReviewMode ||
        _isAnySpecializedModeActive ||
        _isLivestockSectionMode) {
      return false;
    }
    if (_questions.isEmpty) return false;
    final iId = _iSectionId;
    if (iId == null) return false;
    return _currentSectionId == iId;
  }

  // ── Section M (Seed Production) helpers ───────────────────────────────────

  String? get _mSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'M' || c == 'SEC-M' || t.contains('seed production')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  int get _mSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'M' || c == 'SEC-M' || t.contains('seed production')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// True when the questionnaire is showing Section M (Seed Production).
  bool get _isSeedProductionSectionMode {
    if (_isReviewMode ||
        _isAnySpecializedModeActive ||
        _isLivestockSectionMode) {
      return false;
    }
    if (_questions.isEmpty) return false;
    final mId = _mSectionId;
    if (mId == null) return false;
    return _currentSectionId == mId;
  }

  // ── Section L (Marketing of Farm Produce) helpers ─────────────────────────

  /// The section_id of Section L (Marketing of Farm Produce), or null if not found.
  String? get _marketingSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if ((c == 'L' || c == 'SEC-L') &&
          (t.contains('marketing') ||
              t.contains('produce') ||
              t.contains('farm produce'))) {
        return s['id'] as String?;
      }
    }
    for (final s in _orderedSections) {
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (t.contains('marketing') || t.contains('farm produce')) {
        return s['id'] as String?;
      }
    }
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if ((c == 'L' || c == 'SEC-L') &&
          !t.contains('seasonality') &&
          !t.contains('calendar')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section L, or -1 if not found.
  int get _marketingSectionDisplayOrder {
    final mId = _marketingSectionId;
    if (mId == null) return -1;
    final sec = _orderedSections.firstWhere(
      (s) => s['id'] == mId,
      orElse: () => {'displayOrder': -1},
    );
    return sec['displayOrder'] as int? ?? -1;
  }

  /// Helper to get the display order of any section by its ID.
  int _sectionDisplayOrder(String? secId) {
    if (secId == null) return -1;
    if (secId == _kB1SectionId) {
      return _sectionDisplayOrder(_bSectionId);
    }
    final sec = _orderedSections.firstWhere(
      (s) => s['id'] == secId,
      orElse: () => {'displayOrder': -1},
    );
    return sec['displayOrder'] as int? ?? -1;
  }

  /// True when the questionnaire is showing Section L (Marketing of Farm Produce)
  /// as a structured produce marketing experience.
  bool get _isMarketingSectionMode {
    if (_isReviewMode || _isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final mId = _marketingSectionId;
    if (mId == null) return false;
    return _currentSectionId == mId;
  }

  // ── Section O (Government Schemes) helpers ────────────────────────────────

  /// Returns true when Section O (section_code == 'SEC-O' or 'O') exists.
  bool get _hasOSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'N' ||
        c == 'SEC-N' ||
        c == 'O' ||
        c == 'SEC-O' ||
        t.contains('scheme');
  });

  /// The section_id of Section N / O (Government Schemes), or null if not found.
  String? get _oSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'N' ||
          c == 'SEC-N' ||
          (c == 'O' && t.contains('scheme')) ||
          t.contains('schemes & services')) {
        return s['id'] as String?;
      }
    }
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'O' || c == 'SEC-O') return s['id'] as String?;
    }
    return null;
  }

  /// True when the questionnaire is showing Section N (Government Schemes &
  /// Services) as a single consolidated page (N-01, N-02, and the Scheme Matrix).
  bool get _isNSchemeSectionMode =>
      _isOSectionMode ||
      (!_isReviewMode &&
          !_isAnySpecializedModeActive &&
          _questions.isNotEmpty &&
          _oSectionId != null &&
          _currentSectionId == _oSectionId);

  /// The display_order of Section N / O (Government Schemes), or -1 if not found.
  int get _oSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'N' ||
          c == 'SEC-N' ||
          (c == 'O' && t.contains('scheme')) ||
          t.contains('schemes & services')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'O' || c == 'SEC-O') return (s['displayOrder'] as int? ?? -1);
    }
    return -1;
  }

  /// Section immediately after Section O (by display_order).
  String? get _sectionAfterO {
    final oOrder = _oSectionDisplayOrder;
    if (oOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > oOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section U (Skill-Based Need Assessment & Training) helpers ─────────────

  /// Returns true when Section U / Training Needs exists.
  bool get _hasPSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'U' ||
        c == 'SEC-U' ||
        c == 'P2' ||
        c == 'SEC-P2' ||
        t.contains('training') ||
        t.contains('skill');
  });

  /// The section_id of Section U / Training Needs, or null if not found.
  String? get _pSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'U' ||
          c == 'SEC-U' ||
          c == 'P2' ||
          c == 'SEC-P2' ||
          t.contains('training') ||
          t.contains('skill')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section U / Training Needs, or -1 if not found.
  int get _pSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'U' ||
          c == 'SEC-U' ||
          c == 'P2' ||
          c == 'SEC-P2' ||
          t.contains('training') ||
          t.contains('skill')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section P (by display_order).
  String? get _sectionAfterP {
    final pOrder = _pSectionDisplayOrder;
    if (pOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > pOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section Q (Gender, Women & Youth Participation) helpers ───────────────

  /// The section_id of Section Q, or null if not found.
  String? get _qSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'Q' ||
          c == 'SEC-Q' ||
          t.contains('gender') ||
          t.contains('women & youth')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section Q, or -1 if not found.
  int get _qSectionDisplayOrder => _sectionDisplayOrder(_qSectionId);

  /// True when the questionnaire is showing Section Q (Gender, Women & Youth).
  bool get _isQSectionMode {
    if (_isReviewMode) return false;
    if (_isQSectionModeFlag) return true;
    if (_isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final qId = _qSectionId;
    if (qId == null) return false;
    return _currentSectionId == qId;
  }

  /// Section O (Access to Extension Services & Digital Connectivity) ID.
  String? get _extSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if ((c == 'O' || c == 'SEC-O') && !t.contains('scheme')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  int get _extSectionDisplayOrder => _sectionDisplayOrder(_extSectionId);

  bool get _isExtSectionMode {
    if (_isReviewMode || _isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final extId = _extSectionId;
    if (extId == null) return false;
    return _currentSectionId == extId;
  }

  /// Section P (Financial Inclusion / Access) ID.
  String? get _finSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if ((c == 'P' || c == 'SEC-P') &&
          !t.contains('training') &&
          !t.contains('skill')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  int get _finSectionDisplayOrder => _sectionDisplayOrder(_finSectionId);

  bool get _isFinSectionMode {
    if (_isReviewMode || _isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final finId = _finSectionId;
    if (finId == null) return false;
    return _currentSectionId == finId;
  }

  /// Section S (Operational Gap) ID.
  String? get _opGapSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if ((c == 'S' || c == 'SEC-S') && !t.contains('expenditure')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  int get _opGapSectionDisplayOrder => _sectionDisplayOrder(_opGapSectionId);

  bool get _isOpGapSectionMode {
    if (_isReviewMode || _isAnySpecializedModeActive) return false;
    if (_questions.isEmpty) return false;
    final opId = _opGapSectionId;
    if (opId == null) return false;
    return _currentSectionId == opId;
  }

  // ── Section R (Major Household Expenditure) helpers ───────────────────────

  /// Returns true when Section R (Expenditure) exists.
  bool get _hasRSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'R' || c == 'SEC-R' || t.contains('expenditure');
  });

  /// The section_id of Section R, or null if not found.
  String? get _rSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'R' || c == 'SEC-R' || t.contains('expenditure')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section R, or -1 if not found.
  int get _rSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'R' || c == 'SEC-R' || t.contains('expenditure')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section R (by display_order).
  String? get _sectionAfterR {
    final rOrder = _rSectionDisplayOrder;
    if (rOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > rOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Section immediately before Section R (by display_order).
  String? get _sectionBeforeR {
    final rOrder = _rSectionDisplayOrder;
    if (rOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < rOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section S (Legacy Household Expenditure fallback only) ────────────────

  /// Returns true only for legacy templates where S is Household Expenditure.
  /// In canonical 24-section schema, S is Operational Gap (DB questions) and R is Expenditure.
  bool get _hasSSSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return (c == 'S' || c == 'SEC-S') && t.contains('expenditure');
  });

  /// The section_id of legacy Section S Expenditure, or null.
  String? get _sSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if ((c == 'S' || c == 'SEC-S') && t.contains('expenditure')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of legacy Section S Expenditure, or -1.
  int get _sSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if ((c == 'S' || c == 'SEC-S') && t.contains('expenditure')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section S (by display_order).
  String? get _sectionAfterS {
    final sOrder = _sSectionDisplayOrder;
    if (sOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > sOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Section immediately before Section S (by display_order).
  String? get _sectionBeforeS {
    final sOrder = _sSectionDisplayOrder;
    if (sOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < sOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section T (Gender Work Distribution) helpers ──────────────────────────

  /// Returns true when Section T (section_code == 'T' or 'SEC-T') exists.
  bool get _hasTSection => _orderedSections.any((s) {
    final c = s['code'] as String;
    return c == 'T' || c == 'SEC-T';
  });

  /// The section_id of Section T, or null if not found.
  String? get _tSectionId {
    for (final s in _orderedSections) {
      final c = s['code'] as String;
      if (c == 'T' || c == 'SEC-T') return s['id'] as String?;
    }
    return null;
  }

  /// The display_order of Section T, or -1 if not found.
  int get _tSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = s['code'] as String;
      if (c == 'T' || c == 'SEC-T') return (s['displayOrder'] as int? ?? -1);
    }
    return -1;
  }

  /// Section immediately after Section T (by display_order).
  String? get _sectionAfterT {
    final tOrder = _tSectionDisplayOrder;
    if (tOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > tOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Section immediately before Section T (by display_order).
  String? get _sectionBeforeT {
    final tOrder = _tSectionDisplayOrder;
    if (tOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < tOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section V (Border-Specific Constraints) helpers ───────────────────────

  /// Returns true when Section V (Border-Specific Constraints) exists.
  bool get _hasXSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'V' || c == 'SEC-V' || t.contains('border');
  });

  /// The section_id of Section V (Border-Specific Constraints), or null if not found.
  String? get _xSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'V' || c == 'SEC-V' || t.contains('border')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section V (Border-Specific Constraints), or -1 if not found.
  int get _xSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'V' || c == 'SEC-V' || t.contains('border')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section X (by display_order).
  String? get _sectionAfterX {
    final xOrder = _xSectionDisplayOrder;
    if (xOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > xOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Section immediately before Section X (by display_order).
  String? get _sectionBeforeX {
    final xOrder = _xSectionDisplayOrder;
    if (xOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < xOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section W (Household Priority Needs) helpers ──────────────────────────

  /// Returns true when Section W (or legacy Y) Household Priority Needs exists.
  bool get _hasYSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'W' ||
        c == 'SEC-W' ||
        c == 'Y' ||
        c == 'SEC-Y' ||
        c.startsWith('Y-') ||
        t.contains('priority needs');
  });

  /// The section_id of Section W / Y, or null if not found.
  String? get _ySectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'W' ||
          c == 'SEC-W' ||
          c == 'Y' ||
          c == 'SEC-Y' ||
          c.startsWith('Y-') ||
          t.contains('priority needs')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section W / Y, or -1 if not found.
  int get _ySectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'W' ||
          c == 'SEC-W' ||
          c == 'Y' ||
          c == 'SEC-Y' ||
          c.startsWith('Y-') ||
          t.contains('priority needs')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section Y (by display_order).
  String? get _sectionAfterY {
    final yOrder = _ySectionDisplayOrder;
    if (yOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > yOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Section immediately before Section Y (by display_order).
  String? get _sectionBeforeY {
    final yOrder = _ySectionDisplayOrder;
    if (yOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < yOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section X (Enumerator Observation) helpers ────────────────────────────

  /// Returns true when Section X (or legacy Z) Enumerator Observation exists.
  bool get _hasZSection => _orderedSections.any((s) {
    final c = (s['code'] as String? ?? '').toUpperCase();
    final t = (s['title'] as String? ?? '').toLowerCase();
    return c == 'X' ||
        c == 'SEC-X' ||
        c == 'Z' ||
        c == 'SEC-Z' ||
        c.startsWith('Z-') ||
        t.contains('enumerator observation');
  });

  /// The section_id of Section X / Z, or null if not found.
  String? get _zSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'X' ||
          c == 'SEC-X' ||
          c == 'Z' ||
          c == 'SEC-Z' ||
          c.startsWith('Z-') ||
          t.contains('enumerator observation')) {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section X / Z, or -1 if not found.
  int get _zSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      final t = (s['title'] as String? ?? '').toLowerCase();
      if (c == 'X' ||
          c == 'SEC-X' ||
          c == 'Z' ||
          c == 'SEC-Z' ||
          c.startsWith('Z-') ||
          t.contains('enumerator observation')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately before Section Z (by display_order).
  String? get _sectionBeforeZ {
    final zOrder = _zSectionDisplayOrder;
    if (zOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < zOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Specialized screen registry ───────────────────────────────────────────
  //
  // To add a new specialized screen, append a new _SpecializedNavEntry here.
  // No changes to _goNext() or _goPrev() are required.
  //
  // Each entry declares:
  //   triggerQuestionId – the question ID after which the screen appears
  //   key               – the responses map key (e.g. 'O-SCHEME-MATRIX')
  //   isActive          – returns true when this screen is currently shown
  //   activate          – called by _goNext when the trigger question is passed
  //   deactivate        – called when leaving this screen
  //   onNext            – what to do when Next is pressed while this screen is active
  //   onPrev            – what to do when Prev is pressed while this screen is active
  //
  List<_SpecializedNavEntry> get _specializedScreenRegistry => [
    // ── P2-TRAINING-NEEDS: appears after the last P question (P-06) ───────
    _SpecializedNavEntry(
      triggerQuestionId: _kLastPQuestionId,
      key: _kP2TrainingNeedsKey,
      isActive: () => _isPSectionMode,
      activate: () => setState(() => _isPSectionMode = true),
      deactivate: () => setState(() => _isPSectionMode = false),
      onNext: () {
        final pOrder = _pSectionDisplayOrder;
        if (_hasXSection && _xSectionDisplayOrder > pOrder) {
          setState(() {
            _isPSectionMode = false;
            _isXSectionMode = true;
          });
          return;
        }
        if (_hasYSection && _ySectionDisplayOrder > pOrder) {
          setState(() {
            _isPSectionMode = false;
            _isYSectionMode = true;
          });
          return;
        }
        if (_hasZSection && _zSectionDisplayOrder > pOrder) {
          setState(() {
            _isPSectionMode = false;
            _isZSectionMode = true;
          });
          return;
        }
        int nextVisibleAfterP = -1;
        for (int i = 0; i < _questions.length; i++) {
          final q = _questions[i];
          final secOrder = _sectionDisplayOrder(q.sectionId);
          if (secOrder > pOrder && _isQuestionVisible(q)) {
            nextVisibleAfterP = i;
            break;
          }
        }
        if (nextVisibleAfterP >= 0) {
          setState(() {
            _isPSectionMode = false;
            _currentQuestionIndex = nextVisibleAfterP;
          });
          return;
        }
        setState(() {
          _isPSectionMode = false;
          _isReviewMode = true;
        });
      },
      onPrev: () {
        _goToPreviousSectionBefore(
          _pSectionDisplayOrder,
          () => _isPSectionMode = false,
        );
      },
    ),
  ];

  /// Returns the ID of the last question in Section P, or an empty string if
  /// Section P has no questions. Used as the trigger for P2-TRAINING-NEEDS.
  String get _kLastPQuestionId {
    final pId = _pSectionId;
    if (pId == null) return '';
    for (int i = _questions.length - 1; i >= 0; i--) {
      if (_questions[i].sectionId == pId) return _questions[i].id;
    }
    return '';
  }

  // ── Section D (Cropping Pattern Q9) helpers ───────────────────────────────

  /// Returns true when Section D (section_code == 'D' or 'SEC-D') exists and
  /// a valid survey ID is available.
  bool get _hasCroppingPatternSection =>
      _currentSurveyId != null &&
      _orderedSections.any((s) {
        final c = s['code'] as String;
        return c == 'D' || c == 'SEC-D';
      });

  /// The section_id of Section D, or null if not found.
  String? get _dSectionId {
    for (final s in _orderedSections) {
      final c = s['code'] as String;
      if (c == 'D' || c == 'SEC-D') return s['id'] as String?;
    }
    return null;
  }

  /// The section_id of Section E (Livestock), or null if not found.
  String? get _eSectionId {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'E' ||
          c == 'SEC-E' ||
          c.startsWith('E-') ||
          c == 'C10' ||
          c == 'SEC-C10') {
        return s['id'] as String?;
      }
    }
    return null;
  }

  /// The display_order of Section D, or -1 if not found.
  int get _dSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = (s['code'] as String? ?? '').toUpperCase();
      if (c == 'D' || c == 'SEC-D' || c.startsWith('D-')) {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately after Section D (by display_order).
  String? get _sectionAfterD {
    final dOrder = _dSectionDisplayOrder;
    if (dOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > dOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section C (Asset Matrix) helpers ──────────────────────────────────────
  /// Returns true when Section C (section_code == 'C' or 'SEC-C') exists in the active sections.
  bool get _hasAssetMatrixSection => _orderedSections.any((s) {
    final c = s['code'] as String;
    return c == 'C' || c == 'SEC-C';
  });

  /// The display_order of Section C, or -1 if not found.
  int get _assetMatrixSectionDisplayOrder {
    for (final s in _orderedSections) {
      final c = s['code'] as String;
      if (c == 'C' || c == 'SEC-C') {
        return (s['displayOrder'] as int? ?? -1);
      }
    }
    return -1;
  }

  /// Section immediately before Section C (by display_order).
  String? get _sectionBeforeAssetMatrix {
    final cOrder = _assetMatrixSectionDisplayOrder;
    if (cOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order < cOrder) {
        if (best == null || order > (best['displayOrder'] as int? ?? 0)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  /// Section immediately after Section C (by display_order).
  String? get _sectionAfterAssetMatrix {
    final cOrder = _assetMatrixSectionDisplayOrder;
    if (cOrder < 0) return null;
    Map<String, dynamic>? best;
    for (final s in _orderedSections) {
      final order = s['displayOrder'] as int? ?? 0;
      if (order > cOrder) {
        if (best == null || order < (best['displayOrder'] as int? ?? 999)) {
          best = s;
        }
      }
    }
    return best?['id'] as String?;
  }

  // ── Section title / number helpers ────────────────────────────────────────

  String get _currentSectionId => _questions[_currentQuestionIndex].sectionId;
  String get _currentSectionTitle {
    final order = _currentSectionNumber;
    final canonical = SurveySectionHelper.getByOrder(order);

    if (_isCSectionMode) {
      const subTitles = [
        'C: Land Details (C1 – C8)',
        'C: Water & Irrigation (C9 – C11)',
        'C: Tools & Household Assets (C12)',
      ];
      final subTitle = _cSectionPageIndex < subTitles.length
          ? subTitles[_cSectionPageIndex]
          : (canonical?.title ??
                'C: Household Assets (Land, Water, Machinery)');
      return subTitle;
    }

    if (canonical != null) {
      return canonical.title;
    }

    if (_questions.isNotEmpty && _currentQuestionIndex < _questions.length) {
      return _questions[_currentQuestionIndex].sectionTitle;
    }
    return 'Survey';
  }

  int _resolveOrderForSectionId(String? sectionId) {
    if (sectionId == null) return 1;
    for (final s in _orderedSections) {
      if (s['id'] == sectionId) {
        final title = (s['title'] as String? ?? '').trim();
        final code = (s['code'] as String? ?? '').trim();
        return SurveySectionHelper.resolveSectionOrder(
          title.isNotEmpty ? title : code,
        );
      }
    }
    return 1;
  }

  int get _currentSectionNumber {
    if (_isASectionMode) return 1;
    if (_isBSectionMode ||
        (_questions.isNotEmpty &&
            _currentQuestionIndex < _questions.length &&
            _currentSectionId == _kB1SectionId)) {
      return 2;
    }
    if (_isCSectionMode || _isAssetMatrixMode) return 3;
    if (_isCroppingPatternMode || _isDSectionMode || _isPestSectionMode) {
      return 4;
    }
    if (_isLivestockSectionMode || _isFSectionMode) return 5;
    if (_isClimateSectionMode) return 6;
    if (_isOrganicSectionMode) return 7;
    if (_isItkSectionMode) return 8;
    if (_isProcessingSectionMode) return 9;
    if (_isKSectionMode) return _resolveOrderForSectionId(_kSectionId);
    if (_isLSectionMode) return _resolveOrderForSectionId(_lSectionId);
    if (_isMarketingSectionMode) return 12;
    if (_isSeedProductionSectionMode) return 13;
    if (_isNSchemeSectionMode) return _resolveOrderForSectionId(_oSectionId);
    if (_isExtSectionMode) return 15;
    if (_isFinSectionMode) return 16;
    if (_isQSectionMode) return 17;
    if (_isRSectionMode) return _resolveOrderForSectionId(_rSectionId);
    if (_isOpGapSectionMode) return 19;
    if (_isSSectionMode) return _resolveOrderForSectionId(_sSectionId);
    if (_isTSectionMode) return _resolveOrderForSectionId(_tSectionId);
    if (_isPSectionMode) return _resolveOrderForSectionId(_pSectionId);
    if (_isXSectionMode) return _resolveOrderForSectionId(_xSectionId);
    if (_isYSectionMode) return _resolveOrderForSectionId(_ySectionId);
    if (_isZSectionMode) return _resolveOrderForSectionId(_zSectionId);

    if (_questions.isNotEmpty && _currentQuestionIndex < _questions.length) {
      final currentQ = _questions[_currentQuestionIndex];
      for (final s in _orderedSections) {
        if (s['id'] == currentQ.sectionId) {
          final title = (s['title'] as String? ?? '').trim();
          final code = (s['code'] as String? ?? '').trim();
          final resolved = SurveySectionHelper.resolveSectionOrder(
            title.isNotEmpty ? title : code,
          );
          if (resolved > 0) return resolved;
        }
      }
      return SurveySectionHelper.resolveSectionOrder(currentQ.sectionTitle);
    }
    return 1;
  }

  int get _totalSections => SurveySectionHelper.totalCanonicalSections;

  bool _isAnswerFilled(dynamic v) {
    if (v == null) return false;
    if (v is String) return v.trim().isNotEmpty;
    if (v is List) return v.isNotEmpty;
    if (v is Map) {
      if (v.containsKey('selections')) {
        final sel = v['selections'];
        return sel is List && sel.isNotEmpty;
      }
      return v.isNotEmpty;
    }
    if (v is bool || v is num) return true;
    return true;
  }

  int get _answeredCount {
    final pages = _buildLogicalPages();
    if (pages.isEmpty) return 0;
    int count = 0;
    for (final page in pages) {
      if (_isLogicalPageAnswered(page)) {
        count++;
      }
    }
    return count;
  }

  bool _isLogicalPageAnswered(_SurveyLogicalPage page) {
    final key = page.key;
    if (key == 'sec:A') {
      return _isAnswerFilled(_answers['A-01']) ||
          _isAnswerFilled(_answers['respondent_name']) ||
          _questions
              .where((q) => q.sectionId == _aSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:B') {
      return _isAnswerFilled(_answers['b1_members']) ||
          _isAnswerFilled(_answers['b1_family_size']) ||
          (_familySizeQuestion != null &&
              _isAnswerFilled(_answers[_familySizeQuestion!.id])) ||
          _questions
              .where(
                (q) =>
                    q.sectionId == _bSectionId || q.sectionId == _kB1SectionId,
              )
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key.startsWith('sec:C:')) {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('c_') || k.startsWith('C_')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _cSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key.startsWith('sec:D:') || key == 'sec:PEST') {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('d_') || k.startsWith('D_')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _dSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key.startsWith('sec:E:')) {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('e_') ||
                    k.startsWith('E_') ||
                    k.contains('livestock')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _eSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:F') {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('f_') || k.startsWith('F_')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _fSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:G') {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('g_') || k.startsWith('G_')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _gSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:H') {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('h_') ||
                    k.startsWith('H_') ||
                    k.contains('itk')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _hSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:I') {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('i_') || k.startsWith('I_')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _iSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:K') {
      return _questions
          .where((q) => q.sectionId == _kSectionId)
          .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:L') {
      return _questions
          .where((q) => q.sectionId == _lSectionId)
          .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:MARKETING') {
      return _isAnswerFilled(_answers[kProduceMarketingKey]) ||
          _isAnswerFilled(_answers['L-PRODUCE-MARKETING']) ||
          _questions
              .where((q) => q.sectionId == _marketingSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:M') {
      return _questions
          .where((q) => q.sectionId == _mSectionId)
          .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:EXT') {
      return _isAnswerFilled(_answers[kExtensionServicesKey]);
    }
    if (key == 'sec:FIN') {
      return _isAnswerFilled(_answers[kFinancialInclusionKey]);
    }
    if (key == 'sec:OP_GAP') {
      return _isAnswerFilled(_answers[kOperationalGapKey]);
    }
    if (key.startsWith('sec:Q:')) {
      return _answers.keys.any(
            (k) =>
                (k.startsWith('q_') || k.startsWith('Q_')) &&
                _isAnswerFilled(_answers[k]),
          ) ||
          _questions
              .where((q) => q.sectionId == _qSectionId)
              .any((q) => _isAnswerFilled(_answers[q.id]));
    }
    if (key == 'sec:R') {
      return _isAnswerFilled(_answers[_kRGenderDecisionMakingKey]) ||
          _isAnswerFilled(_answers[_kSHouseholdExpenditureKey]);
    }
    if (key == 'sec:S') {
      return _isAnswerFilled(_answers[_kSHouseholdExpenditureKey]);
    }
    if (key == 'sec:T') {
      return _isAnswerFilled(_answers[_kTGenderWorkDistributionKey]) ||
          _isAnswerFilled(_answers[kFoodSecurityKey]) ||
          _isAnswerFilled(_answers['T-FOOD-SECURITY']);
    }
    if (key == 'sec:X') {
      return _isAnswerFilled(_answers[_kXBorderSpecificConstraintsKey]);
    }
    if (key == 'sec:Y') {
      return _isAnswerFilled(_answers[_kYHouseholdPriorityNeedsKey]);
    }
    if (key == 'sec:Z') {
      return _isAnswerFilled(_answers[_kZEnumeratorObservationKey]);
    }
    if (key == 'sec:N' || key == 'spec:$_kO02QuestionId') {
      return _isAnswerFilled(_answers[_kO01QuestionId]) ||
          _isAnswerFilled(_answers[_kO02QuestionId]) ||
          _isAnswerFilled(_answers[_kOSchemeMatrixKey]);
    }
    if (key == 'spec:$_kLastPQuestionId') {
      return _isAnswerFilled(_answers[_kP2TrainingNeedsKey]);
    }
    if (page.questionId != null) {
      return _isAnswerFilled(_answers[page.questionId]);
    }
    return false;
  }

  bool get _canGoNext {
    if (_isASectionMode) {
      return true; // Section A validation is executed when clicking Next via FormKey
    }
    if (_isBSectionMode) {
      return true; // Section B validation is executed when clicking Next via FormKey
    }
    if (_isKSectionMode) {
      return true; // K section: all fields optional to proceed
    }
    if (_isLSectionMode) {
      return true; // L section: all fields optional to proceed
    }
    if (_isMarketingSectionMode) {
      return true; // Marketing section: all fields optional to proceed
    }
    if (_isOSectionMode) {
      return true; // O section matrix: all fields optional to proceed
    }
    if (_isPSectionMode) {
      return true; // U training needs: all fields optional to proceed
    }
    if (_isQSectionMode ||
        _isExtSectionMode ||
        _isFinSectionMode ||
        _isOpGapSectionMode) {
      return true; // Specialized section: all fields optional to proceed
    }
    if (_isRSectionMode) {
      return true; // R gender/decision making: all fields optional to proceed
    }
    if (_isSSectionMode) {
      return true; // S household expenditure: all fields optional to proceed
    }
    if (_isTSectionMode) {
      return _isTSectionComplete;
    }
    if (_isXSectionMode) {
      return true; // X border-specific constraints: all fields optional to proceed
    }
    if (_isYSectionMode) {
      return true; // Y household priority needs: all fields optional to proceed
    }
    if (_isZSectionMode) {
      return true; // Z enumerator observation: all fields optional to proceed
    }
    if (_isCSectionMode) {
      return true; // Section C: validated via its own validation per page
    }
    if (_isAssetMatrixMode) {
      return true; // Asset Matrix: all fields optional to proceed
    }
    if (_isLivestockSectionMode) {
      return true; // C-10 Livestock: all fields optional to proceed
    }
    if (_isClimateSectionMode) {
      return true; // Section F: all fields optional to proceed
    }
    if (_isOrganicSectionMode) {
      return true; // Section G: all fields optional to proceed
    }
    if (_isItkSectionMode) {
      return true; // Section H: all fields optional to proceed
    }
    if (_isProcessingSectionMode) {
      return true; // Section I: all fields optional to proceed
    }
    if (_isSeedProductionSectionMode) {
      return true; // Section M: all fields optional to proceed
    }
    if (_isCroppingPatternMode) {
      return true; // Q9 Cropping Pattern: all fields optional to proceed
    }
    final q = _questions[_currentQuestionIndex];
    // Hidden conditional questions are always passable
    if (!_isQuestionVisible(q)) return true;
    final ans = _answers[q.id];

    // Map format used by multipleChoice questions with an "Other" option:
    // even on optional questions, selecting "Other" requires non-empty specifyText.
    if (ans is Map && ans.containsKey('selections')) {
      final selections = (ans['selections'] as List?) ?? [];
      if (selections.isEmpty) return !q.isRequired;
      final otherSelected = selections.any(
        (s) => s.toString().trim().toLowerCase().contains('other'),
      );
      if (otherSelected) {
        final specifyText = (ans['specifyText'] as String?) ?? '';
        return specifyText.trim().isNotEmpty;
      }
      return true;
    }

    if (!q.isRequired) return true;
    if (ans == null) return false;
    if (ans is String) return ans.isNotEmpty;
    if (ans is List) return (ans).isNotEmpty;
    return true;
  }

  bool get _isTSectionComplete {
    if (_isReadOnly) return true;
    final titleLower = _currentSectionTitle.toLowerCase();
    final isLegacyGenderWork =
        titleLower.contains('gender') ||
        titleLower.contains('work distribution');
    if (!isLegacyGenderWork) {
      // Section T: Food Security & Nutrition (FoodSecuritySectionWidget)
      return true;
    }
    final raw = _answers[_kTGenderWorkDistributionKey];
    if (raw is! Map) return false;
    final activities = raw['activities'];
    if (activities is! List || activities.length < 21) return false;
    for (final item in activities) {
      if (item is! Map) return false;
      final who = item['who_performs']?.toString().trim() ?? '';
      if (who.isEmpty) return false;
      final code = item['code']?.toString() ?? '';
      if (code == 'T-18' && who != 'Not practised') {
        final otherText = item['otherText']?.toString().trim() ?? '';
        if (otherText.isEmpty) return false;
      }
    }
    return true;
  }

  /// Builds the ordered list of logical pages that the field agent visits
  /// sequentially when stepping through the survey with Next / Previous.
  List<_SurveyLogicalPage> _buildLogicalPages() {
    if (_orderedSections.isEmpty && _questions.isEmpty) {
      return const [];
    }

    final pages = <_SurveyLogicalPage>[];
    final seenKeys = <String>{};

    void addPage(_SurveyLogicalPage page) {
      if (seenKeys.add(page.key)) {
        pages.add(page);
      }
    }

    for (final sec in _orderedSections) {
      final secId = sec['id'] as String?;
      if (secId == null) continue;

      if (_hasASection && secId == _aSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:A', sectionId: secId));
        continue;
      }
      if (_hasBSection && secId == _bSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:B', sectionId: secId));
        continue;
      }
      if (_hasCSection && secId == _cSectionId) {
        for (int p = 0; p < 3; p++) {
          addPage(
            _SurveyLogicalPage(key: 'sec:C:$p', sectionId: secId, subPage: p),
          );
        }
        continue;
      }
      if (_hasDSection && secId == _dSectionId) {
        for (int p = 0; p < 3; p++) {
          addPage(
            _SurveyLogicalPage(key: 'sec:D:$p', sectionId: secId, subPage: p),
          );
        }
        if (_currentSurveyId != null) {
          addPage(_SurveyLogicalPage(key: 'sec:PEST', sectionId: secId));
        }
        continue;
      }
      if (_eSectionId != null && secId == _eSectionId) {
        for (int p = 0; p < 2; p++) {
          addPage(
            _SurveyLogicalPage(key: 'sec:E:$p', sectionId: secId, subPage: p),
          );
        }
        continue;
      }
      if (_fSectionId != null && secId == _fSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:F', sectionId: secId));
        continue;
      }
      if (_gSectionId != null && secId == _gSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:G', sectionId: secId));
        continue;
      }
      if (_hSectionId != null && secId == _hSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:H', sectionId: secId));
        continue;
      }
      if (_iSectionId != null && secId == _iSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:I', sectionId: secId));
        continue;
      }
      if (_hasKSection && secId == _kSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:K', sectionId: secId));
        continue;
      }
      if (_hasLSection && secId == _lSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:L', sectionId: secId));
        continue;
      }
      if (_marketingSectionId != null && secId == _marketingSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:MARKETING', sectionId: secId));
        continue;
      }
      if (_mSectionId != null && secId == _mSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:M', sectionId: secId));
        continue;
      }
      if (_hasOSection && secId == _oSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:N', sectionId: secId));
        continue;
      }
      if (_extSectionId != null && secId == _extSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:EXT', sectionId: secId));
        continue;
      }
      if (_finSectionId != null && secId == _finSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:FIN', sectionId: secId));
        continue;
      }
      if (_opGapSectionId != null && secId == _opGapSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:OP_GAP', sectionId: secId));
        continue;
      }
      if (_qSectionId != null && secId == _qSectionId) {
        for (int p = 0; p < 3; p++) {
          addPage(
            _SurveyLogicalPage(key: 'sec:Q:$p', sectionId: secId, subPage: p),
          );
        }
        continue;
      }
      if (_hasRSection && secId == _rSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:R', sectionId: secId));
        continue;
      }
      if (_hasSSSection && secId == _sSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:S', sectionId: secId));
        continue;
      }
      if (_hasTSection && secId == _tSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:T', sectionId: secId));
        continue;
      }
      if (_hasXSection && secId == _xSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:X', sectionId: secId));
        continue;
      }
      if (_hasYSection && secId == _ySectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:Y', sectionId: secId));
        continue;
      }
      if (_hasZSection && secId == _zSectionId) {
        addPage(_SurveyLogicalPage(key: 'sec:Z', sectionId: secId));
        continue;
      }

      // Non-consolidated section: each visible question is 1 page, plus any
      // specialized screen triggered after a specific question.
      for (final q in _questions) {
        if (q.sectionId == secId && _isQuestionVisible(q)) {
          addPage(
            _SurveyLogicalPage(
              key: 'q:${q.id}',
              sectionId: secId,
              questionId: q.id,
            ),
          );
          for (final entry in _specializedScreenRegistry) {
            if (entry.triggerQuestionId == q.id) {
              addPage(
                _SurveyLogicalPage(
                  key: 'spec:${entry.triggerQuestionId}',
                  sectionId: secId,
                  questionId: q.id,
                ),
              );
            }
          }
        }
      }
    }

    return pages;
  }

  /// Logical total pages for the header and nav bar counters.
  int get _logicalTotalQuestions => _buildLogicalPages().length;

  /// Logical 1-based page index for the currently visible screen/sub-page.
  int get _logicalDisplayIndex {
    final pages = _buildLogicalPages();
    if (pages.isEmpty) return 1;

    String? activeKey;
    if (_isPestSectionMode) {
      activeKey = 'sec:PEST';
    } else if (_isAssetMatrixMode) {
      activeKey = 'sec:C:2';
    } else if (_isLivestockSectionMode) {
      activeKey = 'sec:E:${_eSectionPageIndex.clamp(0, 1)}';
    } else if (_isFSectionMode) {
      activeKey = 'sec:F';
    } else if (_isKSectionMode) {
      activeKey = 'sec:K';
    } else if (_isLSectionMode) {
      activeKey = 'sec:L';
    } else if (_isRSectionMode) {
      activeKey = 'sec:R';
    } else if (_isSSectionMode) {
      activeKey = 'sec:S';
    } else if (_isTSectionMode) {
      activeKey = 'sec:T';
    } else if (_isXSectionMode) {
      activeKey = 'sec:X';
    } else if (_isYSectionMode) {
      activeKey = 'sec:Y';
    } else if (_isZSectionMode) {
      activeKey = 'sec:Z';
    } else {
      for (final entry in _specializedScreenRegistry) {
        if (entry.isActive()) {
          activeKey = 'spec:${entry.triggerQuestionId}';
          break;
        }
      }
    }

    if (activeKey == null) {
      if (_isASectionMode) {
        activeKey = 'sec:A';
      } else if (_isBSectionMode) {
        activeKey = 'sec:B';
      } else if (_isCSectionMode) {
        activeKey = 'sec:C:${_cSectionPageIndex.clamp(0, 2)}';
      } else if (_isDSectionMode) {
        activeKey = 'sec:D:${_dSectionPageIndex.clamp(0, 2)}';
      } else if (_isClimateSectionMode) {
        activeKey = 'sec:F';
      } else if (_isOrganicSectionMode) {
        activeKey = 'sec:G';
      } else if (_isItkSectionMode) {
        activeKey = 'sec:H';
      } else if (_isProcessingSectionMode) {
        activeKey = 'sec:I';
      } else if (_isMarketingSectionMode) {
        activeKey = 'sec:MARKETING';
      } else if (_isSeedProductionSectionMode) {
        activeKey = 'sec:M';
      } else if (_isNSchemeSectionMode) {
        activeKey = 'sec:N';
      } else if (_isExtSectionMode) {
        activeKey = 'sec:EXT';
      } else if (_isFinSectionMode) {
        activeKey = 'sec:FIN';
      } else if (_isOpGapSectionMode) {
        activeKey = 'sec:OP_GAP';
      } else if (_isQSectionMode) {
        activeKey = 'sec:Q:${_qSectionPageIndex.clamp(0, 2)}';
      } else if (_questions.isNotEmpty &&
          _currentQuestionIndex < _questions.length) {
        activeKey = 'q:${_questions[_currentQuestionIndex].id}';
      }
    }

    if (activeKey != null) {
      final idx = pages.indexWhere((p) => p.key == activeKey);
      if (idx >= 0) return idx + 1;
    }

    return 1;
  }

  /// Builds the list of B.1 virtual questions for [familySize] members.
  /// Each member gets a set of household composition questions (Name, Age,
  /// Gender, Relationship, Education, Occupation, Living Status, Migration Reason).
  List<SurveyQuestion> _buildB1VirtualQuestions(int familySize) {
    if (familySize <= 0) return [];
    final questions = <SurveyQuestion>[];
    for (int m = 1; m <= familySize; m++) {
      final prefix = 'B1_M$m';
      questions.addAll([
        SurveyQuestion(
          id: '${prefix}_NAME',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Full Name',
          type: QuestionType.text,
          isRequired: false,
        ),
        SurveyQuestion(
          id: '${prefix}_AGE',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Age (years)',
          type: QuestionType.number,
          isRequired: false,
        ),
        SurveyQuestion(
          id: '${prefix}_GENDER',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Gender',
          type: QuestionType.singleChoice,
          isRequired: false,
          options: ['Male', 'Female', 'Other'],
        ),
        SurveyQuestion(
          id: '${prefix}_RELATIONSHIP',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Relationship to Head',
          type: QuestionType.singleChoice,
          isRequired: false,
          options: [
            'Head',
            'Spouse',
            'Son/Daughter',
            'Parent',
            'Sibling',
            'Other (Specify)',
          ],
        ),
        SurveyQuestion(
          id: '${prefix}_EDUCATION',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Education Level',
          type: QuestionType.singleChoice,
          isRequired: false,
          options: [
            'Illiterate',
            'Primary',
            'Middle',
            'Secondary',
            'Higher Secondary',
            'Graduate',
            'Post Graduate',
          ],
        ),
        SurveyQuestion(
          id: '${prefix}_OCCUPATION',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Occupation',
          type: QuestionType.text,
          isRequired: false,
        ),
        SurveyQuestion(
          id: '${prefix}_LIVING_STATUS',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Currently living in household?',
          type: QuestionType.yesNo,
          isRequired: false,
        ),
        SurveyQuestion(
          id: '${prefix}_MIGRATION_REASON',
          sectionId: _kB1SectionId,
          sectionTitle: _kB1SectionTitle,
          questionText: 'Member $m: Reason for migration',
          type: QuestionType.text,
          isRequired: false,
          conditionalOnQuestionId: '${prefix}_LIVING_STATUS',
          conditionalOnValue: 'no',
        ),
      ]);
    }
    return questions;
  }

  String? _lockedState;
  String? _lockedDistrict;
  String? _lockedBlock;

  @override
  void initState() {
    super.initState();
    _lockedState =
        (widget.initialState != null && widget.initialState!.trim().isNotEmpty)
        ? widget.initialState!.trim()
        : null;
    _lockedDistrict =
        (widget.initialDistrict != null &&
            widget.initialDistrict!.trim().isNotEmpty)
        ? widget.initialDistrict!.trim()
        : null;
    _lockedBlock =
        (widget.initialBlock != null && widget.initialBlock!.trim().isNotEmpty)
        ? widget.initialBlock!.trim()
        : null;
    _loadHouseholdLocationScope();
    // Initialize with empty list — questions are loaded from DB
    _questions = [];
    _dbQuestions = [];
    // Normalize empty string to null — an empty string is not a valid UUID
    final rawSurveyId = widget.surveyId;
    _currentSurveyId = (rawSurveyId != null && rawSurveyId.isNotEmpty)
        ? rawSurveyId
        : null;
    // For read-only modes that have NO survey id, go straight to review mode.
    if (_isReadOnly && _currentSurveyId == null) {
      _isReviewMode = true;
    } else if (_isReadOnly) {
      // read-only — no GPS banner to set
    }
    _refreshSyncStatus();
    // Load questions from DB, then load existing answers if needed
    _loadQuestionsFromDb();
  }

  Future<void> _loadHouseholdLocationScope() async {
    if (widget.householdId.isEmpty) return;
    try {
      String state = '';
      String district = '';
      String block = '';

      final row = await SupabaseService.instance.client
          .from('households')
          .select(
            'state, district, block, cluster, clusters(cluster_name, state, district)',
          )
          .eq('id', widget.householdId)
          .maybeSingle();

      if (row != null) {
        final cluster = row['clusters'] as Map<String, dynamic>?;
        state = _firstNonEmpty([
          row['state'] as String?,
          cluster?['state'] as String?,
        ]);
        district = _firstNonEmpty([
          row['district'] as String?,
          cluster?['district'] as String?,
        ]);
        block = _firstNonEmpty([
          row['block'] as String?,
          row['cluster'] as String?,
          cluster?['cluster_name'] as String?,
        ]);
      }

      if (state.isEmpty || district.isEmpty || block.isEmpty) {
        final uid = SupabaseService.instance.currentUser?.id;
        if (uid != null) {
          final assignment = await SupabaseService.instance.client
              .from('field_agent_cluster_assignments')
              .select('clusters(cluster_name, state, district)')
              .eq('field_agent_id', uid)
              .limit(1)
              .maybeSingle();
          final assignedCluster =
              assignment?['clusters'] as Map<String, dynamic>?;
          if (assignedCluster != null) {
            if (state.isEmpty) {
              state = _firstNonEmpty([assignedCluster['state'] as String?]);
            }
            if (district.isEmpty) {
              district = _firstNonEmpty([
                assignedCluster['district'] as String?,
              ]);
            }
            if (block.isEmpty) {
              block = _firstNonEmpty([
                assignedCluster['cluster_name'] as String?,
              ]);
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        if (state.isNotEmpty) _lockedState = state;
        if (district.isNotEmpty) _lockedDistrict = district;
        if (block.isNotEmpty) _lockedBlock = block;
      });
    } catch (_) {}
  }

  String _firstNonEmpty(List<String?> candidates) {
    for (final value in candidates) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  @override
  void dispose() {
    _bodyScrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _bodyScrollController.hasClients) {
        _bodyScrollController.jumpTo(0);
      }
    });
  }

  String _currentNavSignature() {
    return '$_currentQuestionIndex|$_cSectionPageIndex|$_dSectionPageIndex|$_eSectionPageIndex|$_qSectionPageIndex|'
        '$_isReviewMode|$_isPestSectionMode|$_isFSectionMode|$_isLivestockSectionMode|'
        '$_isKSectionMode|$_isLSectionMode|$_isOSectionMode|$_isPSectionMode|'
        '$_isQSectionModeFlag|$_isRSectionMode|$_isSSectionMode|$_isTSectionMode|'
        '$_isXSectionMode|$_isYSectionMode|$_isZSectionMode';
  }

  /// Loads active survey questions from the database.
  ///
  /// Queries the active survey template → active sections → active questions
  /// (ordered by display_order) with their answer options.
  ///
  /// Only questions with is_active = true are loaded.
  /// Deactivated questions never appear in new surveys.
  /// No special FA code is needed when additional questions are activated
  /// via Admin — they will appear automatically on the next survey load.
  Future<void> _loadQuestionsFromDb({
    bool showFeedback = false,
    bool isRefresh = false,
  }) async {
    if (!mounted) return;
    setState(() {
      _isLoadingQuestions = true;
      _questionLoadError = null;
    });

    try {
      final client = SupabaseService.instance.client;

      // Step 1: Get the latest active survey template (matches Admin default)
      final templateRow = await client
          .from('survey_templates')
          .select('id, name')
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));

      if (templateRow == null) {
        if (mounted) {
          setState(() {
            _isLoadingQuestions = false;
            _questionLoadError =
                'No active survey template found. Please contact your administrator.';
          });
        }
        return;
      }

      final templateId = templateRow['id'] as String;
      final templateName = (templateRow['name'] as String?) ?? templateId;

      // Step 2: Get active sections for this template, ordered by display_order
      final sectionsData = await client
          .from('survey_sections')
          .select('id, section_title, section_code, display_order')
          .eq('template_id', templateId)
          .eq('is_active', true)
          .order('display_order', ascending: true);

      if (sectionsData.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingQuestions = false;
            _questionLoadError =
                'No active sections found in the survey template.';
          });
        }
        return;
      }

      // Build a section_id → section_title lookup map
      final sectionTitles = <String, String>{};
      final List<Map<String, dynamic>> orderedSecs = [];
      for (final sec in sectionsData) {
        final secId = sec['id'] as String;
        final secTitle = (sec['section_title'] as String?) ?? 'Section';
        sectionTitles[secId] = secTitle;
        orderedSecs.add({
          'id': secId,
          'title': secTitle,
          'code': ((sec['section_code'] as String?) ?? '').toUpperCase(),
          'displayOrder': (sec['display_order'] as int?) ?? 0,
        });
      }
      final sectionIds = sectionTitles.keys.toList();

      // Step 3: Get all active questions for these sections, with options
      final List<SurveyQuestion> loadedQuestions = [];

      for (final sectionId in sectionIds) {
        final questionsData = await client
            .from('survey_questions')
            .select(
              'id, section_id, question_code, question_text, question_type, '
              'required, display_order, help_text, is_active, '
              'conditional_on_question_id, conditional_on_value, '
              'survey_question_options(id, option_text, option_value, display_order, is_active)',
            )
            .eq('section_id', sectionId)
            .eq('is_active', true)
            .order('display_order', ascending: true);

        for (final qRow in questionsData) {
          final rowWithSection = Map<String, dynamic>.from(qRow);
          // Inject section_title into the row for fromDbRow factory
          rowWithSection['survey_sections'] = {
            'section_title': sectionTitles[sectionId] ?? 'Section',
          };
          loadedQuestions.add(SurveyQuestion.fromDbRow(rowWithSection));
        }
      }

      if (!mounted) return;

      setState(() {
        _dbQuestions = loadedQuestions;
        _orderedSections = orderedSecs;
        _isLoadingQuestions = false;
        // Build initial _questions with B.1 injected (family size = 0 initially)
        _rebuildQuestionsWithB1(preserveIndex: isRefresh);
      });

      final allExtras = _questions
          .where((q) => _isExtraDynamicQuestion(q))
          .map((q) => '${q.sectionTitle}: ${q.questionCode ?? q.questionText}')
          .toList();
      debugPrint(
        '[SurveyScreen] Loaded template="$templateName" ($templateId), '
        'sections=${orderedSecs.length}, '
        'totalQuestions=${loadedQuestions.length}, '
        'extras=${allExtras.length} $allExtras',
      );
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              allExtras.isEmpty
                  ? 'Survey questions synced (${loadedQuestions.length})'
                  : 'Survey questions synced (${loadedQuestions.length} total, ${allExtras.length} custom)',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      // ── Cache the questionnaire for offline use ───────────────────────────
      _cacheQuestionnaire(
        templateId: templateId,
        sections: orderedSecs,
        questions: loadedQuestions,
      );

      // After questions are loaded, load existing answers if needed
      final shouldLoadParentBaseline =
          _currentSurveyId == null &&
          widget.surveyMode == 'resurvey' &&
          widget.parentSurveyId != null &&
          widget.parentSurveyId!.isNotEmpty;
      final shouldCheckExistingDraft =
          widget.surveyMode != 'resurvey' && !_isReadOnly;
      if (!isRefresh &&
          ((_currentSurveyId != null &&
                  (widget.surveyMode == 'view' ||
                      widget.surveyMode == 'submitted' ||
                      widget.surveyMode == 'correction' ||
                      widget.surveyMode == 'edit')) ||
              shouldLoadParentBaseline ||
              shouldCheckExistingDraft)) {
        setState(() => _isLoadingAnswers = true);
        _loadExistingAnswers();
      }
    } catch (e) {
      debugPrint('Survey question load error: $e');
      // ── Supabase failed — try cache fallback ─────────────────────────────
      if (mounted) {
        if (showFeedback) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Loaded offline cache (sync error: $e)'),
              backgroundColor: AppTheme.warning,
              duration: const Duration(seconds: 5),
            ),
          );
        }
        await _loadQuestionsFromCache(
          fallbackError:
              'Failed to load survey questions. Please check your connection and try again.',
          isRefresh: isRefresh,
        );
      }
    }
  }

  /// Saves the loaded questionnaire to the local cache for offline use.
  /// Runs in the background — never blocks the UI.
  void _cacheQuestionnaire({
    required String templateId,
    required List<Map<String, dynamic>> sections,
    required List<SurveyQuestion> questions,
  }) {
    if (!LocalDatabaseService.instance.isAvailable) return;
    final cachePayload = {
      'templateId': templateId,
      'sections': sections,
      'questions': questions
          .map(
            (q) => {
              'id': q.id,
              'sectionId': q.sectionId,
              'sectionTitle': q.sectionTitle,
              'questionText': q.questionText,
              'type': q.type.name,
              'isRequired': q.isRequired,
              'options': q.options,
              'optionValues': q.optionValues,
              'hint': q.hint,
              'questionCode': q.questionCode,
              'conditionalOnQuestionId': q.conditionalOnQuestionId,
              'conditionalOnValue': q.conditionalOnValue,
            },
          )
          .toList(),
    };
    final configJson = jsonEncode(cachePayload);
    // Save under the templateId key AND under 'latest' for offline lookup
    LocalDatabaseService.instance
        .saveQuestionnaireCache(cacheKey: templateId, configJson: configJson)
        .then((_) {
          return LocalDatabaseService.instance.saveQuestionnaireCache(
            cacheKey: 'latest',
            configJson: configJson,
          );
        })
        .then(
          (_) => debugPrint(
            '[LocalDB] Questionnaire cached (key=$templateId + latest).',
          ),
        )
        .catchError(
          (e) => debugPrint('[LocalDB] Cache write failed (non-fatal): $e'),
        );
  }

  /// Loads questionnaire from the local cache.
  /// Shows a clear error if no cache exists.
  Future<void> _loadQuestionsFromCache({
    String? fallbackError,
    bool isRefresh = false,
  }) async {
    if (!LocalDatabaseService.instance.isAvailable) {
      if (mounted) {
        setState(() {
          _isLoadingQuestions = false;
          _questionLoadError =
              fallbackError ??
              'You are offline. No cached questionnaire is available. '
                  'Please connect to the internet to load the survey.';
        });
      }
      return;
    }

    try {
      // Find the most recently cached questionnaire (we don't know the templateId
      // without Supabase, so we look for any cached entry).
      // We store the templateId in the payload itself, so we query by a known
      // convention: try the most recent cache entry.
      // Use the surveyId's cached templateId if available, otherwise use a
      // generic lookup. We query the raw DB for the most recent cache entry.
      Map<String, dynamic>? cacheRow;

      // Try to find any cached questionnaire
      if (LocalDatabaseService.instance.isAvailable) {
        // We need to find the cache key. Since we don't have the templateId
        // offline, we use a sentinel key 'latest' that we also write on cache.
        cacheRow = await LocalDatabaseService.instance.getQuestionnaireCache(
          'latest',
        );
      }

      if (cacheRow == null) {
        if (mounted) {
          setState(() {
            _isLoadingQuestions = false;
            _questionLoadError =
                fallbackError ??
                'You are offline and no cached questionnaire is available. '
                    'Please connect to the internet to load the survey.';
          });
        }
        return;
      }

      final configJson = cacheRow['config_json'] as String;
      final config = jsonDecode(configJson) as Map<String, dynamic>;

      final rawSections = (config['sections'] as List?) ?? [];
      final rawQuestions = (config['questions'] as List?) ?? [];

      final orderedSecs = rawSections
          .map((s) => Map<String, dynamic>.from(s as Map))
          .toList();

      final loadedQuestions = rawQuestions.map((q) {
        final qMap = Map<String, dynamic>.from(q as Map);
        return SurveyQuestion(
          id: qMap['id'] as String,
          sectionId: qMap['sectionId'] as String,
          sectionTitle: qMap['sectionTitle'] as String,
          questionText: qMap['questionText'] as String,
          type: SurveyQuestion._typeFromString(qMap['type'] as String),
          isRequired: qMap['isRequired'] as bool? ?? false,
          options: (qMap['options'] as List?)?.cast<String>(),
          optionValues: (qMap['optionValues'] as List?)?.cast<String>(),
          hint: qMap['hint'] as String?,
          questionCode: qMap['questionCode'] as String?,
          conditionalOnQuestionId: qMap['conditionalOnQuestionId'] as String?,
          conditionalOnValue: qMap['conditionalOnValue'] as String?,
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _dbQuestions = loadedQuestions;
        _orderedSections = orderedSecs;
        _isLoadingQuestions = false;
        _rebuildQuestionsWithB1(preserveIndex: isRefresh);
      });

      debugPrint('[LocalDB] Questionnaire loaded from cache (offline).');

      // Load existing answers from local DB when offline
      final shouldLoadParentBaselineOffline =
          _currentSurveyId == null &&
          widget.surveyMode == 'resurvey' &&
          widget.parentSurveyId != null &&
          widget.parentSurveyId!.isNotEmpty;
      final shouldCheckExistingDraftOffline =
          widget.surveyMode != 'resurvey' && !_isReadOnly;
      if (!isRefresh &&
          ((_currentSurveyId != null &&
                  (widget.surveyMode == 'view' ||
                      widget.surveyMode == 'submitted' ||
                      widget.surveyMode == 'correction' ||
                      widget.surveyMode == 'edit')) ||
              shouldLoadParentBaselineOffline ||
              shouldCheckExistingDraftOffline)) {
        setState(() => _isLoadingAnswers = true);
        _loadExistingAnswers();
      }
    } catch (e) {
      debugPrint('_loadQuestionsFromCache error: $e');
      if (mounted) {
        setState(() {
          _isLoadingQuestions = false;
          _questionLoadError =
              fallbackError ??
              'Failed to load cached questionnaire. Please connect to the internet.';
        });
      }
    }
  }

  static const String _kLastNavStateKey = '_last_nav_state';

  Map<String, dynamic> _captureNavState() {
    final currentQ =
        (_currentQuestionIndex >= 0 &&
            _currentQuestionIndex < _questions.length)
        ? _questions[_currentQuestionIndex]
        : null;
    return {
      'question_index': _currentQuestionIndex,
      'question_id': currentQ?.id,
      'section_id': currentQ?.sectionId,
      'c_page': _cSectionPageIndex,
      'is_review': _isReviewMode,
      'is_pest': _isPestSectionMode,
      'is_f': _isFSectionMode,
      'is_livestock': _isLivestockSectionMode,
      'is_k': _isKSectionMode,
      'is_l': _isLSectionMode,
      'is_o': _isOSectionMode,
      'is_p': _isPSectionMode,
      'is_q': _isQSectionModeFlag,
      'is_r': _isRSectionMode,
      'is_s': _isSSectionMode,
      'is_t': _isTSectionMode,
      'is_x': _isXSectionMode,
      'is_y': _isYSectionMode,
      'is_z': _isZSectionMode,
    };
  }

  void _restoreNavStateIfAvailable() {
    if (_isReadOnly || widget.surveyMode == 'resurvey') return;
    final raw = _answers[_kLastNavStateKey];
    if (raw is! Map) return;

    final savedQId = raw['question_id'] as String?;
    final savedSecId = raw['section_id'] as String?;
    final savedIdx = raw['question_index'] as int?;

    if (_questions.isNotEmpty) {
      int targetIdx = -1;
      if (savedQId != null && savedQId.isNotEmpty) {
        targetIdx = _questions.indexWhere((q) => q.id == savedQId);
      }
      if (targetIdx < 0 && savedSecId != null && savedSecId.isNotEmpty) {
        targetIdx = _questions.indexWhere((q) => q.sectionId == savedSecId);
      }
      if (targetIdx < 0 && savedIdx != null) {
        targetIdx = savedIdx.clamp(0, _questions.length - 1);
      }
      if (targetIdx >= 0) {
        _currentQuestionIndex = targetIdx;
      }
    }

    final savedCPage = raw['c_page'] as int?;
    if (savedCPage != null) {
      _cSectionPageIndex = savedCPage.clamp(0, 2);
    }

    _isReviewMode = raw['is_review'] == true;
    _isPestSectionMode = raw['is_pest'] == true;
    _isFSectionMode = raw['is_f'] == true;
    _isLivestockSectionMode = raw['is_livestock'] == true;
    _isKSectionMode = raw['is_k'] == true;
    _isLSectionMode = raw['is_l'] == true;
    _isOSectionMode = raw['is_o'] == true;
    _isPSectionMode = raw['is_p'] == true;
    _isQSectionModeFlag = raw['is_q'] == true;
    _isRSectionMode = raw['is_r'] == true;
    _isSSectionMode = raw['is_s'] == true;
    _isTSectionMode = raw['is_t'] == true;
    _isXSectionMode = raw['is_x'] == true;
    _isYSectionMode = raw['is_y'] == true;
    _isZSectionMode = raw['is_z'] == true;
  }

  /// Loads saved survey answers from the surveys.responses JSONB column.
  /// When offline, falls back to the local_surveys table.
  Future<void> _loadExistingAnswers() async {
    final sourceSurveyId =
        (_currentSurveyId != null && _currentSurveyId!.isNotEmpty)
        ? _currentSurveyId!
        : (widget.surveyMode == 'resurvey'
              ? (widget.parentSurveyId ?? '')
              : '');
    // _isLoadingAnswers is already true (set synchronously in initState)
    try {
      // ── Offline path: load from local DB ─────────────────────────────────
      final isOnline = ConnectivityService.instance.isOnline;
      if (!isOnline) {
        await _loadExistingAnswersFromLocal();
        return;
      }

      final client = SupabaseService.instance.client;
      Map<String, dynamic>? row;
      if (sourceSurveyId.isNotEmpty) {
        row = await client
            .from('surveys')
            .select('id, responses')
            .eq('id', sourceSurveyId)
            .maybeSingle();
      } else if (widget.surveyMode != 'resurvey' &&
          widget.householdId.isNotEmpty) {
        row = await client
            .from('surveys')
            .select('id, responses')
            .eq('household_id', widget.householdId)
            .eq('status', 'draft')
            .order('updated_at', ascending: false)
            .limit(1)
            .maybeSingle();
        if (row != null) {
          final foundId = row['id'] as String?;
          if (foundId != null && foundId.isNotEmpty) {
            _currentSurveyId = foundId;
          }
        } else {
          // Also check local DB in case an offline draft exists not yet synced
          await _loadExistingAnswersFromLocal();
          return;
        }
      } else {
        if (mounted) setState(() => _isLoadingAnswers = false);
        return;
      }
      if (row != null) {
        final responses = row['responses'];
        if (responses is Map) {
          final rawLoaded = <String, dynamic>{};
          responses.forEach((key, value) {
            if (key is String) rawLoaded[key] = value;
          });
          final loaded = PrivacyMaskUtils.transformAadhaarInResponses(
            rawLoaded,
            encrypt: false,
          );

          // ── Remap option_value → option_text for multipleChoice answers ──
          for (final q in _dbQuestions) {
            if (q.type != QuestionType.multipleChoice) continue;
            final raw = loaded[q.id];
            if (raw == null) continue;

            List<dynamic> rawList;
            if (raw is List) {
              rawList = raw;
            } else if (raw is Map) {
              final sel = raw['selections'];
              if (sel is List) {
                rawList = sel;
              } else {
                continue;
              }
            } else {
              continue;
            }

            final optVals = q.optionValues;
            final optTexts = q.options;
            if (optVals == null ||
                optTexts == null ||
                optVals.length != optTexts.length) {
              continue;
            }
            final valueToText = <String, String>{};
            for (int i = 0; i < optVals.length; i++) {
              if (optVals[i].isNotEmpty) {
                valueToText[optVals[i]] = optTexts[i];
              }
            }
            if (valueToText.isEmpty) continue;

            final remapped = rawList.map((item) {
              final s = item?.toString() ?? '';
              return valueToText[s] ?? s;
            }).toList();

            if (raw is Map) {
              loaded[q.id] = {
                'selections': remapped,
                'specifyText': (raw['specifyText'] as String?) ?? '',
              };
            } else {
              loaded[q.id] = remapped;
            }
          }
          // ── End remap ────────────────────────────────────────────────────

          if (mounted) {
            setState(() {
              _answers.addAll(loaded);
              _rebuildQuestionsWithB1(preserveIndex: false);
              _restoreNavStateIfAvailable();
            });
          }
        }
      }
      if (mounted) {
        setState(() {
          _isLoadingAnswers = false;
          if (_isReadOnly) {
            _isReviewMode = true;
          }
        });
      }
    } catch (e) {
      debugPrint('_loadExistingAnswers error (surveyId=$_currentSurveyId): $e');
      // ── Supabase failed — try local DB ────────────────────────────────────
      if (mounted) {
        await _loadExistingAnswersFromLocal();
      }
    }
  }

  /// Loads existing answers from the local SQLite database.
  Future<void> _loadExistingAnswersFromLocal() async {
    final sourceSurveyId =
        (_currentSurveyId != null && _currentSurveyId!.isNotEmpty)
        ? _currentSurveyId!
        : (widget.surveyMode == 'resurvey'
              ? (widget.parentSurveyId ?? '')
              : '');
    try {
      Map<String, dynamic>? localRow;
      if (sourceSurveyId.isNotEmpty) {
        localRow = await LocalDatabaseService.instance.getSurvey(
          sourceSurveyId,
        );
      } else if (widget.surveyMode != 'resurvey' &&
          widget.householdId.isNotEmpty) {
        final hhSurveys = await LocalDatabaseService.instance
            .getSurveysForHousehold(widget.householdId);
        for (final s in hhSurveys) {
          if ((s['status'] as String?) == 'draft') {
            localRow = s;
            final foundId = (s['survey_id'] ?? s['id']) as String?;
            if (foundId != null && foundId.isNotEmpty) {
              _currentSurveyId = foundId;
            }
            break;
          }
        }
      }
      if (localRow != null) {
        final responsesJson = localRow['responses_json'] as String? ?? '{}';
        final responses = jsonDecode(responsesJson);
        if (responses is Map) {
          final rawLoaded = <String, dynamic>{};
          responses.forEach((key, value) {
            if (key is String) rawLoaded[key] = value;
          });
          final loaded = PrivacyMaskUtils.transformAadhaarInResponses(
            rawLoaded,
            encrypt: false,
          );
          if (mounted) {
            setState(() {
              _answers.addAll(loaded);
              _rebuildQuestionsWithB1(preserveIndex: false);
              _restoreNavStateIfAvailable();
            });
          }
          debugPrint('[LocalDB] Answers loaded from local DB (offline).');
        }
      }
    } catch (e) {
      debugPrint('_loadExistingAnswersFromLocal error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAnswers = false;
          if (_isReadOnly) {
            _isReviewMode = true;
          }
        });
      }
    }
  }

  void _onAnswer(String questionId, dynamic value) {
    _answers[questionId] = value;

    // When Q-BASIC-01 (family size) changes, rebuild B.1 virtual questions.
    final fsq = _familySizeQuestion;
    if (fsq != null && questionId == fsq.id) {
      setState(() {
        _rebuildQuestionsWithB1(preserveIndex: true);
      });
      return;
    }

    // Rebuild root SurveyScreen for standard single-question cards or extra
    // dynamic questions rendered alongside specialized section widgets.
    if (!_isAnySpecializedModeActive ||
        _questions.any(
          (q) => q.id == questionId && _isExtraDynamicQuestion(q),
        )) {
      setState(() {});
    }
  }

  void _goNext() {
    if (_isReviewMode) return;
    final before = _currentNavSignature();
    _goNextInternal();
    if (_currentNavSignature() != before) {
      _scrollToTop();
    }
    if (!_isReadOnly) {
      _performSaveDraft(silent: true);
    }
  }

  void _goNextInternal() {
    if (_isReviewMode) return;

    // ── Section A (Respondent Details) mode: save data and advance to section after A ──
    if (_isASectionMode) {
      final isValid =
          _respondentDetailsKey.currentState?.validateAndSave() ?? true;
      if (!isValid) {
        Fluttertoast.showToast(
          msg: 'Please fill in all required fields in Section A',
        );
        return;
      }
      _respondentDetailsKey.currentState?.saveData();
      final afterAId = _sectionAfterA;
      if (afterAId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterAId);
        if (firstIdx >= 0) {
          setState(() {
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      // Fallback: first question whose sectionId != _aSectionId
      final nextIdx = _questions.indexWhere((q) => q.sectionId != _aSectionId);
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Section B (Household Profile) mode: save data and advance to section after B ──
    if (_isBSectionMode) {
      final isValid =
          _householdProfileKey.currentState?.validateAndSave() ?? true;
      if (!isValid) {
        Fluttertoast.showToast(
          msg: 'Please fill in all required fields in Section B',
        );
        return;
      }
      _householdProfileKey.currentState?.saveData();
      final afterBId = _sectionAfterB;
      if (afterBId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterBId);
        if (firstIdx >= 0) {
          setState(() {
            if (afterBId == _cSectionId) {
              _cSectionPageIndex = 0;
            }
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      // If Section C exists
      final cId = _cSectionId;
      if (cId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == cId);
        if (firstIdx >= 0) {
          setState(() {
            _cSectionPageIndex = 0;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      final nextIdx = _questions.indexWhere(
        (q) => q.sectionId != _bSectionId && q.sectionId != _aSectionId,
      );
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Section C (Land, Water, Assets, Livestock) mode ───────────
    if (_isCSectionMode) {
      final state = _householdAssetsKey.currentState;
      if (state != null) {
        if (!state.validateCurrentPage()) return;
        final currentPage = state.currentPage;
        if (currentPage < 2) {
          final nextPage = currentPage + 1;
          setState(() {
            _cSectionPageIndex = nextPage;
            state.goToPage(nextPage);
          });
          return;
        }
        state.saveData();
      }
      _cSectionPageIndex = 0;
      final afterCId = _sectionAfterC ?? _sectionAfterAssetMatrix;
      if (afterCId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterCId);
        if (firstIdx >= 0) {
          setState(() {
            _dSectionPageIndex = 0;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      final nextIdx = _questions.indexWhere(
        (q) =>
            q.sectionId != _cSectionId &&
            q.sectionId != _bSectionId &&
            q.sectionId != _aSectionId,
      );
      if (nextIdx >= 0) {
        setState(() {
          _dSectionPageIndex = 0;
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Section D33–D36 (Crop Pest & Disease) mode: advance to Section E ──
    if (_isPestSectionMode) {
      final eId = _eSectionId;
      final eIdx = eId != null
          ? _questions.indexWhere((q) => q.sectionId == eId)
          : -1;
      setState(() {
        _isPestSectionMode = false;
        _eSectionPageIndex = 0;
        _isLivestockSectionMode = true;
        if (eIdx >= 0) _currentQuestionIndex = eIdx;
      });
      return;
    }

    // ── Section F mode: advance to section after F ──────────────────────
    if (_isFSectionMode) {
      final fOrder = _fSectionDisplayOrder;
      int nextVisibleAfterF = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        final secOrder =
            (_orderedSections.firstWhere(
                  (s) => s['id'] == q.sectionId,
                  orElse: () => {'displayOrder': -1},
                )['displayOrder']
                as int?) ??
            -1;
        if (secOrder > fOrder && _isQuestionVisible(q)) {
          nextVisibleAfterF = i;
          break;
        }
      }
      if (nextVisibleAfterF >= 0) {
        setState(() {
          _isFSectionMode = false;
          _currentQuestionIndex = nextVisibleAfterF;
        });
        return;
      }
      if (_hasLSection) {
        setState(() {
          _isFSectionMode = false;
          _isLSectionMode = true;
        });
        return;
      }
      setState(() {
        _isFSectionMode = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section D (Agricultural Information / Cropping System) mode ───────
    if (_isDSectionMode) {
      final state = _agriculturalInfoKey.currentState;
      if (state != null) {
        if (!state.validateCurrentPage()) return;
        final currentPage = state.currentPage;
        if (currentPage < 2) {
          final nextPage = currentPage + 1;
          setState(() {
            _dSectionPageIndex = nextPage;
            state.goToPage(nextPage);
          });
          return;
        }
        state.saveData();
      }
      _dSectionPageIndex = 0;
      if (_currentSurveyId != null) {
        // Advance to D33–D36: Crop Pest & Disease Inventory before Section E
        setState(() {
          _isPestSectionMode = true;
        });
        return;
      }
      final eId = _eSectionId;
      final eIdx = eId != null
          ? _questions.indexWhere((q) => q.sectionId == eId)
          : -1;
      // Advance to canonical Section E: Livestock Inventory & Management
      setState(() {
        _eSectionPageIndex = 0;
        _isLivestockSectionMode = true;
        if (eIdx >= 0) _currentQuestionIndex = eIdx;
      });
      return;
    }

    // ── Section O (Extension), P (Financial), S (Operational Gap) modes ───
    if (_isExtSectionMode || _isFinSectionMode || _isOpGapSectionMode) {
      final curSecId = _isExtSectionMode
          ? _extSectionId
          : _isFinSectionMode
          ? _finSectionId
          : _opGapSectionId;
      final curOrder = _isExtSectionMode
          ? _extSectionDisplayOrder
          : _isFinSectionMode
          ? _finSectionDisplayOrder
          : _opGapSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != curSecId &&
            _sectionDisplayOrder(q.sectionId) > curOrder &&
            _isQuestionVisible(q)) {
          nextIdx = i;
          break;
        }
      }
      final nextOrder = nextIdx >= 0
          ? _sectionDisplayOrder(_questions[nextIdx].sectionId)
          : 999999;
      if (_qSectionId != null &&
          _qSectionDisplayOrder > curOrder &&
          _qSectionDisplayOrder <= nextOrder) {
        setState(() {
          _qSectionPageIndex = 0;
          _isQSectionModeFlag = true;
        });
        return;
      }
      if (_hasRSection &&
          _rSectionDisplayOrder > curOrder &&
          _rSectionDisplayOrder <= nextOrder) {
        setState(() => _isRSectionMode = true);
        return;
      }
      if (_hasTSection &&
          _tSectionDisplayOrder > curOrder &&
          _tSectionDisplayOrder <= nextOrder) {
        setState(() => _isTSectionMode = true);
        return;
      }
      if (nextIdx >= 0) {
        setState(() => _currentQuestionIndex = nextIdx);
        return;
      }
      setState(() => _isReviewMode = true);
      return;
    }

    // ── Section Q (Gender, Women & Youth Participation) mode ───────────────
    if (_isQSectionMode) {
      final state = _genderParticipationKey.currentState;
      final currentPage = state?.currentPage ?? _qSectionPageIndex;
      if (currentPage < 2) {
        final nextPage = currentPage + 1;
        setState(() {
          _qSectionPageIndex = nextPage;
          state?.goToPage(nextPage);
        });
        _scrollToTop();
        return;
      }
      _qSectionPageIndex = 0;
      final qId = _qSectionId;
      final qOrder = _qSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != qId) {
          final order = _sectionDisplayOrder(q.sectionId);
          if (order > qOrder && _isQuestionVisible(q)) {
            nextIdx = i;
            break;
          }
        }
      }
      final nextOrder = nextIdx >= 0
          ? _sectionDisplayOrder(_questions[nextIdx].sectionId)
          : 999999;
      if (_hasRSection &&
          _rSectionDisplayOrder > qOrder &&
          _rSectionDisplayOrder <= nextOrder) {
        setState(() {
          _isQSectionModeFlag = false;
          _isRSectionMode = true;
        });
        return;
      }
      if (_hasTSection &&
          _tSectionDisplayOrder > qOrder &&
          _tSectionDisplayOrder <= nextOrder) {
        setState(() {
          _isQSectionModeFlag = false;
          _isTSectionMode = true;
        });
        return;
      }
      if (nextIdx >= 0) {
        setState(() {
          _isQSectionModeFlag = false;
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isQSectionModeFlag = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section N (Government Schemes & Services) consolidated mode ────────
    if (_isNSchemeSectionMode) {
      final afterOId = _sectionAfterO;
      if (afterOId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterOId);
        if (firstIdx >= 0) {
          setState(() {
            _isOSectionMode = false;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      if (_hasPSection) {
        final pId = _pSectionId;
        if (pId != null) {
          final firstPIdx = _questions.indexWhere((q) => q.sectionId == pId);
          if (firstPIdx >= 0) {
            setState(() {
              _isOSectionMode = false;
              _currentQuestionIndex = firstPIdx;
            });
            return;
          }
        }
      }
      if (_hasRSection && _rSectionDisplayOrder > _oSectionDisplayOrder) {
        setState(() {
          _isOSectionMode = false;
          _isRSectionMode = true;
        });
        return;
      }
      setState(() {
        _isOSectionMode = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section M (Seed Production) mode: save data and advance to section after M ──
    if (_isSeedProductionSectionMode) {
      _seedProductionKey.currentState?.saveData();
      final mId = _mSectionId;
      final mOrder = _mSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != mId &&
            _sectionDisplayOrder(q.sectionId) > mOrder &&
            _isQuestionVisible(q)) {
          nextIdx = i;
          break;
        }
      }
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      if (_hasRSection && _rSectionDisplayOrder > mOrder) {
        setState(() => _isRSectionMode = true);
        return;
      }
      if (_hasSSSection && _sSectionDisplayOrder > mOrder) {
        setState(() => _isSSectionMode = true);
        return;
      }
      if (_hasTSection && _tSectionDisplayOrder > mOrder) {
        setState(() => _isTSectionMode = true);
        return;
      }
      if (_hasXSection && _xSectionDisplayOrder > mOrder) {
        setState(() => _isXSectionMode = true);
        return;
      }
      if (_hasYSection && _ySectionDisplayOrder > mOrder) {
        setState(() => _isYSectionMode = true);
        return;
      }
      if (_hasZSection && _zSectionDisplayOrder > mOrder) {
        setState(() => _isZSectionMode = true);
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Section L (Marketing of Farm Produce) mode ───────────────────────
    if (_isMarketingSectionMode) {
      final mId = _marketingSectionId;
      final mOrder = _marketingSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != mId) {
          final qOrder = _sectionDisplayOrder(q.sectionId);
          if (qOrder > mOrder && _isQuestionVisible(q)) {
            nextIdx = i;
            break;
          }
        }
      }
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      if (_hasRSection && _rSectionDisplayOrder > mOrder) {
        setState(() => _isRSectionMode = true);
        return;
      }
      if (_hasSSSection && _sSectionDisplayOrder > mOrder) {
        setState(() => _isSSectionMode = true);
        return;
      }
      if (_hasTSection && _tSectionDisplayOrder > mOrder) {
        setState(() => _isTSectionMode = true);
        return;
      }
      if (_hasXSection && _xSectionDisplayOrder > mOrder) {
        setState(() => _isXSectionMode = true);
        return;
      }
      if (_hasYSection && _ySectionDisplayOrder > mOrder) {
        setState(() => _isYSectionMode = true);
        return;
      }
      if (_hasZSection && _zSectionDisplayOrder > mOrder) {
        setState(() => _isZSectionMode = true);
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Asset Matrix mode: save data and advance to C-10 Livestock ────────
    if (_isAssetMatrixMode) {
      _assetMatrixKey.currentState?.saveData();
      setState(() {
        _isAssetMatrixMode = false;
        _isLivestockSectionMode = true;
      });
      return;
    }

    // ── Section E Livestock mode: advance sub-pages (E1–E2 -> E3–E13), then Section F ─────
    if (_isLivestockSectionMode) {
      final state = _livestockSectionKey.currentState;
      final currentPage = state?.currentPage ?? _eSectionPageIndex;
      if (currentPage < 1) {
        final nextPage = currentPage + 1;
        setState(() {
          _eSectionPageIndex = nextPage;
          state?.goToPage(nextPage);
        });
        return;
      }
      state?.saveData();
      _eSectionPageIndex = 0;
      final fId = _fSectionId;
      int fIdx = fId != null
          ? _questions.indexWhere((q) => q.sectionId == fId)
          : -1;
      if (fIdx < 0) {
        for (int i = 0; i < _questions.length; i++) {
          final s = _orderedSections.firstWhere(
            (sec) => sec['id'] == _questions[i].sectionId,
            orElse: () => {'displayOrder': -1, 'code': ''},
          );
          final code = (s['code'] as String? ?? '').toUpperCase();
          final order = s['displayOrder'] as int? ?? -1;
          if (code == 'F' || code == 'SEC-F' || order == 6) {
            fIdx = i;
            break;
          }
        }
      }
      if (fIdx >= 0) {
        setState(() {
          _isLivestockSectionMode = false;
          _currentQuestionIndex = fIdx;
        });
        return;
      }
      setState(() {
        _isLivestockSectionMode = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section F (Climate Change) mode: save data and advance to section after F ──
    if (_isClimateSectionMode) {
      _climateChangeKey.currentState?.saveData();
      final fId = _fSectionId;
      final fOrder = _fSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != fId && _sectionDisplayOrder(q.sectionId) > fOrder) {
          nextIdx = i;
          break;
        }
      }
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Section G (Organic & Natural Farming) mode: save data and advance to section after G ──
    if (_isOrganicSectionMode) {
      _organicFarmingKey.currentState?.saveData();
      final gId = _gSectionId;
      final gOrder = _gSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != gId && _sectionDisplayOrder(q.sectionId) > gOrder) {
          nextIdx = i;
          break;
        }
      }
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Section H (ITK) mode: validate, save data and advance to section after H ──
    if (_isItkSectionMode) {
      if (!(_itkSectionKey.currentState?.validate() ?? true)) return;
      _itkSectionKey.currentState?.saveData();
      final hId = _hSectionId;
      final hOrder = _hSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != hId && _sectionDisplayOrder(q.sectionId) > hOrder) {
          nextIdx = i;
          break;
        }
      }
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Section I (Processing & Value Addition) mode: save data and advance to section after I ──
    if (_isProcessingSectionMode) {
      _processingSectionKey.currentState?.saveData();
      final iId = _iSectionId;
      final iOrder = _iSectionDisplayOrder;
      int nextIdx = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q.sectionId != iId && _sectionDisplayOrder(q.sectionId) > iOrder) {
          nextIdx = i;
          break;
        }
      }
      final nextOrder = nextIdx >= 0
          ? _sectionDisplayOrder(_questions[nextIdx].sectionId)
          : 999999;
      if (_hasKSection &&
          _kSectionDisplayOrder > iOrder &&
          _kSectionDisplayOrder <= nextOrder) {
        setState(() {
          _isKSectionMode = true;
        });
        return;
      }
      if (nextIdx >= 0) {
        setState(() {
          _currentQuestionIndex = nextIdx;
        });
        return;
      }
      setState(() {
        _isReviewMode = true;
      });
      return;
    }

    // ── Q9 Cropping Pattern mode: save data and advance to section after D ─
    if (_isCroppingPatternMode) {
      _croppingPatternKey.currentState?.saveData();
      final afterDId = _sectionAfterD;
      // ── TEMPORARY DIAGNOSTIC ──────────────────────────────────────────────
      debugPrint('=== D NEXT DEBUG ===');
      debugPrint('afterDId: $afterDId');
      debugPrint('has O section: $_hasOSection');
      debugPrint('O section id: $_oSectionId');
      debugPrint('has P section: $_hasPSection');
      debugPrint('P section id: $_pSectionId');
      if (afterDId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterDId);
        debugPrint('first question index after D: $firstIdx');
        if (firstIdx >= 0) {
          debugPrint('  questionText: ${_questions[firstIdx].questionText}');
          debugPrint('  sectionId: ${_questions[firstIdx].sectionId}');
        }
      }
      // ── END TEMPORARY DIAGNOSTIC ──────────────────────────────────────────
      if (afterDId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterDId);
        if (firstIdx >= 0) {
          setState(() {
            _isCroppingPatternMode = false;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      // No section after D — check if E/F/L/K sections exist
      if (_hasPestSection) {
        setState(() {
          _isCroppingPatternMode = false;
          _isPestSectionMode = true;
        });
        return;
      }
      if (_hasFSection) {
        setState(() {
          _isCroppingPatternMode = false;
          _isFSectionMode = true;
        });
        return;
      }
      if (_hasLSection) {
        setState(() {
          _isCroppingPatternMode = false;
          _isLSectionMode = true;
        });
        return;
      }
      setState(() {
        _isCroppingPatternMode = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section L mode: save data and advance to section after L ───────────
    if (_isLSectionMode) {
      // Auto-save Section L data when navigating away
      _lSectionKey.currentState?.saveData();
      final lOrder = _lSectionDisplayOrder;
      final afterLId = _sectionAfterL;
      if (afterLId != null) {
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterLId);
        if (firstIdx >= 0) {
          setState(() {
            _isLSectionMode = false;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      // Fallback: find the next visible question in any section after L
      for (int i = 0; i < _questions.length; i++) {
        if (_sectionDisplayOrder(_questions[i].sectionId) > lOrder &&
            _isQuestionVisible(_questions[i])) {
          setState(() {
            _isLSectionMode = false;
            _currentQuestionIndex = i;
          });
          return;
        }
      }
      setState(() {
        _isLSectionMode = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section R mode: advance to section after R (or review) ───────────
    if (_isRSectionMode) {
      final afterRId = _sectionAfterR;
      if (afterRId != null) {
        // Check specialized modes before falling back to raw DB questions
        final sId = _sSectionId;
        if (_hasSSSection && afterRId == sId) {
          setState(() {
            _isRSectionMode = false;
            _isSSectionMode = true;
          });
          return;
        }
        final tId = _tSectionId;
        if (_hasTSection && afterRId == tId) {
          setState(() {
            _isRSectionMode = false;
            _isTSectionMode = true;
          });
          return;
        }
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterRId);
        if (firstIdx >= 0) {
          setState(() {
            _isRSectionMode = false;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      // No section after R with questions — check if S comes after R
      if (_hasSSSection) {
        final rOrder = _rSectionDisplayOrder;
        final sOrder = _sSectionDisplayOrder;
        if (sOrder > rOrder) {
          setState(() {
            _isRSectionMode = false;
            _isSSectionMode = true;
          });
          return;
        }
      }
      // No section after R with questions — check if T comes after R
      if (_hasTSection) {
        final rOrder = _rSectionDisplayOrder;
        final tOrder = _tSectionDisplayOrder;
        if (tOrder > rOrder) {
          setState(() {
            _isRSectionMode = false;
            _isTSectionMode = true;
          });
          return;
        }
      }
      setState(() {
        _isRSectionMode = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section S mode: advance to section after S (or review) ───────────
    if (_isSSectionMode) {
      final afterSId = _sectionAfterS;
      if (afterSId != null) {
        final tId = _tSectionId;
        if (_hasTSection && afterSId == tId) {
          setState(() {
            _isSSectionMode = false;
            _isTSectionMode = true;
          });
          return;
        }
        final firstIdx = _questions.indexWhere((q) => q.sectionId == afterSId);
        if (firstIdx >= 0) {
          setState(() {
            _isSSectionMode = false;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      // No section after S with questions — check if T comes after S
      if (_hasTSection) {
        final sOrder = _sSectionDisplayOrder;
        final tOrder = _tSectionDisplayOrder;
        if (tOrder > sOrder) {
          setState(() {
            _isSSectionMode = false;
            _isTSectionMode = true;
          });
          return;
        }
      }
      setState(() {
        _isSSectionMode = false;
        _isReviewMode = true;
      });
      return;
    }

    // ── Section T / X / Y / Z modes: advance by strict display_order ─────
    void advanceAfterSectionOrder(
      int currentOrder,
      VoidCallback clearCurrentMode,
    ) {
      ({int index, int secOrder})? nextQ;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        final secOrder =
            (_orderedSections.firstWhere(
                  (s) => s['id'] == q.sectionId,
                  orElse: () => {'displayOrder': -1},
                )['displayOrder']
                as int?) ??
            -1;
        if (secOrder > currentOrder && _isQuestionVisible(q)) {
          if (nextQ == null || secOrder < nextQ.secOrder) {
            nextQ = (index: i, secOrder: secOrder);
          }
        }
      }

      ({int order, VoidCallback activate})? nextSpec;
      void considerSpec(bool enabled, int order, VoidCallback activate) {
        if (!enabled || order <= currentOrder) return;
        if (nextSpec == null || order < nextSpec!.order) {
          nextSpec = (order: order, activate: activate);
        }
      }

      considerSpec(_hasPSection, _pSectionDisplayOrder, () {
        _isPSectionMode = true;
      });
      considerSpec(_hasXSection, _xSectionDisplayOrder, () {
        _isXSectionMode = true;
      });
      considerSpec(_hasYSection, _ySectionDisplayOrder, () {
        _isYSectionMode = true;
      });
      considerSpec(_hasZSection, _zSectionDisplayOrder, () {
        _isZSectionMode = true;
      });

      if (nextQ != null &&
          (nextSpec == null || nextQ.secOrder < nextSpec!.order)) {
        setState(() {
          clearCurrentMode();
          _currentQuestionIndex = nextQ!.index;
        });
      } else if (nextSpec != null) {
        setState(() {
          clearCurrentMode();
          nextSpec!.activate();
        });
      } else {
        setState(() {
          clearCurrentMode();
          _isReviewMode = true;
        });
      }
    }

    if (_isTSectionMode) {
      advanceAfterSectionOrder(
        _tSectionDisplayOrder,
        () => _isTSectionMode = false,
      );
      return;
    }

    if (_isXSectionMode) {
      advanceAfterSectionOrder(
        _xSectionDisplayOrder,
        () => _isXSectionMode = false,
      );
      return;
    }

    if (_isYSectionMode) {
      advanceAfterSectionOrder(
        _ySectionDisplayOrder,
        () => _isYSectionMode = false,
      );
      return;
    }

    if (_isZSectionMode) {
      advanceAfterSectionOrder(
        _zSectionDisplayOrder,
        () => _isZSectionMode = false,
      );
      return;
    }

    // ── Registered specialized screens (O-SCHEME-MATRIX, P2-TRAINING-NEEDS, …) ──
    // Generic: if any registered specialized screen is currently active, delegate
    // its Next action to the registry entry. No hard-coded O/P logic here.
    for (final entry in _specializedScreenRegistry) {
      if (entry.isActive()) {
        entry.onNext();
        return;
      }
    }

    // ── Section J / K mode: advance to section after J ──────────────────────
    if (_isKSectionMode) {
      final kOrder = _kSectionDisplayOrder;
      final afterKId = _sectionAfterK;
      if (afterKId != null) {
        if (afterKId == _lSectionId && _hasLSection) {
          setState(() {
            _isKSectionMode = false;
            _isLSectionMode = true;
          });
          return;
        }
        final firstIdx = _questions.indexWhere(
          (q) => q.sectionId == afterKId && _isQuestionVisible(q),
        );
        if (firstIdx >= 0) {
          setState(() {
            _isKSectionMode = false;
            _currentQuestionIndex = firstIdx;
          });
          return;
        }
      }
      if (_hasLSection && _lSectionDisplayOrder > kOrder) {
        setState(() {
          _isKSectionMode = false;
          _isLSectionMode = true;
        });
        return;
      }
      int nextVisibleAfterK = -1;
      for (int i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        final secOrder = _sectionDisplayOrder(q.sectionId);
        if (secOrder > kOrder && _isQuestionVisible(q)) {
          nextVisibleAfterK = i;
          break;
        }
      }
      if (nextVisibleAfterK >= 0) {
        setState(() {
          _isKSectionMode = false;
          _currentQuestionIndex = nextVisibleAfterK;
        });
        return;
      }
      if (_hasRSection && _rSectionDisplayOrder > kOrder) {
        setState(() {
          _isKSectionMode = false;
          _isRSectionMode = true;
        });
        return;
      }
      if (_hasSSSection && _sSectionDisplayOrder > kOrder) {
        setState(() {
          _isKSectionMode = false;
          _isSSectionMode = true;
        });
        return;
      }
      if (_hasTSection && _tSectionDisplayOrder > kOrder) {
        setState(() {
          _isKSectionMode = false;
          _isTSectionMode = true;
        });
        return;
      }
      if (_hasXSection && _xSectionDisplayOrder > kOrder) {
        setState(() {
          _isKSectionMode = false;
          _isXSectionMode = true;
        });
        return;
      }
      if (_hasYSection && _ySectionDisplayOrder > kOrder) {
        setState(() {
          _isKSectionMode = false;
          _isYSectionMode = true;
        });
        return;
      }
      if (_hasZSection && _zSectionDisplayOrder > kOrder) {
        setState(() {
          _isKSectionMode = false;
          _isZSectionMode = true;
        });
        return;
      }
      setState(() {
        _isKSectionMode = false;
        _isReviewMode = true;
      });
      return;
    }

    final q = _questions[_currentQuestionIndex];
    if (_isQuestionVisible(q) && q.isRequired && !_canGoNext) {
      Fluttertoast.showToast(
        msg: 'This field is required before proceeding',
        backgroundColor: AppTheme.warning,
        textColor: Colors.white,
      );
      return;
    }
    int next = _currentQuestionIndex + 1;

    while (next < _questions.length && !_isQuestionVisible(_questions[next])) {
      next++;
    }

    if (next < _questions.length) {
      // Check Section L boundary: entering L section → enter L mode
      if (_hasLSection) {
        final lId = _lSectionId;
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        final nextSecId = _questions[next].sectionId;
        if (lId != null && nextSecId == lId && currentSecId != lId) {
          setState(() => _isLSectionMode = true);
          return;
        }
        // Skip through L questions if somehow we land inside L
        if (lId != null && currentSecId == lId) {
          final afterLId = _sectionAfterL;
          if (afterLId != null) {
            final firstAfterL = _questions.indexWhere(
              (q2) => q2.sectionId == afterLId,
            );
            if (firstAfterL >= 0) {
              setState(() => _currentQuestionIndex = firstAfterL);
              return;
            }
          }
          setState(() => _isReviewMode = true);
          return;
        }
      }
      // ── Registered specialized screens: trigger check ─────────────────────
      // Generic: if the current question is the trigger for any registered
      // specialized screen, activate that screen instead of advancing normally.
      // To add a new specialized screen, register it in _specializedScreenRegistry.
      for (final entry in _specializedScreenRegistry) {
        if (_questions[_currentQuestionIndex].id == entry.triggerQuestionId) {
          entry.activate();
          return;
        }
      }
      // Check Section K boundary: entering K section → enter K mode
      if (_hasKSection) {
        final kId = _kSectionId;
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        final nextSecId = _questions[next].sectionId;
        if (kId != null && nextSecId == kId && currentSecId != kId) {
          setState(() => _isKSectionMode = true);
          return;
        }
        // Skip through K questions if somehow we land inside K
        if (kId != null && currentSecId == kId) {
          // Find first question after K
          final afterKId = _sectionAfterK;
          if (afterKId != null) {
            final firstAfterK = _questions.indexWhere(
              (q2) => q2.sectionId == afterKId,
            );
            if (firstAfterK >= 0) {
              setState(() => _currentQuestionIndex = firstAfterK);
              return;
            }
          }
          setState(() => _isReviewMode = true);
          return;
        }
      }
      // Check Section C (Asset Matrix) boundary: after last C question → show Asset Matrix
      if (_hasAssetMatrixSection && !_isAssetMatrixMode) {
        final cSec = _orderedSections.firstWhere((s) {
          final c = s['code'] as String;
          return c == 'C' || c == 'SEC-C';
        }, orElse: () => <String, dynamic>{});
        final cSecId = cSec['id'] as String?;
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        final nextSecId = _questions[next].sectionId;
        // Trigger Asset Matrix when leaving Section C (current in C, next not in C)
        if (cSecId != null && currentSecId == cSecId && nextSecId != cSecId) {
          setState(() => _isAssetMatrixMode = true);
          return;
        }
      }
      // Check Section D (Cropping Pattern Q9) boundary: after last D question → show Q9 (only if Section D unified widget is not active)
      if (!_hasDSection &&
          _hasCroppingPatternSection &&
          !_isCroppingPatternMode) {
        final dSecId = _dSectionId;
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        final nextSecId = _questions[next].sectionId;
        if (dSecId != null && currentSecId == dSecId && nextSecId != dSecId) {
          setState(() => _isCroppingPatternMode = true);
          return;
        }
      }
      // Check Section E boundary
      if (_hasPestSection) {
        final beforeId = _sectionBeforePest;
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        final nextSecId = _questions[next].sectionId;
        if (beforeId != null &&
            currentSecId == beforeId &&
            nextSecId != beforeId) {
          setState(() => _isPestSectionMode = true);
          return;
        }
      }
      // Check Section F boundary (questions in SEC-F are marker-only; skip them)
      if (_hasFSection) {
        final beforeFId = _sectionBeforeF;
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        final nextSecId = _questions[next].sectionId;
        // Detect crossing into SEC-F question territory — enter F mode instead
        final fSec = _orderedSections.firstWhere((s) {
          final c = s['code'] as String;
          return c == 'F' || c == 'SEC-F';
        }, orElse: () => <String, dynamic>{});
        final fSecId = fSec['id'] as String?;
        if (fSecId != null && nextSecId == fSecId) {
          setState(() => _isFSectionMode = true);
          return;
        }
        // Also handle: leaving section before F when no F questions exist in DB
        if (beforeFId != null &&
            currentSecId == beforeFId &&
            nextSecId != beforeFId &&
            fSecId != null &&
            nextSecId != fSecId) {
          // next section skips F entirely — enter F mode first
          setState(() => _isFSectionMode = true);
          return;
        }
      }
      // Check Section R boundary: when leaving section before R → enter R mode.
      // R has no survey_questions, so we detect the boundary by display_order.
      if (_hasRSection && !_isRSectionMode) {
        final beforeRId = _sectionBeforeR;
        final currentSecId2 = _questions[_currentQuestionIndex].sectionId;
        if (beforeRId != null && currentSecId2 == beforeRId) {
          // We are at the last question of the section before R.
          // Check that next question is NOT in the section before R
          // (i.e. we are crossing a section boundary).
          final nextSecId2 = _questions[next].sectionId;
          if (nextSecId2 != beforeRId) {
            setState(() => _isRSectionMode = true);
            return;
          }
        }
      }
      // Check Section S boundary: when leaving section before S → enter S mode.
      if (_hasSSSection && !_isSSectionMode) {
        final beforeSId = _sectionBeforeS;
        final currentSecId3 = _questions[_currentQuestionIndex].sectionId;
        if (beforeSId != null && currentSecId3 == beforeSId) {
          final nextSecId3 = _questions[next].sectionId;
          if (nextSecId3 != beforeSId) {
            setState(() => _isSSectionMode = true);
            return;
          }
        }
      }
      // Check Section T boundary: when leaving section before T (or landing in T) → enter T mode.
      if (_hasTSection && !_isTSectionMode) {
        final beforeTId = _sectionBeforeT;
        final currentSecId4 = _questions[_currentQuestionIndex].sectionId;
        final nextSecId4 = _questions[next].sectionId;
        if ((beforeTId != null &&
                currentSecId4 == beforeTId &&
                nextSecId4 != beforeTId) ||
            nextSecId4 == _tSectionId) {
          setState(() => _isTSectionMode = true);
          return;
        }
      }
      // Check Section X boundary: when leaving section before X → enter X mode.
      if (_hasXSection && !_isXSectionMode) {
        final beforeXId = _sectionBeforeX;
        final currentSecId5 = _questions[_currentQuestionIndex].sectionId;
        if (beforeXId != null && currentSecId5 == beforeXId) {
          final nextSecId5 = _questions[next].sectionId;
          if (nextSecId5 != beforeXId) {
            setState(() => _isXSectionMode = true);
            return;
          }
        }
      }
      // Check Section Y boundary: when leaving section before Y → enter Y mode.
      if (_hasYSection && !_isYSectionMode) {
        final beforeYId = _sectionBeforeY;
        final currentSecIdY = _questions[_currentQuestionIndex].sectionId;
        if (beforeYId != null && currentSecIdY == beforeYId) {
          final nextSecIdY = _questions[next].sectionId;
          if (nextSecIdY != beforeYId) {
            setState(() => _isYSectionMode = true);
            return;
          }
        }
      }
      // Check Section Z boundary: when leaving section before Z → enter Z mode.
      if (_hasZSection && !_isZSectionMode) {
        final beforeZId = _sectionBeforeZ;
        final currentSecIdZ = _questions[_currentQuestionIndex].sectionId;
        if (beforeZId != null && currentSecIdZ == beforeZId) {
          final nextSecIdZ = _questions[next].sectionId;
          if (nextSecIdZ != beforeZId) {
            setState(() => _isZSectionMode = true);
            return;
          }
        }
      }
      setState(() => _currentQuestionIndex = next);
    } else {
      // No more questions in _questions
      // 1. Check if current question triggers any registered specialized screen (O, P, etc.)
      for (final entry in _specializedScreenRegistry) {
        if (_questions[_currentQuestionIndex].id == entry.triggerQuestionId) {
          entry.activate();
          return;
        }
      }

      final currentSecId = _questions[_currentQuestionIndex].sectionId;
      final currentSecOrder =
          (_orderedSections.firstWhere(
                (s) => s['id'] == currentSecId,
                orElse: () => {'displayOrder': -1},
              )['displayOrder']
              as int?) ??
          -1;

      // 2. Advance to the next specialized screen that comes strictly after currentSecOrder
      if (_hasPestSection &&
          _pestSectionDisplayOrder > currentSecOrder &&
          !_isPestSectionMode) {
        setState(() => _isPestSectionMode = true);
        return;
      }
      if (_hasFSection &&
          _fSectionDisplayOrder > currentSecOrder &&
          !_isFSectionMode) {
        setState(() => _isFSectionMode = true);
        return;
      }
      if (_hasKSection &&
          _kSectionDisplayOrder > currentSecOrder &&
          !_isKSectionMode) {
        setState(() => _isKSectionMode = true);
        return;
      }
      if (_hasLSection &&
          _lSectionDisplayOrder > currentSecOrder &&
          !_isLSectionMode) {
        setState(() => _isLSectionMode = true);
        return;
      }
      if (_hasRSection &&
          _rSectionDisplayOrder > currentSecOrder &&
          !_isRSectionMode) {
        setState(() => _isRSectionMode = true);
        return;
      }
      if (_hasSSSection &&
          _sSectionDisplayOrder > currentSecOrder &&
          !_isSSectionMode) {
        setState(() => _isSSectionMode = true);
        return;
      }
      if (_hasTSection &&
          _tSectionDisplayOrder > currentSecOrder &&
          !_isTSectionMode) {
        setState(() => _isTSectionMode = true);
        return;
      }
      if (_hasXSection &&
          _xSectionDisplayOrder > currentSecOrder &&
          !_isXSectionMode) {
        setState(() => _isXSectionMode = true);
        return;
      }
      if (_hasYSection &&
          _ySectionDisplayOrder > currentSecOrder &&
          !_isYSectionMode) {
        setState(() => _isYSectionMode = true);
        return;
      }
      if (_hasZSection &&
          _zSectionDisplayOrder > currentSecOrder &&
          !_isZSectionMode) {
        setState(() => _isZSectionMode = true);
        return;
      }

      // 3. All questions and specialized sections complete — proceed to Review
      setState(() => _isReviewMode = true);
    }
  }

  /// Navigates backward to the nearest preceding section (specialized or
  /// standard) whose display_order is strictly less than [currentOrder].
  /// Calls [clearCurrentMode] inside `setState` before activating the target
  /// section or setting `_currentQuestionIndex`.
  void _goToPreviousSectionBefore(
    int currentOrder,
    VoidCallback clearCurrentMode,
  ) {
    final prevSections =
        _orderedSections
            .where((s) => ((s['displayOrder'] as int?) ?? -1) < currentOrder)
            .toList()
          ..sort(
            (a, b) => ((b['displayOrder'] as int?) ?? -1).compareTo(
              (a['displayOrder'] as int?) ?? -1,
            ),
          );

    for (final sec in prevSections) {
      final secId = sec['id'] as String?;
      if (secId == null) continue;
      final secOrder = (sec['displayOrder'] as int?) ?? -1;

      if (_hasZSection && secOrder == _zSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isZSectionMode = true;
        });
        return;
      }
      if (_hasYSection && secOrder == _ySectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isYSectionMode = true;
        });
        return;
      }
      if (_hasXSection && secOrder == _xSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isXSectionMode = true;
        });
        return;
      }
      if (_hasPSection && secOrder == _pSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isPSectionMode = true;
        });
        return;
      }
      if (_hasTSection && secOrder == _tSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isTSectionMode = true;
        });
        return;
      }
      if (_hasSSSection && secOrder == _sSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isSSectionMode = true;
        });
        return;
      }
      if (_hasRSection && secOrder == _rSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isRSectionMode = true;
        });
        return;
      }
      if (_qSectionId != null && secOrder == _qSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _qSectionPageIndex = 2;
          _isQSectionModeFlag = true;
        });
        return;
      }
      if (_hasLSection && secId == _lSectionId) {
        setState(() {
          clearCurrentMode();
          _isLSectionMode = true;
        });
        return;
      }
      if (_hasKSection && secId == _kSectionId) {
        setState(() {
          clearCurrentMode();
          _isKSectionMode = true;
        });
        return;
      }
      if (_hasFSection && secId == _fSectionId) {
        setState(() {
          clearCurrentMode();
          _isFSectionMode = true;
        });
        return;
      }
      if (_hasPestSection && secOrder == _pestSectionDisplayOrder) {
        setState(() {
          clearCurrentMode();
          _isPestSectionMode = true;
        });
        return;
      }

      int lastIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        if (_questions[i].sectionId == secId &&
            _isQuestionVisible(_questions[i])) {
          lastIdx = i;
          break;
        }
      }
      if (lastIdx >= 0) {
        setState(() {
          clearCurrentMode();
          if (_hasDSection && secId == _dSectionId) {
            _dSectionPageIndex = 2;
          } else if (_hasCSection && secId == _cSectionId) {
            _cSectionPageIndex = 2;
          } else if (_hasOSection && secId == _oSectionId) {
            _isOSectionMode = true;
          } else if (_questions[lastIdx].id == _kLastPQuestionId) {
            _isPSectionMode = true;
          }
          _currentQuestionIndex = lastIdx;
        });
        return;
      }
    }

    setState(() {
      clearCurrentMode();
      _currentQuestionIndex = 0;
    });
  }

  void _goPrev() {
    final before = _currentNavSignature();
    _goPrevInternal();
    if (_currentNavSignature() != before) {
      _scrollToTop();
    }
  }

  void _goPrevInternal() {
    if (_isReviewMode) {
      // Going back from review: find the last logical screen before review.
      // Walk _orderedSections in reverse display_order to find the last
      // section that is either a specialized screen or has visible questions.
      //
      // Helper: returns true when there are visible questions in any section
      // whose display_order is strictly greater than [afterOrder].
      bool hasVisibleQuestionsAfterOrder(int afterOrder) {
        for (final q in _questions) {
          if (!_isQuestionVisible(q)) continue;
          final secOrder =
              (_orderedSections.firstWhere(
                    (s) => s['id'] == q.sectionId,
                    orElse: () => {'displayOrder': -1},
                  )['displayOrder']
                  as int?) ??
              -1;
          if (secOrder > afterOrder) return true;
        }
        return false;
      }

      // Check Section Z first (it is the last specialized section).
      if (_hasZSection) {
        final zOrder = _zSectionDisplayOrder;
        if (!hasVisibleQuestionsAfterOrder(zOrder)) {
          setState(() {
            _isReviewMode = false;
            _isZSectionMode = true;
          });
          return;
        }
      }
      // Check Section Y (comes before Z).
      if (_hasYSection) {
        final yOrder = _ySectionDisplayOrder;
        if (!hasVisibleQuestionsAfterOrder(yOrder)) {
          setState(() {
            _isReviewMode = false;
            _isYSectionMode = true;
          });
          return;
        }
      }
      // Check Section X (comes after U).
      if (_hasXSection) {
        final xOrder = _xSectionDisplayOrder;
        if (!hasVisibleQuestionsAfterOrder(xOrder)) {
          setState(() {
            _isReviewMode = false;
            _isXSectionMode = true;
          });
          return;
        }
      }
      // Check Section U (comes after T).
      if (_hasPSection) {
        final pOrder = _pSectionDisplayOrder;
        if (!hasVisibleQuestionsAfterOrder(pOrder)) {
          setState(() {
            _isReviewMode = false;
            _isPSectionMode = true;
          });
          return;
        }
      }
      // Check Section T (comes after S).
      if (_hasTSection) {
        final tOrder = _tSectionDisplayOrder;
        if (!hasVisibleQuestionsAfterOrder(tOrder)) {
          setState(() {
            _isReviewMode = false;
            _isTSectionMode = true;
          });
          return;
        }
      }
      // Check Section S (comes after R).
      if (_hasSSSection) {
        final sOrder = _sSectionDisplayOrder;
        if (!hasVisibleQuestionsAfterOrder(sOrder)) {
          setState(() {
            _isReviewMode = false;
            _isSSectionMode = true;
          });
          return;
        }
      }
      // Check Section R — it has no survey_questions so it cannot be
      // detected via the registry's trigger-question mechanism.
      if (_hasRSection) {
        final rOrder = _rSectionDisplayOrder;
        if (!hasVisibleQuestionsAfterOrder(rOrder)) {
          setState(() {
            _isReviewMode = false;
            _isRSectionMode = true;
          });
          return;
        }
      }
      // Registered specialized screens (O, P, …) are checked generically.
      // Check in reverse registry order (last registered = last in sequence).
      final registry = _specializedScreenRegistry;
      for (int i = registry.length - 1; i >= 0; i--) {
        final entry = registry[i];
        // Determine if this specialized screen is the last thing before review.
        // It is "last" when there are no normal questions after its trigger question
        // that belong to a section after the trigger's section.
        final triggerIdx = _questions.indexWhere(
          (q) => q.id == entry.triggerQuestionId,
        );
        if (triggerIdx < 0) continue;
        // Check if any visible question exists after the trigger question
        bool hasQuestionsAfterTrigger = false;
        for (int j = triggerIdx + 1; j < _questions.length; j++) {
          if (_isQuestionVisible(_questions[j])) {
            hasQuestionsAfterTrigger = true;
            break;
          }
        }
        if (!hasQuestionsAfterTrigger) {
          // This specialized screen is the last thing before review
          setState(() {
            _isReviewMode = false;
            entry.activate();
          });
          return;
        }
      }
      if (_hasLSection) {
        // Check if L is the last section (no section after L)
        final afterLId = _sectionAfterL;
        if (afterLId == null) {
          setState(() {
            _isReviewMode = false;
            _isLSectionMode = true;
          });
          return;
        }
        // If there are sections after L, fall through to normal handling
      }
      if (_hasFSection) {
        setState(() {
          _isReviewMode = false;
          _isFSectionMode = true;
        });
        return;
      }
      if (_hasPestSection) {
        setState(() {
          _isReviewMode = false;
          _isPestSectionMode = true;
        });
        return;
      }
      // Check if last question before review is in K section
      if (_hasKSection) {
        final kId = _kSectionId;
        if (kId != null) {
          final afterKId = _sectionAfterK;
          // If there's no section after K, K is the last section before review
          if (afterKId == null) {
            setState(() {
              _isReviewMode = false;
              _isKSectionMode = true;
            });
            return;
          }
        }
      }
      setState(() => _isReviewMode = false);
      return;
    }

    // ── In Section O (Extension), P (Financial), S (Operational Gap) modes ──
    if (_isExtSectionMode || _isFinSectionMode || _isOpGapSectionMode) {
      final curOrder = _isExtSectionMode
          ? _extSectionDisplayOrder
          : _isFinSectionMode
          ? _finSectionDisplayOrder
          : _opGapSectionDisplayOrder;
      _goToPreviousSectionBefore(curOrder, () {});
      return;
    }

    // ── In Section Q (Gender, Women & Youth) mode ──────────────────
    if (_isQSectionMode) {
      final state = _genderParticipationKey.currentState;
      final currentPage = state?.currentPage ?? _qSectionPageIndex;
      if (currentPage > 0) {
        final prevPage = currentPage - 1;
        setState(() {
          _qSectionPageIndex = prevPage;
          state?.goToPage(prevPage);
        });
        _scrollToTop();
        return;
      }
      _qSectionPageIndex = 0;
      final qId = _qSectionId;
      final qOrder = _qSectionDisplayOrder;
      int prevIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        final q = _questions[i];
        if (q.sectionId != qId) {
          final order = _sectionDisplayOrder(q.sectionId);
          if (order < qOrder) {
            prevIdx = i;
            break;
          }
        }
      }
      if (prevIdx >= 0) {
        final prevQ = _questions[prevIdx];
        setState(() {
          _isQSectionModeFlag = false;
          _currentQuestionIndex = prevIdx;
          if (_hasLSection && prevQ.sectionId == _lSectionId) {
            _isLSectionMode = true;
          } else if (_hasOSection && prevQ.sectionId == _oSectionId) {
            _isOSectionMode = true;
          } else if (prevQ.id == _kLastPQuestionId) {
            _isPSectionMode = true;
          }
        });
        return;
      }
      setState(() {
        _isQSectionModeFlag = false;
        _currentQuestionIndex = 0;
      });
      return;
    }

    // ── In Section N (Government Schemes) consolidated mode ────────────────
    if (_isNSchemeSectionMode) {
      final oId = _oSectionId;
      final oOrder = _oSectionDisplayOrder;
      int prevIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        final q = _questions[i];
        if (q.sectionId != oId &&
            _sectionDisplayOrder(q.sectionId) < oOrder &&
            _isQuestionVisible(q)) {
          prevIdx = i;
          break;
        }
      }
      setState(() {
        _isOSectionMode = false;
        if (prevIdx >= 0) {
          _currentQuestionIndex = prevIdx;
        } else if (_currentQuestionIndex > 0) {
          _currentQuestionIndex = 0;
        }
      });
      return;
    }

    // ── In Section L (Produce Marketing) mode ─────────────────────
    if (_isMarketingSectionMode) {
      final mId = _marketingSectionId;
      final mOrder = _marketingSectionDisplayOrder;
      if (_hasLSection &&
          _lSectionDisplayOrder >= 0 &&
          _lSectionDisplayOrder < mOrder) {
        final hasQuestionsBetween = _questions.any((q) {
          final qo = _sectionDisplayOrder(q.sectionId);
          return qo > _lSectionDisplayOrder &&
              qo < mOrder &&
              _isQuestionVisible(q);
        });
        if (!hasQuestionsBetween) {
          setState(() => _isLSectionMode = true);
          return;
        }
      }
      int prevIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        final q = _questions[i];
        if (q.sectionId != mId) {
          final qOrder = _sectionDisplayOrder(q.sectionId);
          if (qOrder < mOrder) {
            prevIdx = i;
            break;
          }
        }
      }
      if (prevIdx >= 0) {
        final prevQ = _questions[prevIdx];
        setState(() {
          _isQSectionModeFlag = false;
          _currentQuestionIndex = prevIdx;
          if (_hasLSection && prevQ.sectionId == _lSectionId) {
            _isLSectionMode = true;
          } else if (_hasOSection && prevQ.sectionId == _oSectionId) {
            _isOSectionMode = true;
          } else if (prevQ.id == _kLastPQuestionId) {
            _isPSectionMode = true;
          }
        });
        return;
      }
      setState(() {
        _isQSectionModeFlag = false;
        _currentQuestionIndex = 0;
      });
      return;
    }

    // ── In Section D (Agricultural Information) mode ─────────────
    if (_isDSectionMode) {
      final state = _agriculturalInfoKey.currentState;
      final currentPage = state?.currentPage ?? _dSectionPageIndex;
      if (currentPage > 0) {
        final prevPage = currentPage - 1;
        setState(() {
          _dSectionPageIndex = prevPage;
          state?.goToPage(prevPage);
        });
        return;
      }
      // On page 0: go back to Section C!
      _agriculturalInfoKey.currentState?.saveData();
      final cId = _cSectionId;
      if (cId != null) {
        final cIdx = _questions.indexWhere((q) => q.sectionId == cId);
        if (cIdx >= 0) {
          setState(() {
            _cSectionPageIndex = 2;
            _currentQuestionIndex = cIdx;
          });
          return;
        }
      }
      setState(() {
        _currentQuestionIndex = 0;
      });
      return;
    }

    // ── In Section C (Land, Water, Assets, Livestock) mode ───────
    if (_isCSectionMode) {
      final state = _householdAssetsKey.currentState;
      final currentPage = state?.currentPage ?? _cSectionPageIndex;
      if (currentPage > 0) {
        final prevPage = currentPage - 1;
        setState(() {
          _cSectionPageIndex = prevPage;
          state?.goToPage(prevPage);
        });
        return;
      }
      // On page 0: go back to Section B!
      _householdAssetsKey.currentState?.saveData();
      final bId = _bSectionId;
      if (bId != null) {
        final bIdx = _questions.indexWhere((q) => q.sectionId == bId);
        if (bIdx >= 0) {
          setState(() {
            _currentQuestionIndex = bIdx;
          });
          return;
        }
      }
      setState(() {
        _currentQuestionIndex = 0;
      });
      return;
    }

    // ── In Asset Matrix mode: go back to last C question ──────────────────
    if (_isAssetMatrixMode) {
      final cSec = _orderedSections.firstWhere((s) {
        final c = s['code'] as String;
        return c == 'C' || c == 'SEC-C';
      }, orElse: () => <String, dynamic>{});
      final cSecId = cSec['id'] as String?;
      if (cSecId != null) {
        int lastCIdx = -1;
        for (int i = _questions.length - 1; i >= 0; i--) {
          if (_questions[i].sectionId == cSecId &&
              _isQuestionVisible(_questions[i])) {
            lastCIdx = i;
            break;
          }
        }
        if (lastCIdx >= 0) {
          setState(() {
            _isAssetMatrixMode = false;
            _currentQuestionIndex = lastCIdx;
          });
          return;
        }
      }
      // Fallback: go to section before C
      if (_hasBSection) {
        final bId = _bSectionId;
        final firstBIdx = _questions.indexWhere((q) => q.sectionId == bId);
        if (firstBIdx >= 0) {
          setState(() {
            _isAssetMatrixMode = false;
            _currentQuestionIndex = firstBIdx;
          });
          return;
        }
      }
      final beforeCId = _sectionBeforeAssetMatrix;
      if (beforeCId != null) {
        int lastIdx = -1;
        for (int i = _questions.length - 1; i >= 0; i--) {
          if (_questions[i].sectionId == beforeCId &&
              _isQuestionVisible(_questions[i])) {
            lastIdx = i;
            break;
          }
        }
        if (lastIdx >= 0) {
          setState(() {
            _isAssetMatrixMode = false;
            _currentQuestionIndex = lastIdx;
          });
          return;
        }
      }
      setState(() {
        _isAssetMatrixMode = false;
        _currentQuestionIndex = 0;
      });
      return;
    }

    // ── In Section B (Household Profile) mode: go back to Section A ──────────
    if (_isBSectionMode) {
      _householdProfileKey.currentState?.saveData();
      final aId = _aSectionId;
      if (aId != null) {
        final firstAIdx = _questions.indexWhere((q) => q.sectionId == aId);
        if (firstAIdx >= 0) {
          setState(() {
            _currentQuestionIndex = firstAIdx;
          });
          return;
        }
      }
      setState(() {
        _currentQuestionIndex = 0;
      });
      return;
    }

    // ── In Section M (Seed Production) mode: go back to previous section ──
    if (_isSeedProductionSectionMode) {
      _seedProductionKey.currentState?.saveData();
      final mId = _mSectionId;
      final mOrder = _mSectionDisplayOrder;
      int prevIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        final q = _questions[i];
        if (q.sectionId != mId && _sectionDisplayOrder(q.sectionId) < mOrder) {
          prevIdx = i;
          break;
        }
      }
      setState(() {
        _currentQuestionIndex = prevIdx >= 0 ? prevIdx : 0;
      });
      return;
    }

    // ── In Section I (Processing & Value Addition) mode: go back to previous section ──
    if (_isProcessingSectionMode) {
      _processingSectionKey.currentState?.saveData();
      final iId = _iSectionId;
      final iOrder = _iSectionDisplayOrder;
      int prevIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        final q = _questions[i];
        if (q.sectionId != iId && _sectionDisplayOrder(q.sectionId) < iOrder) {
          prevIdx = i;
          break;
        }
      }
      setState(() {
        _currentQuestionIndex = prevIdx >= 0 ? prevIdx : 0;
      });
      return;
    }

    // ── In Section H (ITK) mode: go back to previous section ──
    if (_isItkSectionMode) {
      _itkSectionKey.currentState?.saveData();
      final hId = _hSectionId;
      final hOrder = _hSectionDisplayOrder;
      int prevIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        final q = _questions[i];
        if (q.sectionId != hId && _sectionDisplayOrder(q.sectionId) < hOrder) {
          prevIdx = i;
          break;
        }
      }
      setState(() {
        _currentQuestionIndex = prevIdx >= 0 ? prevIdx : 0;
      });
      return;
    }

    // ── In Section G (Organic & Natural Farming) mode: go back to previous section ──
    if (_isOrganicSectionMode) {
      _organicFarmingKey.currentState?.saveData();
      final gId = _gSectionId;
      final gOrder = _gSectionDisplayOrder;
      int prevIdx = -1;
      for (int i = _questions.length - 1; i >= 0; i--) {
        final q = _questions[i];
        if (q.sectionId != gId && _sectionDisplayOrder(q.sectionId) < gOrder) {
          prevIdx = i;
          break;
        }
      }
      setState(() {
        _currentQuestionIndex = prevIdx >= 0 ? prevIdx : 0;
      });
      return;
    }

    // ── In Section F (Climate Change) mode: go back to Section E ───────────
    if (_isClimateSectionMode) {
      _climateChangeKey.currentState?.saveData();
      setState(() {
        _eSectionPageIndex = 1;
        _isLivestockSectionMode = true;
      });
      return;
    }

    // ── In C-10 Livestock mode: go back to Asset Matrix ───────────────────
    // ── In Section E mode: step back sub-pages (E3–E13 -> E1–E2), then Section D ───
    if (_isLivestockSectionMode) {
      final state = _livestockSectionKey.currentState;
      final currentPage = state?.currentPage ?? _eSectionPageIndex;
      if (currentPage > 0) {
        final prevPage = currentPage - 1;
        setState(() {
          _eSectionPageIndex = prevPage;
          state?.goToPage(prevPage);
        });
        return;
      }
      _eSectionPageIndex = 0;
      if (_currentSurveyId != null) {
        setState(() {
          _isLivestockSectionMode = false;
          _isPestSectionMode = true;
        });
        return;
      }
      final dId = _dSectionId;
      final dIdx = dId != null
          ? _questions.indexWhere((q) => q.sectionId == dId)
          : -1;
      setState(() {
        _isLivestockSectionMode = false;
        _dSectionPageIndex = 2;
        if (dIdx >= 0) _currentQuestionIndex = dIdx;
      });
      return;
    }

    // ── In Q9 Cropping Pattern mode: go back to last D question ───────────
    if (_isCroppingPatternMode) {
      final dSecId = _dSectionId;
      if (dSecId != null) {
        int lastDIdx = -1;
        for (int i = _questions.length - 1; i >= 0; i--) {
          if (_questions[i].sectionId == dSecId &&
              _isQuestionVisible(_questions[i])) {
            lastDIdx = i;
            break;
          }
        }
        if (lastDIdx >= 0) {
          setState(() {
            _isCroppingPatternMode = false;
            _currentQuestionIndex = lastDIdx;
          });
          return;
        }
      }
      // Fallback: go to first question
      setState(() {
        _isCroppingPatternMode = false;
        _currentQuestionIndex = 0;
      });
      return;
    }

    // ── In Section X mode: go back to T or section before X ──────────────
    if (_isXSectionMode) {
      _goToPreviousSectionBefore(
        _xSectionDisplayOrder,
        () => _isXSectionMode = false,
      );
      return;
    }

    // ── In Section Y mode: go back to X or section before Y ──────────────
    if (_isYSectionMode) {
      _goToPreviousSectionBefore(
        _ySectionDisplayOrder,
        () => _isYSectionMode = false,
      );
      return;
    }

    // ── In Section Z mode: go back to Y or section before Z ──────────────
    if (_isZSectionMode) {
      _goToPreviousSectionBefore(
        _zSectionDisplayOrder,
        () => _isZSectionMode = false,
      );
      return;
    }

    // ── In Section T mode: go back to last question of section before T ────
    if (_isTSectionMode) {
      _goToPreviousSectionBefore(
        _tSectionDisplayOrder,
        () => _isTSectionMode = false,
      );
      return;
    }

    // ── In Section S mode: go back to last question of section before S ────
    if (_isSSectionMode) {
      _goToPreviousSectionBefore(
        _sSectionDisplayOrder,
        () => _isSSectionMode = false,
      );
      return;
    }

    // ── In Section R mode: go back to last question of section before R ────
    if (_isRSectionMode) {
      _goToPreviousSectionBefore(
        _rSectionDisplayOrder,
        () => _isRSectionMode = false,
      );
      return;
    }

    // ── In L section mode: go back to section before L ─────────────────────
    if (_isLSectionMode) {
      // Auto-save Section L data when navigating away
      _lSectionKey.currentState?.saveData();
      _goToPreviousSectionBefore(
        _lSectionDisplayOrder,
        () => _isLSectionMode = false,
      );
      return;
    }

    // ── Registered specialized screens: Prev delegation ──────────────────
    // Generic: if any registered specialized screen is currently active, delegate
    // its Prev action to the registry entry.
    for (final entry in _specializedScreenRegistry) {
      if (entry.isActive()) {
        entry.onPrev();
        return;
      }
    }

    // ── In K section mode: go back to section before K ─────────────────────
    if (_isKSectionMode) {
      _goToPreviousSectionBefore(
        _kSectionDisplayOrder,
        () => _isKSectionMode = false,
      );
      return;
    }

    // ── In F section mode: go back to E section or section before F ────────
    if (_isFSectionMode) {
      _goToPreviousSectionBefore(
        _fSectionDisplayOrder,
        () => _isFSectionMode = false,
      );
      return;
    }

    // ── In E section mode: go back to section before E ──────────────────
    if (_isPestSectionMode) {
      _goToPreviousSectionBefore(
        _pestSectionDisplayOrder,
        () => _isPestSectionMode = false,
      );
      return;
    }

    // ── At first question of section after R: go back into R mode ──────────
    if (_hasRSection) {
      final afterRId = _sectionAfterR;
      if (afterRId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterRId) {
          final firstVisibleInAfterR = _questions.indexWhere(
            (q) => q.sectionId == afterRId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterR == _currentQuestionIndex) {
            // Check if S is between R and afterR
            if (_hasSSSection) {
              final sOrder2 = _sSectionDisplayOrder;
              final rOrder2 = _rSectionDisplayOrder;
              final afterROrder2 =
                  (_orderedSections.firstWhere(
                        (s) => s['id'] == afterRId,
                        orElse: () => {'displayOrder': -1},
                      )['displayOrder']
                      as int?) ??
                  -1;
              if (sOrder2 > rOrder2 && sOrder2 < afterROrder2) {
                setState(() => _isSSectionMode = true);
                return;
              }
            }
            // Check if T is between R and afterR (beyond S)
            if (_hasTSection) {
              final tOrder = _tSectionDisplayOrder;
              final rOrder2 = _rSectionDisplayOrder;
              final afterROrder2 =
                  (_orderedSections.firstWhere(
                        (s) => s['id'] == afterRId,
                        orElse: () => {'displayOrder': -1},
                      )['displayOrder']
                      as int?) ??
                  -1;
              final sOrder2 = _sSectionDisplayOrder;
              if (tOrder > rOrder2 && tOrder < afterROrder2) {
                // Check if S is also between R and afterR
                if (sOrder2 > rOrder2 && sOrder2 < tOrder) {
                  setState(() => _isSSectionMode = true);
                } else {
                  setState(() => _isTSectionMode = true);
                }
                return;
              }
            }
            setState(() => _isRSectionMode = true);
            return;
          }
        }
      }
    }

    // ── At first question of section after S: go back into S mode ──────────
    if (_hasSSSection) {
      final afterSId = _sectionAfterS;
      if (afterSId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterSId) {
          final firstVisibleInAfterS = _questions.indexWhere(
            (q) => q.sectionId == afterSId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterS == _currentQuestionIndex) {
            // Check if T is between S and afterS
            if (_hasTSection) {
              final tOrder2 = _tSectionDisplayOrder;
              final sOrder2 = _sSectionDisplayOrder;
              final afterSOrder2 =
                  (_orderedSections.firstWhere(
                        (s) => s['id'] == afterSId,
                        orElse: () => {'displayOrder': -1},
                      )['displayOrder']
                      as int?) ??
                  -1;
              if (tOrder2 > sOrder2 && tOrder2 < afterSOrder2) {
                // Check if X is also between S and afterS
                if (_hasXSection) {
                  final xOrder2 = _xSectionDisplayOrder;
                  if (xOrder2 > tOrder2 && xOrder2 < afterSOrder2) {
                    setState(() => _isXSectionMode = true);
                    return;
                  }
                }
                setState(() => _isTSectionMode = true);
                return;
              }
            }
            // Check if X is between S and afterS
            if (_hasXSection) {
              final xOrder2 = _xSectionDisplayOrder;
              final sOrder2 = _sSectionDisplayOrder;
              final afterSOrder2 =
                  (_orderedSections.firstWhere(
                        (s) => s['id'] == afterSId,
                        orElse: () => {'displayOrder': -1},
                      )['displayOrder']
                      as int?) ??
                  -1;
              if (xOrder2 > sOrder2 && xOrder2 < afterSOrder2) {
                setState(() => _isXSectionMode = true);
                return;
              }
            }
            setState(() => _isSSectionMode = true);
            return;
          }
        }
      }
    }

    // ── At first question of section after T: go back into T mode ──────────
    if (_hasTSection) {
      final afterTId = _sectionAfterT;
      if (afterTId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterTId) {
          final firstVisibleInAfterT = _questions.indexWhere(
            (q) => q.sectionId == afterTId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterT == _currentQuestionIndex) {
            setState(() => _isTSectionMode = true);
            return;
          }
        }
      }
      final tId = _tSectionId;
      if (tId != null && _questions[_currentQuestionIndex].sectionId == tId) {
        setState(() => _isTSectionMode = true);
        return;
      }
    }

    // ── At first question of section after L: go back into L mode ──────────
    if (_hasLSection) {
      final afterLId = _sectionAfterL;
      if (afterLId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterLId) {
          final firstVisibleInAfterL = _questions.indexWhere(
            (q) => q.sectionId == afterLId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterL == _currentQuestionIndex) {
            setState(() => _isLSectionMode = true);
            return;
          }
        }
      }
      // Also: if we're somehow inside L questions, enter L mode
      final lId = _lSectionId;
      if (lId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == lId) {
          setState(() => _isLSectionMode = true);
          return;
        }
      }
    }

    // ── At first question of section after F: go back into F mode (or Pest mode) ──
    if (_hasFSection) {
      final fOrder = _fSectionDisplayOrder;
      final currentSecId = _questions[_currentQuestionIndex].sectionId;
      final currentSecOrder =
          (_orderedSections.firstWhere(
                (s) => s['id'] == currentSecId,
                orElse: () => {'displayOrder': -1},
              )['displayOrder']
              as int?) ??
          -1;

      if (currentSecOrder > fOrder && fOrder >= 0) {
        int firstVisibleAfterF = -1;
        for (int i = 0; i < _questions.length; i++) {
          final secOrder =
              (_orderedSections.firstWhere(
                    (s) => s['id'] == _questions[i].sectionId,
                    orElse: () => {'displayOrder': -1},
                  )['displayOrder']
                  as int?) ??
              -1;
          if (secOrder > fOrder && _isQuestionVisible(_questions[i])) {
            firstVisibleAfterF = i;
            break;
          }
        }
        if (firstVisibleAfterF == _currentQuestionIndex) {
          setState(() => _isFSectionMode = true);
          return;
        }
      }
    } else if (_hasPestSection) {
      final pestOrder = _pestSectionDisplayOrder;
      final currentSecId = _questions[_currentQuestionIndex].sectionId;
      final currentSecOrder =
          (_orderedSections.firstWhere(
                (s) => s['id'] == currentSecId,
                orElse: () => {'displayOrder': -1},
              )['displayOrder']
              as int?) ??
          -1;

      if (currentSecOrder > pestOrder && pestOrder >= 0) {
        int firstVisibleAfterPest = -1;
        for (int i = 0; i < _questions.length; i++) {
          final secOrder =
              (_orderedSections.firstWhere(
                    (s) => s['id'] == _questions[i].sectionId,
                    orElse: () => {'displayOrder': -1},
                  )['displayOrder']
                  as int?) ??
              -1;
          if (secOrder > pestOrder && _isQuestionVisible(_questions[i])) {
            firstVisibleAfterPest = i;
            break;
          }
        }
        if (firstVisibleAfterPest == _currentQuestionIndex) {
          setState(() => _isPestSectionMode = true);
          return;
        }
      }
    }

    // ── At first question of section after C: go back into Section C mode ──
    if (_hasCSection) {
      final afterCId = _sectionAfterC ?? _sectionAfterAssetMatrix;
      if (afterCId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterCId) {
          final firstVisibleInAfterC = _questions.indexWhere(
            (q) => q.sectionId == afterCId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterC == _currentQuestionIndex) {
            final cId = _cSectionId;
            final cIdx = cId != null
                ? _questions.indexWhere((q) => q.sectionId == cId)
                : -1;
            setState(() {
              _cSectionPageIndex = 2;
              if (cIdx >= 0) _currentQuestionIndex = cIdx;
            });
            return;
          }
        }
      }
    } else if (_hasAssetMatrixSection) {
      final afterCId = _sectionAfterAssetMatrix;
      if (afterCId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterCId) {
          final firstVisibleInAfterC = _questions.indexWhere(
            (q) => q.sectionId == afterCId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterC == _currentQuestionIndex) {
            setState(() {
              _eSectionPageIndex = 1;
              _isLivestockSectionMode = true;
            });
            return;
          }
        }
      }
    }

    // ── At first question of Section F: go back into Section E (Livestock) mode ─────────
    final fSecId = _fSectionId;
    if (fSecId != null) {
      final currentSecId = _questions[_currentQuestionIndex].sectionId;
      if (currentSecId == fSecId) {
        final firstVisibleInF = _questions.indexWhere(
          (q) => q.sectionId == fSecId && _isQuestionVisible(q),
        );
        if (firstVisibleInF == _currentQuestionIndex) {
          setState(() {
            _eSectionPageIndex = 1;
            _isLivestockSectionMode = true;
          });
          return;
        }
      }
    }

    // ── At first question of section after D: go back into Section D mode ─────────
    if (_hasDSection) {
      final afterDId = _sectionAfterD;
      if (afterDId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterDId) {
          final firstVisibleInAfterD = _questions.indexWhere(
            (q) => q.sectionId == afterDId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterD == _currentQuestionIndex) {
            // If Section F is active between D and afterD, go back into F mode
            if (_hasFSection) {
              final fOrder = _fSectionDisplayOrder;
              final dOrder = _dSectionDisplayOrder;
              final currentSecOrder =
                  (_orderedSections.firstWhere(
                        (s) => s['id'] == currentSecId,
                        orElse: () => {'displayOrder': -1},
                      )['displayOrder']
                      as int?) ??
                  -1;
              if (fOrder > dOrder && fOrder < currentSecOrder) {
                setState(() => _isFSectionMode = true);
                return;
              }
            }
            // If Section E (Pest) is active between D and afterD, go back into Pest mode
            if (_hasPestSection) {
              final pestOrder = _pestSectionDisplayOrder;
              final dOrder = _dSectionDisplayOrder;
              final currentSecOrder =
                  (_orderedSections.firstWhere(
                        (s) => s['id'] == currentSecId,
                        orElse: () => {'displayOrder': -1},
                      )['displayOrder']
                      as int?) ??
                  -1;
              if (pestOrder > dOrder && pestOrder < currentSecOrder) {
                setState(() => _isPestSectionMode = true);
                return;
              }
            }
            final dId = _dSectionId;
            final dIdx = dId != null
                ? _questions.indexWhere((q) => q.sectionId == dId)
                : -1;
            setState(() {
              _dSectionPageIndex = 1;
              if (dIdx >= 0) _currentQuestionIndex = dIdx;
            });
            return;
          }
        }
      }
    } else if (_hasCroppingPatternSection) {
      final afterDId = _sectionAfterD;
      if (afterDId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterDId) {
          final firstVisibleInAfterD = _questions.indexWhere(
            (q) => q.sectionId == afterDId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterD == _currentQuestionIndex) {
            setState(() => _isCroppingPatternMode = true);
            return;
          }
        }
      }
    }

    // ── At first question of section after E: go back into E mode ──────────
    if (_hasPestSection) {
      final afterId = _sectionAfterPest;
      if (afterId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterId) {
          final firstVisibleInAfter = _questions.indexWhere(
            (q) => q.sectionId == afterId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfter == _currentQuestionIndex) {
            setState(() => _isPestSectionMode = true);
            return;
          }
        }
      }
    }

    // ── At first question of section after K: go back into K mode ──────────
    if (_hasKSection) {
      final afterKId = _sectionAfterK;
      if (afterKId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == afterKId) {
          final firstVisibleInAfterK = _questions.indexWhere(
            (q) => q.sectionId == afterKId && _isQuestionVisible(q),
          );
          if (firstVisibleInAfterK == _currentQuestionIndex) {
            setState(() => _isKSectionMode = true);
            return;
          }
        }
      }
      // Also: if we're somehow inside K questions, enter K mode
      final kId = _kSectionId;
      if (kId != null) {
        final currentSecId = _questions[_currentQuestionIndex].sectionId;
        if (currentSecId == kId) {
          setState(() => _isKSectionMode = true);
          return;
        }
      }
    }

    // ── Registered specialized screens: at first question after trigger ────
    // Generic: if the current question immediately follows a registered
    // specialized screen's trigger question, activate that screen on Prev.
    for (final entry in _specializedScreenRegistry) {
      final triggerIdx = _questions.indexWhere(
        (q) => q.id == entry.triggerQuestionId,
      );
      if (triggerIdx < 0) continue;
      // Find the first visible question after the trigger
      int firstAfterTrigger = -1;
      for (int j = triggerIdx + 1; j < _questions.length; j++) {
        if (_isQuestionVisible(_questions[j])) {
          firstAfterTrigger = j;
          break;
        }
      }
      if (firstAfterTrigger == _currentQuestionIndex) {
        entry.activate();
        return;
      }
    }

    int prev = _currentQuestionIndex - 1;
    while (prev >= 0 && !_isQuestionVisible(_questions[prev])) {
      prev--;
    }
    if (prev >= 0) {
      final aId = _aSectionId;
      if (aId != null && _questions[prev].sectionId == aId) {
        final firstAIdx = _questions.indexWhere((q) => q.sectionId == aId);
        setState(
          () => _currentQuestionIndex = firstAIdx >= 0 ? firstAIdx : prev,
        );
        return;
      }
      setState(() => _currentQuestionIndex = prev);
    }
  }

  void _goToQuestion(int index) {
    setState(() {
      _currentQuestionIndex = index;
      _isReviewMode = false;
      _isPestSectionMode = false;
      _isFSectionMode = false;
      _isLSectionMode = false;
      _isOSectionMode = false;
      _isPSectionMode = false;
      _isQSectionModeFlag = false;
      _isRSectionMode = false;
      _isSSectionMode = false;
      _isTSectionMode = false;
      _isAssetMatrixMode = false;
      _isLivestockSectionMode = false;
      _isCroppingPatternMode = false;
      // If navigating to a K question, enter K mode
      if (_hasKSection) {
        final kId = _kSectionId;
        if (kId != null && _questions[index].sectionId == kId) {
          _isKSectionMode = true;
        } else {
          _isKSectionMode = false;
        }
      } else {
        _isKSectionMode = false;
      }
      // If navigating to an L question, enter L mode
      if (_hasLSection) {
        final lId = _lSectionId;
        if (lId != null && _questions[index].sectionId == lId) {
          _isLSectionMode = true;
        }
      }
    });
  }

  Set<String> get _customHandledSectionIds => <String?>{
    if (_hasASection) _aSectionId,
    if (_hasBSection) _bSectionId,
    if (_hasCSection || _hasAssetMatrixSection) _cSectionId,
    if (_hasDSection || _hasCroppingPatternSection) _dSectionId,
    if (_hasFSection || _hasPestSection) _eSectionId,
    _fSectionId,
    _gSectionId,
    _hSectionId,
    _iSectionId,
    _kSectionId,
    _lSectionId,
    _mSectionId,
    _marketingSectionId,
    if (_hasPSection) _pSectionId,
    _qSectionId,
    _extSectionId,
    _finSectionId,
    _opGapSectionId,
    if (_hasRSection) _rSectionId,
    if (_hasSSSection) _sSectionId,
    if (_hasTSection) _tSectionId,
    if (_hasXSection) _xSectionId,
    if (_hasYSection) _ySectionId,
    if (_hasZSection) _zSectionId,
  }.whereType<String>().toSet();

  List<MissingFieldItem> _computeMissingFields({bool includeOptional = false}) {
    final skippedIds = <String>{..._customHandledSectionIds};
    for (final q in _questions) {
      if (_customHandledSectionIds.contains(q.sectionId) &&
          _isExtraDynamicQuestion(q)) {
        skippedIds.remove(q.sectionId);
      }
    }
    return SurveyValidationHelper.findMissingFields(
      questions: _questions,
      answers: _answers,
      isQuestionVisible: _isQuestionVisible,
      skippedSectionIds: skippedIds,
      hasASection: _hasASection,
      hasBSection: _hasBSection,
      aSectionId: _aSectionId ?? '',
      orderedSections: _orderedSections,
      includeOptional: includeOptional,
    );
  }

  void _goToSectionByCode(String sectionCode) {
    final code = sectionCode.toUpperCase();
    final secMatch = _orderedSections.cast<Map<String, dynamic>?>().firstWhere(
      (s) => (s?['code'] ?? '').toString().toUpperCase() == code,
      orElse: () => null,
    );
    final secId = secMatch?['id']?.toString();
    if (secId != null && secId.isNotEmpty) {
      final qIdx = _questions.indexWhere(
        (q) => q.sectionId == secId && _isQuestionVisible(q),
      );
      if (qIdx >= 0) {
        _goToQuestion(qIdx);
        return;
      }
    }
    setState(() {
      _isReviewMode = false;
      _isXSectionMode = code == 'X';
      _isYSectionMode = code == 'Y';
      _isZSectionMode = code == 'Z';
      if (!_isXSectionMode &&
          !_isYSectionMode &&
          !_isZSectionMode &&
          _questions.isNotEmpty) {
        _currentQuestionIndex = 0;
      }
    });
  }

  Future<void> _submitSurvey() async {
    final missing = _computeMissingFields();

    if (missing.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Missing Required Fields (${missing.length})',
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: missing.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                          style: GoogleFonts.manrope(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                final first = missing.first;
                if (first.questionIndex != null && first.questionIndex! >= 0) {
                  _goToQuestion(first.questionIndex!);
                } else if (first.sectionCode != null) {
                  _goToSectionByCode(first.sectionCode!);
                }
              },
              child: const Text('Go to First Missing'),
            ),
          ],
        ),
      );
      return;
    }

    final optionalUnfilled = _computeMissingFields(
      includeOptional: true,
    ).where((item) => !item.isRequired).toList();
    if (optionalUnfilled.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Unfilled Fields (${optionalUnfilled.length})',
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'The following optional fields are not filled. You can fill them now or submit anyway:',
                    style: GoogleFonts.manrope(fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  ...optionalUnfilled.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.sectionTitle,
                            style: GoogleFonts.manrope(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.warning,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.fieldLabel,
                            style: GoogleFonts.manrope(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx, false);
                final first = optionalUnfilled.first;
                if (first.questionIndex != null && first.questionIndex! >= 0) {
                  _goToQuestion(first.questionIndex!);
                } else if (first.sectionCode != null) {
                  _goToSectionByCode(first.sectionCode!);
                }
              },
              child: const Text('Go to First Unfilled'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit Anyway'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    if (_isCorrectionMode && _currentSurveyId != null) {
      final reasonCtrl = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Correction Audit Reason'),
          content: TextField(
            controller: reasonCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Briefly describe what was corrected & why...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit Correction'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      _answers['_last_correction_reason'] = reasonCtrl.text.trim();
      _answers['_last_corrected_at'] = DateTime.now().toIso8601String();
      reasonCtrl.dispose();
    }

    setState(() => _isSubmitting = true);
    try {
      final client = SupabaseService.instance.client;
      final uid = SupabaseService.instance.currentUser?.id;
      if (uid == null) throw Exception('Not authenticated');

      // Determine the target status
      final targetStatus = 'submitted';

      // Offline submission fallback: queue locally and drain when online
      if (!ConnectivityService.instance.isOnline) {
        if (!LocalDatabaseService.instance.isAvailable) {
          throw Exception('Offline and local storage unavailable');
        }
        await _performLocalDraftSave(
          uid: uid,
          status: targetStatus,
          silent: true,
        );
        _refreshSyncStatus();
        if (mounted) setState(() => _isSubmitting = false);
        if (!mounted) return;
        Fluttertoast.showToast(
          msg: 'Offline: Survey queued for submission when online',
          backgroundColor: AppTheme.primary,
          textColor: Colors.white,
        );
        context.pop();
        return;
      }

      try {
        await SyncService.instance.uploadLocalImagesInPayload(_answers);
      } catch (_) {}

      final encryptedResponses = PrivacyMaskUtils.transformAadhaarInResponses(
        _answers,
        encrypt: true,
      );

      if (_currentSurveyId != null) {
        Map<String, dynamic>? oldSnapshot;
        if (_isCorrectionMode) {
          try {
            final prev = await client
                .from('surveys')
                .select('status, responses, updated_at, submitted_at')
                .eq('id', _currentSurveyId!)
                .maybeSingle();
            if (prev != null) {
              oldSnapshot = Map<String, dynamic>.from(prev);
            }
          } catch (_) {}
        }

        // Update existing survey
        await client
            .from('surveys')
            .update({
              'status': targetStatus,
              'responses': encryptedResponses,
              'submitted_at': DateTime.now().toIso8601String(),
              'last_survey_date': DateTime.now().toIso8601String().substring(
                0,
                10,
              ),
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', _currentSurveyId!);

        if (_isCorrectionMode || widget.surveyMode == 'edit') {
          try {
            await client.from('audit_log').insert({
              'table_name': 'surveys',
              'record_id': _currentSurveyId,
              'action': _isCorrectionMode ? 'CORRECTION_EDIT' : 'SURVEY_EDIT',
              if (oldSnapshot != null) 'old_data': oldSnapshot,
              'new_data': {
                if (_isCorrectionMode) ...{
                  'correction_reason': _answers['_last_correction_reason'],
                  'corrected_at': _answers['_last_corrected_at'],
                },
                'survey_round': widget.surveyRound,
                'updated_at': DateTime.now().toIso8601String(),
              },
              'performed_by': uid,
            });
          } catch (e) {
            debugPrint('Audit log insert skipped: $e');
          }
        }
      } else {
        // Create new survey and submit immediately
        _currentSurveyId = await _insertSurveyRow(client, uid, targetStatus);
        if (widget.surveyMode == 'resurvey' && _currentSurveyId != null) {
          try {
            await client.from('audit_log').insert({
              'table_name': 'surveys',
              'record_id': _currentSurveyId,
              'action': 'RESURVEY_CREATED',
              'new_data': {
                'survey_round': widget.surveyRound,
                'parent_survey_id': widget.parentSurveyId,
              },
              'performed_by': uid,
            });
          } catch (e) {
            debugPrint('Audit log resurvey insert skipped: $e');
          }
        }
      }
      _refreshSyncStatus();

      if (mounted) setState(() => _isSubmitting = false);

      if (!mounted) return;
      final msg = _isCorrectionMode
          ? 'Correction resubmitted for ${widget.householdName}'
          : 'Survey submitted for ${widget.householdName}';
      Fluttertoast.showToast(
        msg: msg,
        backgroundColor: AppTheme.success,
        textColor: Colors.white,
      );
      context.pop();
    } catch (e) {
      if (mounted) setState(() => _isSubmitting = false);
      Fluttertoast.showToast(
        msg: 'Failed to submit survey. Please try again.',
        backgroundColor: AppTheme.error,
        textColor: Colors.white,
      );
    }
  }

  void _saveDraft() {
    _performSaveDraft();
  }

  Future<void> _performSaveDraft({bool silent = false}) async {
    if (_isSavingDraft) return;
    setState(() => _isSavingDraft = true);

    final uid = SupabaseService.instance.currentUser?.id;
    if (uid == null) {
      if (mounted) setState(() => _isSavingDraft = false);
      if (!silent) {
        Fluttertoast.showToast(
          msg: 'Not authenticated. Please sign in again.',
          backgroundColor: AppTheme.error,
          textColor: Colors.white,
        );
      }
      return;
    }

    final isOnline = ConnectivityService.instance.isOnline;

    if (!isOnline) {
      // ── Offline path: save to local DB only ──────────────────────────────
      await _performLocalDraftSave(uid: uid, status: 'draft', silent: silent);
      return;
    }

    // ── Online path: save to Supabase, then mirror to local DB ───────────
    try {
      final client = SupabaseService.instance.client;

      // ── Flush all active specialized widgets to _answers before saving ───
      _respondentDetailsKey.currentState?.saveData();
      _householdProfileKey.currentState?.saveData();
      _householdAssetsKey.currentState?.saveData();
      _lSectionKey.currentState?.saveData();
      _assetMatrixKey.currentState?.saveData();
      _livestockSectionKey.currentState?.saveData();
      _croppingPatternKey.currentState?.saveData();
      _agriculturalInfoKey.currentState?.saveData();
      _answers[_kLastNavStateKey] = _captureNavState();

      // Persist locally first when surveyId is already known so closing the
      // app immediately after tapping Next never loses entered data.
      if (_currentSurveyId != null && _currentSurveyId!.isNotEmpty) {
        await _mirrorDraftToLocalDb(uid: uid, status: 'draft');
      }

      // ── DIAGNOSTIC LOGGING (temporary) ──────────────────────────────────
      final authUser = SupabaseService.instance.currentUser;
      String diagRole = 'UNKNOWN';
      try {
        final profileRow = await client
            .from('user_profiles')
            .select('role')
            .eq('id', authUser?.id ?? '')
            .maybeSingle();
        diagRole = profileRow?['role']?.toString() ?? 'NOT_FOUND';
      } catch (profileErr) {
        diagRole = 'ERROR: $profileErr';
      }
      debugPrint('══════════ SAVE DRAFT DIAGNOSTIC ══════════');
      debugPrint('auth.uid        = ${authUser?.id}');
      debugPrint('email           = ${authUser?.email}');
      debugPrint('role            = $diagRole');
      debugPrint('household_id    = ${widget.householdId}');
      debugPrint('agent_id        = $uid');
      debugPrint('currentSurveyId = $_currentSurveyId');
      debugPrint('════════════════════════════════════════════');
      // ── END DIAGNOSTIC LOGGING ───────────────────────────────────────────

      try {
        await SyncService.instance.uploadLocalImagesInPayload(_answers);
      } catch (_) {}

      final hasValidSurveyId =
          _currentSurveyId != null && _currentSurveyId!.isNotEmpty;

      if (hasValidSurveyId) {
        try {
          await client
              .from('surveys')
              .update({
                'responses': _answers,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', _currentSurveyId!);
        } catch (updateErr) {
          debugPrint('SAVE DRAFT ERROR (UPDATE path): $updateErr');
          rethrow;
        }
      } else {
        final existingQuery = _isCorrectionMode
            ? client
                  .from('surveys')
                  .select('id')
                  .eq('household_id', widget.householdId)
                  .eq('agent_id', uid)
                  .eq('status', 'correction_required')
                  .maybeSingle()
            : client
                  .from('surveys')
                  .select('id')
                  .eq('household_id', widget.householdId)
                  .eq('agent_id', uid)
                  .eq('status', 'draft')
                  .maybeSingle();

        final existing = await existingQuery;

        if (existing != null) {
          final existingId = existing['id'] as String?;
          if (existingId != null && existingId.isNotEmpty) {
            _currentSurveyId = existingId;
            try {
              await client
                  .from('surveys')
                  .update({
                    'responses': _answers,
                    'updated_at': DateTime.now().toIso8601String(),
                  })
                  .eq('id', _currentSurveyId!);
            } catch (updateErr2) {
              debugPrint(
                'SAVE DRAFT ERROR (UPDATE existing path): $updateErr2',
              );
              rethrow;
            }
          } else {
            debugPrint(
              'SAVE DRAFT: existing row has invalid id, falling through to INSERT',
            );
            if (_isCorrectionMode) {
              throw Exception(
                'Correction survey record not found. Please reload the household list.',
              );
            }
            final newId = await _insertSurveyRow(client, uid, 'draft');
            if (newId != null && newId.isNotEmpty) {
              _currentSurveyId = newId;
            }
          }
        } else {
          if (_isCorrectionMode) {
            throw Exception(
              'Correction survey record not found. Please reload the household list.',
            );
          }
          debugPrint(
            'SAVE DRAFT: Attempting INSERT with household_id=${widget.householdId}, agent_id=$uid',
          );
          try {
            final newId = await _insertSurveyRow(client, uid, 'draft');
            if (newId != null && newId.isNotEmpty) {
              _currentSurveyId = newId;
              debugPrint(
                'SAVE DRAFT: New survey created with id=$_currentSurveyId',
              );
            }
          } catch (insertErr) {
            debugPrint('SAVE DRAFT ERROR (INSERT path): $insertErr');
            rethrow;
          }
        }
      }

      if (mounted) setState(() => _isSavingDraft = false);

      // ── Mirror to local DB (dual-write) ───────────────────────────────────
      if (_currentSurveyId != null && _currentSurveyId!.isNotEmpty) {
        _respondentDetailsKey.currentState?.saveData();
        _householdProfileKey.currentState?.saveData();
        _householdAssetsKey.currentState?.saveData();
        _lSectionKey.currentState?.saveData();
        _assetMatrixKey.currentState?.saveData();
        _livestockSectionKey.currentState?.saveData();
        _croppingPatternKey.currentState?.saveData();
        _climateChangeKey.currentState?.saveData();
        _organicFarmingKey.currentState?.saveData();
        _itkSectionKey.currentState?.saveData();
        _processingSectionKey.currentState?.saveData();
        try {
          await _mirrorDraftToLocalDb(uid: uid, status: 'draft');
        } catch (mirrorErr) {
          debugPrint('[LocalDB] Dual-write mirror warning: $mirrorErr');
        }
        _agriculturalInfoKey.currentState?.saveData();
      }

      if (!silent) {
        Fluttertoast.showToast(
          msg: 'Draft saved — you can resume later',
          backgroundColor: AppTheme.primary,
          textColor: Colors.white,
        );
      }
      _refreshSyncStatus();
    } catch (e) {
      debugPrint('SAVE DRAFT FINAL CATCH: $e — attempting local fallback');
      // Fix 5: Remote save failed — fall back to local persistence and queue sync.
      if (LocalDatabaseService.instance.isAvailable) {
        try {
          // Generate a stable offline UUID if we don't have one yet.
          if (_currentSurveyId == null || _currentSurveyId!.isEmpty) {
            _currentSurveyId = const Uuid().v4();
          }
          _respondentDetailsKey.currentState?.saveData();
          _householdProfileKey.currentState?.saveData();
          _householdAssetsKey.currentState?.saveData();
          _lSectionKey.currentState?.saveData();
          _assetMatrixKey.currentState?.saveData();
          _livestockSectionKey.currentState?.saveData();
          _croppingPatternKey.currentState?.saveData();
          _agriculturalInfoKey.currentState?.saveData();

          await _mirrorDraftToLocalDb(uid: uid, status: 'draft');
          if (mounted) setState(() => _isSavingDraft = false);
          if (!silent) {
            Fluttertoast.showToast(
              msg:
                  'Server unavailable — draft saved locally and queued for sync',
              backgroundColor: AppTheme.warning,
              textColor: Colors.white,
            );
          }
          _refreshSyncStatus();
          return;
        } catch (localErr) {
          debugPrint('SAVE DRAFT LOCAL FALLBACK FAILED: $localErr');
        }
      }
      if (mounted) setState(() => _isSavingDraft = false);
      if (!silent) {
        Fluttertoast.showToast(
          msg: 'Failed to save draft. Please try again.',
          backgroundColor: AppTheme.error,
          textColor: Colors.white,
        );
      }
    }
  }

  /// Saves the draft to the local SQLite database only (offline path).
  Future<void> _performLocalDraftSave({
    required String uid,
    required String status,
    bool silent = false,
  }) async {
    if (!LocalDatabaseService.instance.isAvailable) {
      if (mounted) setState(() => _isSavingDraft = false);
      if (!silent) {
        Fluttertoast.showToast(
          msg: 'Offline: local storage unavailable. Cannot save draft.',
          backgroundColor: AppTheme.error,
          textColor: Colors.white,
        );
      }
      return;
    }

    try {
      // Generate a stable survey ID if we don't have one yet.
      // We use a proper UUID v4 so the ID is valid for Supabase's
      // surveys.id UUID column when the sync queue drains.
      // The same UUID is reused on every subsequent save for this session,
      // ensuring specialized records always reference the correct survey.
      if (_currentSurveyId == null || _currentSurveyId!.isEmpty) {
        _currentSurveyId = const Uuid().v4();
      }

      _respondentDetailsKey.currentState?.saveData();
      _householdProfileKey.currentState?.saveData();
      _householdAssetsKey.currentState?.saveData();
      _lSectionKey.currentState?.saveData();
      await _assetMatrixKey.currentState?.saveData();
      _livestockSectionKey.currentState?.saveData();
      _croppingPatternKey.currentState?.saveData();
      _agriculturalInfoKey.currentState?.saveData();
      _answers[_kLastNavStateKey] = _captureNavState();

      await _mirrorDraftToLocalDb(uid: uid, status: status);
      if (mounted) setState(() => _isSavingDraft = false);
      if (!silent) {
        Fluttertoast.showToast(
          msg: 'Draft saved locally — will sync when online',
          backgroundColor: AppTheme.primary,
          textColor: Colors.white,
        );
      }
      _refreshSyncStatus();
    } catch (e) {
      debugPrint('_performLocalDraftSave error: $e');
      if (mounted) setState(() => _isSavingDraft = false);
      if (!silent) {
        Fluttertoast.showToast(
          msg: 'Failed to save draft locally.',
          backgroundColor: AppTheme.error,
          textColor: Colors.white,
        );
      }
    }
  }

  /// Writes the current _answers and survey metadata to local_surveys.
  /// Also enqueues a sync operation for the surveys table.
  /// Fire-and-forget — errors are logged but not surfaced to the user.

  Future<String?> _insertSurveyRow(
    dynamic client,
    String uid,
    String status,
  ) async {
    final encryptedResponses = PrivacyMaskUtils.transformAadhaarInResponses(
      _answers,
      encrypt: true,
    );
    final basePayload = <String, dynamic>{
      'household_id': widget.householdId,
      'agent_id': uid,
      'status': status,
      'responses': encryptedResponses,
      'last_survey_date': DateTime.now().toIso8601String().substring(0, 10),
    };
    try {
      final inserted = await client
          .from('surveys')
          .insert({
            ...basePayload,
            'survey_round': widget.surveyRound,
            if (widget.parentSurveyId != null)
              'parent_survey_id': widget.parentSurveyId,
          })
          .select('id')
          .single();
      return inserted['id'] as String?;
    } catch (_) {
      // Fallback if longitudinal columns migration hasn't been applied yet
      final inserted = await client
          .from('surveys')
          .insert(basePayload)
          .select('id')
          .single();
      return inserted['id'] as String?;
    }
  }

  Future<void> _mirrorDraftToLocalDb({
    required String uid,
    required String status,
  }) async {
    if (!LocalDatabaseService.instance.isAvailable) {
      throw Exception('Local database is unavailable.');
    }

    final surveyId = _currentSurveyId;
    if (surveyId == null || surveyId.isEmpty) {
      throw Exception('Survey ID is missing.');
    }

    final encryptedResponses = PrivacyMaskUtils.transformAadhaarInResponses(
      _answers,
      encrypt: true,
    );
    final responsesJson = jsonEncode(encryptedResponses);

    await LocalDatabaseService.instance.upsertSurvey(
      surveyId: surveyId,
      householdId: widget.householdId,
      agentId: uid,
      status: status,
      responsesJson: responsesJson,
      surveyRound: widget.surveyRound,
      parentSurveyId: widget.parentSurveyId,
    );

    final operationId = 'survey_${surveyId}_draft';
    final latestPayload = jsonEncode({
      'id': surveyId,
      'household_id': widget.householdId,
      'agent_id': uid,
      'status': status,
      'survey_round': widget.surveyRound,
      if (widget.parentSurveyId != null)
        'parent_survey_id': widget.parentSurveyId,
      'responses': encryptedResponses,
      'updated_at': DateTime.now().toIso8601String(),
    });

    await LocalDatabaseService.instance.enqueueSyncOperation(
      operationId: operationId,
      targetTable: 'surveys',
      operationType: 'upsert',
      surveyId: surveyId,
      householdId: widget.householdId,
      recordId: surveyId,
      payloadJson: latestPayload,
    );

    await LocalDatabaseService.instance.updatePendingSyncPayload(
      operationId: operationId,
      payloadJson: latestPayload,
    );

    // Verify that the saved answers can be read back from SQLite.
    final savedRow = await LocalDatabaseService.instance.getSurvey(surveyId);

    if (savedRow == null || savedRow['responses_json'] != responsesJson) {
      throw Exception('Local draft verification failed.');
    }

    debugPrint('[LocalDB] Draft saved and verified (surveyId=$surveyId).');
  }

  /// Returns true if the question should be shown to the user.
  ///
  /// For B.1 virtual migration-reason questions, visibility is determined
  /// by the corresponding member's LIVING_STATUS answer being "No".
  ///
  /// For all other questions, the standard DB-driven conditional logic applies.
  bool _isQuestionVisible(SurveyQuestion q) {
    // B.1 migration reason: conditional on LIVING_STATUS = "No"
    if (q.id.startsWith('B1_M') && q.id.endsWith('_MIGRATION_REASON')) {
      final memberPrefix = q.id.replaceAll('_MIGRATION_REASON', '');
      final livingStatusAnswer = _answers['${memberPrefix}_LIVING_STATUS'];
      if (livingStatusAnswer == null) return false;
      return livingStatusAnswer.toString().trim().toLowerCase() == 'no';
    }

    final parentId = q.conditionalOnQuestionId;
    final requiredValue = q.conditionalOnValue;
    if (parentId == null || parentId.isEmpty) return true;
    if (requiredValue == null || requiredValue.isEmpty) return true;
    final parentAnswer = _answers[parentId];
    if (parentAnswer == null) return false;
    final parentStr = parentAnswer.toString().trim().toLowerCase();
    return parentStr == requiredValue.trim().toLowerCase();
  }

  /// Resolves the set of enterprise codes practiced based on Sections D, E, and I.
  Set<String> _resolvePracticingEnterprises() {
    final Set<String> practicing = {};

    // 1. Check Section D (Agriculture & Cropping)
    final dPractices =
        _answers['D2_farming_practices'] ?? _answers['farming_practices'];
    final dominant =
        (_answers['D3_dominant_farming_system'] ??
                _answers['dominant_farming_system'])
            ?.toString()
            .toLowerCase() ??
        '';
    final cropsList =
        _answers['D11_crops_repeatable'] ?? _answers[kSectionDCropsKey];

    if (cropsList is List && cropsList.isNotEmpty) {
      practicing.add('crop_production');
      for (final crop in cropsList) {
        if (crop is Map) {
          final cName = (crop['crop_name'] ?? crop['cropName'] ?? '')
              .toString()
              .toLowerCase();
          final cCategory = (crop['category'] ?? '').toString().toLowerCase();
          if (cCategory.contains('horticulture') ||
              cCategory.contains('fruit') ||
              cCategory.contains('vegetable') ||
              cCategory.contains('spice') ||
              cName.contains('cardamom') ||
              cName.contains('ginger') ||
              cName.contains('orange') ||
              cName.contains('chilli')) {
            practicing.add('horticulture');
          }
        }
      }
    } else {
      if (dominant.contains('crop') || dominant.isNotEmpty) {
        practicing.add('crop_production');
      }
    }

    if (dominant.contains('horticulture') ||
        (dPractices is List &&
            dPractices.any(
              (p) => p.toString().toLowerCase().contains('horticulture'),
            ))) {
      practicing.add('horticulture');
    }

    if (dominant.contains('livestock') ||
        (dPractices is List &&
            dPractices.any(
              (p) => p.toString().toLowerCase().contains('livestock'),
            ))) {
      practicing.add('livestock');
    }

    if (dominant.contains('fish') ||
        (dPractices is List &&
            dPractices.any(
              (p) => p.toString().toLowerCase().contains('fish'),
            ))) {
      practicing.add('fishery');
    }

    // 2. Check Section E (Livestock)
    if (_livestockSectionKey.currentState != null) {
      practicing.addAll(
        _livestockSectionKey.currentState!.practicedLivestockEnterprises,
      );
    }

    // 3. Check Section I (Processing & Value Addition Interest)
    final iAnswer = _answers['I-01'] ?? _answers['Q-I-01'];
    if (iAnswer != null) {
      final iStr = iAnswer.toString().toLowerCase();
      if (iStr == 'yes' || iStr.contains('yes')) {
        practicing.add('food_processing');
      }
    }

    // 4. Check Section D3b (Household Enterprise Profile)
    final d3b = _answers['D3b_enterprises'];
    if (d3b is Map) {
      d3b.forEach((key, val) {
        if (val is Map) {
          final status = (val['status'] ?? '').toString().toLowerCase();
          if (status == 'practicing' || status == 'seasonal') {
            final k = key.toString().toLowerCase();
            if (k.contains('crop') ||
                k.contains('cereal') ||
                k.contains('millet') ||
                k.contains('pulse') ||
                k.contains('oilseed')) {
              practicing.add('crop_production');
            } else if (k.contains('horti') ||
                k.contains('fruit') ||
                k.contains('veg') ||
                k.contains('spice')) {
              practicing.add('horticulture');
            } else if (k.contains('dairy') ||
                k.contains('poultry') ||
                k.contains('goat') ||
                k.contains('pig') ||
                k.contains('livestock') ||
                k.contains('yak')) {
              practicing.add('livestock');
            } else if (k.contains('fish')) {
              practicing.add('fishery');
            } else if (k.contains('bee') ||
                k.contains('honey') ||
                k.contains('apiary')) {
              practicing.add('beekeeping');
            } else if (k.contains('mushroom')) {
              practicing.add('mushroom');
            } else if (k.contains('process') || k.contains('value')) {
              practicing.add('food_processing');
            } else if (k.contains('nursery')) {
              practicing.add('nursery');
            } else if (k.contains('market') || k.contains('trade')) {
              practicing.add('marketing_business');
            } else if (k.contains('agroforestry')) {
              practicing.add('agroforestry');
            } else if (k.contains('sericulture')) {
              practicing.add('sericulture');
            } else if (k.contains('forest') ||
                k.contains('ntfp') ||
                k.contains('bamboo') ||
                k.contains('medicinal')) {
              practicing.add('forest_based');
            } else if (k.contains('tourism') ||
                k.contains('homestay') ||
                k.contains('handicraft') ||
                k.contains('handloom') ||
                k.contains('input') ||
                k.contains('other')) {
              practicing.add('other_enterprises');
            }
          }
        }
      });
    }

    // 5. Check Section B1 (8.1.15 Secondary Skills)
    final members = _answers['b1_members'];
    if (members is List) {
      for (final m in members) {
        if (m is Map && m['secondary_skills'] is List) {
          for (final sk in (m['secondary_skills'] as List)) {
            final s = sk.toString().toLowerCase();
            if (s.contains('bee')) practicing.add('beekeeping');
            if (s.contains('mushroom')) practicing.add('mushroom');
            if (s.contains('food') || s.contains('process')) {
              practicing.add('food_processing');
            }
            if (s.contains('horti') || s.contains('nursery')) {
              practicing.add('horticulture');
            }
            if (s.contains('livestock') ||
                s.contains('dairy') ||
                s.contains('poultry')) {
              practicing.add('livestock');
            }
            if (s.contains('fish')) practicing.add('fishery');
          }
        }
      }
    }

    // 6. Check Section H (ITK) & Section M (Seed Production training interest)
    if (_answers['H-ITK-HOLDERS-DOCS'] != null || _answers['I-07'] != null) {
      practicing.add('crop_production');
    }
    final m4 = _answers['M-04'] ?? _answers['Q-M-04'];
    if (m4 != null && m4.toString().toLowerCase().contains('yes')) {
      practicing.add('crop_production');
    }
    final d36 = _answers['D36_ipm_training']?.toString().trim().toLowerCase();
    if (d36 == 'yes') {
      practicing.add('ipm');
      practicing.add('pest_management');
    }

    // 6. Check Section M (Seed Production) — link M1/M4 Yes to Training Matrix (Crop Production -> Improved seeds)
    final mSaved = _answers[kSeedProductionKey];
    if (mSaved is Map) {
      final m1 = (mSaved['M1_produces_seed'] ?? '').toString().toLowerCase();
      final m4 = (mSaved['M4_interested_training'] ?? '')
          .toString()
          .toLowerCase();
      if (m1 == 'yes' || m4 == 'yes') {
        practicing.add('crop_production');
      }
    }

    return practicing;
  }

  List<String> _resolveAvailableCropNames() {
    final names = <String>{};
    final crops =
        _answers['D11_crops_repeatable'] ?? _answers['D_crop_records'];
    if (crops is List) {
      for (final c in crops) {
        if (c is Map) {
          final name = c['crop_name']?.toString().trim() ?? '';
          if (name.isNotEmpty) names.add(name);
        }
      }
    }
    return names.toList()..sort();
  }

  List<String> _resolveAvailableProduceNames() {
    final names = <String>{};
    final crops =
        _answers['D11_crops_repeatable'] ?? _answers['D_crop_records'];
    if (crops is List) {
      for (final c in crops) {
        if (c is Map) {
          final name = c['crop_name']?.toString().trim() ?? '';
          if (name.isNotEmpty) names.add(name);
        }
      }
    }
    if (_livestockSectionKey.currentState != null) {
      names.addAll(
        _livestockSectionKey.currentState!.practicedLivestockEnterprises,
      );
    }
    return names.toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final theme = Theme.of(context);

    // Show loading spinner while questions are being fetched from DB
    if (_isLoadingQuestions) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(theme),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(
                        'Loading survey questions...',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show error state if questions failed to load
    if (_questionLoadError != null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(theme),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 48,
                          color: AppTheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _questionLoadError!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.manrope(
                            fontSize: 14,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _loadQuestionsFromDb,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(
                            'Retry',
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show loading spinner while existing answers are being fetched
    if (_isLoadingAnswers) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(theme),
              const Expanded(child: Center(child: CircularProgressIndicator())),
            ],
          ),
        ),
      );
    }

    // Guard: if questions loaded but list is empty, show informative message
    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(theme),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 48,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No active questions found in the survey template.\n'
                          'Please contact your administrator to activate questions.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.manrope(
                            fontSize: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Determine if current question is a B.1 virtual question and extract member info
    final currentQ =
        _questions.isNotEmpty && _currentQuestionIndex < _questions.length
        ? _questions[_currentQuestionIndex]
        : null;
    final isB1Question = currentQ?.sectionId == _kB1SectionId;
    String? b1MemberLabel;
    if (isB1Question && currentQ != null) {
      // Extract member number from question ID (e.g. B1_M3_AGE → "Member 3")
      final idParts = currentQ.id.split('_');
      if (idParts.length >= 2) {
        final memberPart = idParts[1]; // e.g. "M3"
        if (memberPart.startsWith('M')) {
          final memberNum = memberPart.substring(1);
          b1MemberLabel = 'B.1 Household Composition — Member $memberNum';
        }
      }
    }

    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope(
      canPop: !isKeyboardOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (isKeyboardOpen) {
            FocusManager.instance.primaryFocus?.unfocus();
          }
          return;
        }
        if (!_isReadOnly && !_exitedViaAppBar) {
          _performSaveDraft(silent: true);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(theme),
              if (!_isReviewMode)
                SurveyProgressHeaderWidget(
                  currentSection: _currentSectionNumber,
                  totalSections: _totalSections,
                  sectionTitle: isB1Question && b1MemberLabel != null
                      ? b1MemberLabel
                      : _currentSectionTitle,
                  answeredCount: _answeredCount.clamp(
                    0,
                    _logicalTotalQuestions,
                  ),
                  totalQuestions: _logicalTotalQuestions,
                  progressPercent: _logicalTotalQuestions > 0
                      ? (_logicalDisplayIndex / _logicalTotalQuestions).clamp(
                          0.0,
                          1.0,
                        )
                      : 0.0,
                  currentQuestionIndex: _logicalDisplayIndex - 1,
                  totalInSection:
                      (_isASectionMode ||
                          _isBSectionMode ||
                          _isCSectionMode ||
                          _isDSectionMode ||
                          _isMarketingSectionMode ||
                          _isQSectionMode ||
                          _isPestSectionMode ||
                          _isFSectionMode ||
                          _isClimateSectionMode ||
                          _isOrganicSectionMode ||
                          _isItkSectionMode ||
                          _isProcessingSectionMode ||
                          _isSeedProductionSectionMode ||
                          _isKSectionMode ||
                          _isLSectionMode ||
                          _isNSchemeSectionMode ||
                          _isPSectionMode ||
                          _isRSectionMode ||
                          _isAssetMatrixMode ||
                          _isLivestockSectionMode)
                      ? 0
                      : _questions
                            .where((q) => q.sectionId == _currentSectionId)
                            .length,
                ),
              Expanded(
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (event) {
                    final primaryFocus = FocusManager.instance.primaryFocus;
                    if (primaryFocus == null) return;
                    final box = primaryFocus.context?.findRenderObject();
                    if (box is RenderBox && box.attached) {
                      final rect = box.localToGlobal(Offset.zero) & box.size;
                      if (!rect.contains(event.position)) {
                        primaryFocus.unfocus();
                      }
                    } else {
                      primaryFocus.unfocus();
                    }
                  },
                  child: _isReviewMode
                      ? SurveyReviewWidget(
                          questions: _questions,
                          answers: _answers,
                          onEditQuestion: _isReadOnly ? null : _goToQuestion,
                          onEditSection: _isReadOnly
                              ? null
                              : _goToSectionByCode,
                          missingItems: _isReadOnly
                              ? const []
                              : _computeMissingFields(),
                          unfilledItems: _isReadOnly
                              ? const []
                              : _computeMissingFields(includeOptional: true),
                          isReadOnly: _isReadOnly,
                          orderedSections: _orderedSections,
                          householdId: widget.householdId,
                          surveyStatus: _isReadOnly ? 'Submitted' : 'Draft',
                          enumeratorName:
                              SupabaseService
                                      .instance
                                      .currentUser
                                      ?.userMetadata?['full_name']
                                  as String? ??
                              'Field Agent',
                          clusterLocation: widget.householdName,
                          isConfirmed: _isReviewConfirmed,
                          onConfirmationChanged: _isReadOnly
                              ? null
                              : (val) =>
                                    setState(() => _isReviewConfirmed = val),
                          respondentDetailsWidget: _hasASection
                              ? RespondentDetailsSectionWidget(
                                  householdId: widget.householdId,
                                  initialHouseholdName: widget.householdName,
                                  initialAnswers: _answers,
                                  lockedState: _lockedState,
                                  lockedDistrict: _lockedDistrict,
                                  lockedBlock: _lockedBlock,
                                  currentAgentName:
                                      SupabaseService
                                              .instance
                                              .currentUser
                                              ?.userMetadata?['full_name']
                                          as String? ??
                                      'Field Agent',
                                  isReadOnly: true,
                                  onSave: (_) {},
                                )
                              : null,
                          householdProfileWidget: _hasBSection
                              ? HouseholdProfileSectionWidget(
                                  householdId: widget.householdId,
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                  onSave: (_) {},
                                )
                              : null,
                          householdAssetsWidget:
                              _hasAssetMatrixSection || _hasCSection
                              ? HouseholdAssetsSectionWidget(
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId,
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                )
                              : null,
                          agriculturalInfoWidget:
                              _hasDSection || _hasCroppingPatternSection
                              ? AgriculturalInformationSectionWidget(
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId ?? '',
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                )
                              : null,
                          climateChangeWidget: _fSectionId != null
                              ? ClimateChangeSectionWidget(
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                )
                              : null,
                          organicFarmingWidget: _gSectionId != null
                              ? OrganicFarmingSectionWidget(
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                )
                              : null,
                          itkSectionWidget: _hSectionId != null
                              ? ItkSectionWidget(
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                )
                              : null,
                          processingSectionWidget: _iSectionId != null
                              ? ProcessingValueAdditionSectionWidget(
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                )
                              : null,
                          seedProductionWidget: _mSectionId != null
                              ? SeedProductionSectionWidget(
                                  initialAnswers: _answers,
                                  isReadOnly: true,
                                )
                              : null,
                          pestWidget: _currentSurveyId != null
                              ? PestDiseaseSectionWidget(
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: _isReadOnly,
                                  availableCrops: _resolveAvailableCropNames(),
                                  initialAnswers: _answers,
                                )
                              : null,
                          livestockWidget: _currentSurveyId != null
                              ? LivestockSectionWidget(
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: true,
                                  initialAnswers: _answers,
                                )
                              : null,
                          householdIncomeWidget: HouseholdIncomeSectionWidget(
                            answer:
                                _answers[kHouseholdIncomeKey] ??
                                _answers['J-HOUSEHOLD-INCOME'],
                            allAnswers: _answers,
                            onAnswer: (_) {},
                            isReadOnly: true,
                          ),
                          seasonalityWidget: _currentSurveyId != null
                              ? EmploymentSeasonalitySectionWidget(
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: true,
                                  d3bActiveEnterprises:
                                      _resolvePracticingEnterprises(),
                                )
                              : null,
                          produceMarketingWidget: ProduceMarketingSectionWidget(
                            answer:
                                _answers[kProduceMarketingKey] ??
                                _answers['L-PRODUCE-MARKETING'],
                            onAnswer: (_) {},
                            isReadOnly: true,
                          ),
                          genderParticipationWidget:
                              GenderParticipationSectionWidget(
                                allAnswers: _answers,
                                onSaveKey: (_, __) {},
                                isReadOnly: true,
                              ),
                          foodSecurityWidget: FoodSecuritySectionWidget(
                            answer:
                                _answers[kFoodSecurityKey] ??
                                _answers['T-FOOD-SECURITY'],
                            onAnswer: (_) {},
                            isReadOnly: true,
                          ),
                          schemeMatrixWidget: _hasOSection
                              ? SchemeMatrixSectionWidget.reviewOnly(
                                  answer: _answers[_kOSchemeMatrixKey],
                                  o01Answer: _answers[_kO01QuestionId],
                                  o01QuestionText: () {
                                    try {
                                      return _questions
                                          .firstWhere(
                                            (q) => q.id == _kO01QuestionId,
                                          )
                                          .questionText;
                                    } catch (_) {
                                      return 'Awareness of Govt. schemes:';
                                    }
                                  }(),
                                  o01Options: () {
                                    try {
                                      return _questions
                                              .firstWhere(
                                                (q) => q.id == _kO01QuestionId,
                                              )
                                              .options ??
                                          [
                                            'Fully aware',
                                            'Partially aware',
                                            'Not aware',
                                          ];
                                    } catch (_) {
                                      return [
                                        'Fully aware',
                                        'Partially aware',
                                        'Not aware',
                                      ];
                                    }
                                  }(),
                                  o02Answer: _answers[_kO02QuestionId],
                                  o02QuestionText: () {
                                    try {
                                      return _questions
                                          .firstWhere(
                                            (q) => q.id == _kO02QuestionId,
                                          )
                                          .questionText;
                                    } catch (_) {
                                      return 'Have you availed any scheme?';
                                    }
                                  }(),
                                )
                              : null,
                          p2TrainingNeedsWidget: _hasPSection
                              ? P2TrainingNeedsSectionWidget(
                                  answer: _answers[_kP2TrainingNeedsKey],
                                  practicingEnterprises:
                                      _resolvePracticingEnterprises(),
                                  allAnswers: _answers,
                                  onAnswer: (_) {},
                                  isReadOnly: true,
                                )
                              : null,
                          genderDecisionMakingWidget:
                              (_hasRSection &&
                                  !(_orderedSections.any(
                                    (s) =>
                                        ((s['code'] as String? ?? '')
                                                    .toUpperCase() ==
                                                'R' ||
                                            (s['code'] as String? ?? '')
                                                    .toUpperCase() ==
                                                'SEC-R') &&
                                        (s['title'] as String? ?? '')
                                            .toLowerCase()
                                            .contains('expenditure'),
                                  )))
                              ? GenderDecisionMakingReviewWidget(
                                  answer: _answers[_kRGenderDecisionMakingKey],
                                )
                              : null,
                          householdExpenditureWidget:
                              (_hasRSection || _hasSSSection)
                              ? HouseholdExpenditureReviewWidget(
                                  answer: _answers[_kSHouseholdExpenditureKey],
                                )
                              : null,
                          genderWorkDistributionWidget: _hasTSection
                              ? GenderWorkDistributionReviewWidget(
                                  answer:
                                      _answers[_kTGenderWorkDistributionKey],
                                )
                              : null,
                          borderSpecificConstraintsWidget: _hasXSection
                              ? BorderSpecificConstraintsReviewWidget(
                                  answer:
                                      _answers[_kXBorderSpecificConstraintsKey],
                                )
                              : null,
                          householdPriorityNeedsWidget: _hasYSection
                              ? HouseholdPriorityNeedsReviewWidget(
                                  answer:
                                      _answers[_kYHouseholdPriorityNeedsKey],
                                )
                              : null,
                          enumeratorObservationWidget: _hasZSection
                              ? EnumeratorObservationReviewWidget(
                                  answer: _answers[_kZEnumeratorObservationKey],
                                )
                              : null,
                          extensionServicesWidget: _extSectionId != null
                              ? ExtensionServicesSectionWidget(
                                  answer: _answers[kExtensionServicesKey],
                                  onAnswer: (_) {},
                                  isReadOnly: true,
                                )
                              : null,
                          financialInclusionWidget: _finSectionId != null
                              ? FinancialInclusionSectionWidget(
                                  answer: _answers[kFinancialInclusionKey],
                                  onAnswer: (_) {},
                                  isReadOnly: true,
                                )
                              : null,
                          operationalGapWidget: _opGapSectionId != null
                              ? OperationalGapSectionWidget(
                                  answer: _answers[kOperationalGapKey],
                                  practicedEnterprises:
                                      _resolvePracticingEnterprises().toList(),
                                  onAnswer: (_) {},
                                  isReadOnly: true,
                                )
                              : null,
                        )
                      : _isPestSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _currentSurveyId != null
                              ? PestDiseaseSectionWidget(
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: _isReadOnly,
                                  availableCrops: _resolveAvailableCropNames(),
                                  initialAnswers: _answers,
                                  onDataChanged: (updated) {
                                    setState(() {
                                      _answers.addAll(updated);
                                    });
                                  },
                                )
                              : const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Please save a draft first to record pest/disease data.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                        )
                      : _isFSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _currentSurveyId != null
                              ? LivestockPestDiseaseSectionWidget(
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: _isReadOnly,
                                  initialAnswers: _answers,
                                  onDataChanged: (updated) {
                                    setState(() {
                                      _answers.addAll(updated);
                                    });
                                  },
                                )
                              : const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Please save a draft first to record livestock data.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                        )
                      : _isKSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            _buildKSectionWidget(theme),
                            _kSectionId,
                          ),
                        )
                      : _isLSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            _currentSurveyId != null
                                ? EmploymentSeasonalitySectionWidget(
                                    key: _lSectionKey,
                                    householdId: widget.householdId,
                                    surveyId: _currentSurveyId!,
                                    isReadOnly: _isReadOnly,
                                    d3bActiveEnterprises:
                                        _resolvePracticingEnterprises(),
                                  )
                                : const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'Please save a draft first to record employment seasonality data.',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                            _lSectionId,
                          ),
                        )
                      : _isNSchemeSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: SchemeMatrixSectionWidget(
                            // O-01
                            o01Answer: _answers[_kO01QuestionId],
                            o01QuestionText: () {
                              try {
                                return _questions
                                    .firstWhere((q) => q.id == _kO01QuestionId)
                                    .questionText;
                              } catch (_) {
                                return 'Awareness of Govt. schemes:';
                              }
                            }(),
                            o01Options: () {
                              try {
                                return _questions
                                        .firstWhere(
                                          (q) => q.id == _kO01QuestionId,
                                        )
                                        .options ??
                                    [
                                      'Fully aware',
                                      'Partially aware',
                                      'Not aware',
                                    ];
                              } catch (_) {
                                return [
                                  'Fully aware',
                                  'Partially aware',
                                  'Not aware',
                                ];
                              }
                            }(),
                            onO01Answer: _isReadOnly
                                ? (_) {}
                                : (value) => _onAnswer(_kO01QuestionId, value),
                            // O-02
                            o02Answer: _answers[_kO02QuestionId],
                            o02QuestionText: () {
                              try {
                                return _questions
                                    .firstWhere((q) => q.id == _kO02QuestionId)
                                    .questionText;
                              } catch (_) {
                                return 'Have you availed any scheme?';
                              }
                            }(),
                            onO02Answer: _isReadOnly
                                ? (_) {}
                                : (value) => _onAnswer(_kO02QuestionId, value),
                            // Matrix
                            answer: _answers[_kOSchemeMatrixKey],
                            allAnswers: _answers,
                            onMatrixAnswer: _isReadOnly
                                ? (_) {}
                                : (value) =>
                                      _onAnswer(_kOSchemeMatrixKey, value),
                            isReadOnly: _isReadOnly,
                          ),
                        )
                      : _isPSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            P2TrainingNeedsSectionWidget(
                              answer: _answers[_kP2TrainingNeedsKey],
                              practicingEnterprises:
                                  _resolvePracticingEnterprises(),
                              allAnswers: _answers,
                              onSaveKey: _isReadOnly
                                  ? null
                                  : (k, v) {
                                      _onAnswer(k, v);
                                      _answers[k] = v;
                                    },
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) =>
                                        _onAnswer(_kP2TrainingNeedsKey, value),
                              isReadOnly: _isReadOnly,
                            ),
                            _pSectionId,
                          ),
                        )
                      : _isExtSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            ExtensionServicesSectionWidget(
                              answer: _answers[kExtensionServicesKey],
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) =>
                                        _onAnswer(kExtensionServicesKey, value),
                              isReadOnly: _isReadOnly,
                            ),
                            _extSectionId,
                          ),
                        )
                      : _isFinSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            FinancialInclusionSectionWidget(
                              answer: _answers[kFinancialInclusionKey],
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) => _onAnswer(
                                      kFinancialInclusionKey,
                                      value,
                                    ),
                              isReadOnly: _isReadOnly,
                            ),
                            _finSectionId,
                          ),
                        )
                      : _isOpGapSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            OperationalGapSectionWidget(
                              answer: _answers[kOperationalGapKey],
                              practicedEnterprises:
                                  _resolvePracticingEnterprises().toList(),
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) =>
                                        _onAnswer(kOperationalGapKey, value),
                              isReadOnly: _isReadOnly,
                            ),
                            _opGapSectionId,
                          ),
                        )
                      : _isQSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            GenderParticipationSectionWidget(
                              key: _genderParticipationKey,
                              allAnswers: _answers,
                              initialPage: _qSectionPageIndex,
                              onPageChanged: (page) {
                                setState(() => _qSectionPageIndex = page);
                                _scrollToTop();
                              },
                              onSaveKey: _isReadOnly
                                  ? (_, __) {}
                                  : (k, v) {
                                      _onAnswer(k, v);
                                      _answers[k] = v;
                                    },
                              isReadOnly: _isReadOnly,
                            ),
                            _qSectionId,
                          ),
                        )
                      : _isRSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            (_currentSectionTitle.toLowerCase().contains(
                                      'gender',
                                    ) ||
                                    _currentSectionTitle.toLowerCase().contains(
                                      'decision',
                                    ))
                                ? GenderDecisionMakingSectionWidget(
                                    answer:
                                        _answers[_kRGenderDecisionMakingKey],
                                    onAnswer: _isReadOnly
                                        ? (_) {}
                                        : (value) => _onAnswer(
                                            _kRGenderDecisionMakingKey,
                                            value,
                                          ),
                                    isReadOnly: _isReadOnly,
                                  )
                                : HouseholdExpenditureSectionWidget(
                                    answer:
                                        _answers[_kSHouseholdExpenditureKey],
                                    onAnswer: _isReadOnly
                                        ? (_) {}
                                        : (value) => _onAnswer(
                                            _kSHouseholdExpenditureKey,
                                            value,
                                          ),
                                    isReadOnly: _isReadOnly,
                                  ),
                            _rSectionId,
                          ),
                        )
                      : _isSSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            HouseholdExpenditureSectionWidget(
                              answer: _answers[_kSHouseholdExpenditureKey],
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) => _onAnswer(
                                      _kSHouseholdExpenditureKey,
                                      value,
                                    ),
                              isReadOnly: _isReadOnly,
                            ),
                            _sSectionId,
                          ),
                        )
                      : _isTSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            (_currentSectionTitle.toLowerCase().contains(
                                      'gender',
                                    ) ||
                                    _currentSectionTitle.toLowerCase().contains(
                                      'work distribution',
                                    ))
                                ? GenderWorkDistributionSectionWidget(
                                    answer:
                                        _answers[_kTGenderWorkDistributionKey],
                                    onAnswer: _isReadOnly
                                        ? (_) {}
                                        : (value) {
                                            setState(() {
                                              _answers[_kTGenderWorkDistributionKey] =
                                                  value;
                                            });
                                          },
                                    isReadOnly: _isReadOnly,
                                  )
                                : FoodSecuritySectionWidget(
                                    answer:
                                        _answers[kFoodSecurityKey] ??
                                        _answers['T-FOOD-SECURITY'],
                                    onAnswer: _isReadOnly
                                        ? (_) {}
                                        : (value) {
                                            _onAnswer(kFoodSecurityKey, value);
                                            _answers[kFoodSecurityKey] = value;
                                          },
                                    isReadOnly: _isReadOnly,
                                  ),
                            _tSectionId,
                          ),
                        )
                      : _isXSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            BorderSpecificConstraintsSectionWidget(
                              answer: _answers[_kXBorderSpecificConstraintsKey],
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) => _onAnswer(
                                      _kXBorderSpecificConstraintsKey,
                                      value,
                                    ),
                              isReadOnly: _isReadOnly,
                            ),
                            _xSectionId,
                          ),
                        )
                      : _isYSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            HouseholdPriorityNeedsSectionWidget(
                              answer: _answers[_kYHouseholdPriorityNeedsKey],
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) => _onAnswer(
                                      _kYHouseholdPriorityNeedsKey,
                                      value,
                                    ),
                              isReadOnly: _isReadOnly,
                            ),
                            _ySectionId,
                          ),
                        )
                      : _isZSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              EnumeratorObservationSectionWidget(
                                answer: _answers[_kZEnumeratorObservationKey],
                                onAnswer: _isReadOnly
                                    ? (_) {}
                                    : (value) => _onAnswer(
                                        _kZEnumeratorObservationKey,
                                        value,
                                      ),
                                isReadOnly: _isReadOnly,
                              ),
                              ..._questions
                                  .where(
                                    (q) =>
                                        q.sectionId == _zSectionId &&
                                        _isQuestionVisible(q),
                                  )
                                  .map(
                                    (q) => Padding(
                                      padding: const EdgeInsets.only(top: 16),
                                      child: QuestionCardWidget(
                                        question: q,
                                        answer: _answers[q.id],
                                        onAnswer: _isReadOnly
                                            ? (_) {}
                                            : (value) => _onAnswer(q.id, value),
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        )
                      : _isMarketingSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            ProduceMarketingSectionWidget(
                              answer:
                                  _answers[kProduceMarketingKey] ??
                                  _answers['L-PRODUCE-MARKETING'],
                              availableProduceNames:
                                  _resolveAvailableProduceNames(),
                              onAnswer: _isReadOnly
                                  ? (_) {}
                                  : (value) {
                                      _onAnswer(kProduceMarketingKey, value);
                                      _answers[kProduceMarketingKey] = value;
                                    },
                              isReadOnly: _isReadOnly,
                            ),
                            _marketingSectionId,
                          ),
                        )
                      : _isDSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('section_d_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            AgriculturalInformationSectionWidget(
                              key: _agriculturalInfoKey,
                              householdId: widget.householdId,
                              surveyId: _currentSurveyId ?? '',
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              initialPage: _dSectionPageIndex,
                              onPageChanged: (page) {
                                setState(() => _dSectionPageIndex = page);
                                _scrollToTop();
                              },
                              onDataChanged: (updated) {
                                setState(() {
                                  _answers.addAll(updated);
                                });
                              },
                            ),
                            _dSectionId,
                          ),
                        )
                      : _isCSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('section_c_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            HouseholdAssetsSectionWidget(
                              key: _householdAssetsKey,
                              householdId: widget.householdId,
                              surveyId: _currentSurveyId,
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              initialPage: _cSectionPageIndex,
                              onPageChanged: (page) {
                                setState(() => _cSectionPageIndex = page);
                                _scrollToTop();
                              },
                              onDataChanged: (updated) {
                                setState(() {
                                  _answers.addAll(updated);
                                });
                              },
                            ),
                            _cSectionId,
                          ),
                        )
                      : _isAssetMatrixMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _currentSurveyId != null
                              ? AssetMatrixSectionWidget(
                                  key: _assetMatrixKey,
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: _isReadOnly,
                                )
                              : const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Please save a draft first to record asset data.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                        )
                      : _isLivestockSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('livestock_section_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _currentSurveyId != null
                              ? LivestockSectionWidget(
                                  key: _livestockSectionKey,
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: _isReadOnly,
                                  initialAnswers: _answers,
                                  initialPage: _eSectionPageIndex,
                                  onPageChanged: (page) {
                                    setState(() => _eSectionPageIndex = page);
                                    _scrollToTop();
                                  },
                                  onDataChanged: (updated) {
                                    if (!identical(updated, _answers)) {
                                      setState(() => _answers.addAll(updated));
                                    }
                                  },
                                )
                              : const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Please save a draft first to record livestock data.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                        )
                      : _isCroppingPatternMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _currentSurveyId != null
                              ? CroppingPatternSectionWidget(
                                  key: _croppingPatternKey,
                                  householdId: widget.householdId,
                                  surveyId: _currentSurveyId!,
                                  isReadOnly: _isReadOnly,
                                )
                              : const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                      'Please save a draft first to record cropping pattern data.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                        )
                      : _isASectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            RespondentDetailsSectionWidget(
                              key: _respondentDetailsKey,
                              householdId: widget.householdId,
                              initialHouseholdName: widget.householdName,
                              initialAnswers: _answers,
                              lockedState: _lockedState,
                              lockedDistrict: _lockedDistrict,
                              lockedBlock: _lockedBlock,
                              currentAgentName:
                                  SupabaseService
                                          .instance
                                          .currentUser
                                          ?.userMetadata?['full_name']
                                      as String? ??
                                  'Field Agent',
                              isReadOnly: _isReadOnly,
                              onSave: (map) {
                                setState(() {
                                  _answers.addAll(map);
                                });
                              },
                            ),
                            _aSectionId,
                          ),
                        )
                      : _isBSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            HouseholdProfileSectionWidget(
                              key: _householdProfileKey,
                              householdId: widget.householdId,
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              onSave: (map) {
                                setState(() {
                                  _answers.addAll(map);
                                });
                              },
                            ),
                            _bSectionId,
                          ),
                        )
                      : _isClimateSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('section_f_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            ClimateChangeSectionWidget(
                              key: _climateChangeKey,
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              onDataChanged: (updated) {
                                setState(() {
                                  _answers.addAll(updated);
                                });
                              },
                            ),
                            _fSectionId,
                          ),
                        )
                      : _isOrganicSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('section_g_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            OrganicFarmingSectionWidget(
                              key: _organicFarmingKey,
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              onDataChanged: (updated) {
                                setState(() {
                                  _answers.addAll(updated);
                                });
                              },
                            ),
                            _gSectionId,
                          ),
                        )
                      : _isItkSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('section_h_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            ItkSectionWidget(
                              key: _itkSectionKey,
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              onDataChanged: (updated) {
                                setState(() {
                                  _answers.addAll(updated);
                                });
                              },
                            ),
                            _hSectionId,
                          ),
                        )
                      : _isProcessingSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('section_i_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            ProcessingValueAdditionSectionWidget(
                              key: _processingSectionKey,
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              onDataChanged: (updated) {
                                setState(() {
                                  _answers.addAll(updated);
                                });
                              },
                            ),
                            _iSectionId,
                          ),
                        )
                      : _isSeedProductionSectionMode
                      ? SingleChildScrollView(
                          controller: _bodyScrollController,
                          key: const PageStorageKey('section_m_scroll'),
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child: _wrapWithExtraSectionQuestions(
                            SeedProductionSectionWidget(
                              key: _seedProductionKey,
                              initialAnswers: _answers,
                              isReadOnly: _isReadOnly,
                              onDataChanged: (updated) {
                                setState(() {
                                  _answers.addAll(updated);
                                });
                              },
                            ),
                            _mSectionId,
                          ),
                        )
                      : SingleChildScrollView(
                          controller: _bodyScrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 40 : 16,
                            vertical: 16,
                          ),
                          child:
                              (_questions[_currentQuestionIndex].id ==
                                      _kI07QuestionId ||
                                  _questions[_currentQuestionIndex]
                                          .questionCode ==
                                      'I-07' ||
                                  _questions[_currentQuestionIndex]
                                          .questionCode ==
                                      'H-07' ||
                                  (_questions[_currentQuestionIndex]
                                          .questionCode
                                          ?.contains('ITK') ??
                                      false))
                              ? _buildI07Card(isTablet)
                              : QuestionCardWidget(
                                  question: _questions[_currentQuestionIndex],
                                  answer:
                                      _answers[_questions[_currentQuestionIndex]
                                          .id],
                                  onAnswer: _isReadOnly
                                      ? (_) {} // no-op in read-only mode
                                      : (value) => _onAnswer(
                                          _questions[_currentQuestionIndex].id,
                                          value,
                                        ),
                                ),
                        ),
                ),
              ),
              if (!_isReadOnly)
                SurveyNavBarWidget(
                  currentIndex: _logicalDisplayIndex - 1,
                  totalQuestions: _logicalTotalQuestions,
                  isReviewMode: _isReviewMode,
                  isSubmitting: _isSubmitting,
                  canGoNext:
                      _canGoNext ||
                      _isASectionMode ||
                      _isBSectionMode ||
                      _isReviewMode ||
                      _isPestSectionMode ||
                      _isFSectionMode ||
                      _isClimateSectionMode ||
                      _isOrganicSectionMode ||
                      _isItkSectionMode ||
                      _isProcessingSectionMode ||
                      _isSeedProductionSectionMode ||
                      _isKSectionMode ||
                      _isLSectionMode ||
                      _isNSchemeSectionMode ||
                      _isPSectionMode ||
                      _isRSectionMode ||
                      _isSSectionMode ||
                      (_isTSectionMode && _isTSectionComplete) ||
                      _isXSectionMode ||
                      _isYSectionMode ||
                      _isZSectionMode ||
                      _isDSectionMode ||
                      _isMarketingSectionMode ||
                      _isQSectionMode ||
                      _isCSectionMode ||
                      _isAssetMatrixMode ||
                      _isLivestockSectionMode ||
                      _isCroppingPatternMode,
                  onPrev:
                      _logicalDisplayIndex > 1 ||
                          _isReviewMode ||
                          _isBSectionMode ||
                          _isPestSectionMode ||
                          _isFSectionMode ||
                          _isClimateSectionMode ||
                          _isOrganicSectionMode ||
                          _isItkSectionMode ||
                          _isProcessingSectionMode ||
                          _isSeedProductionSectionMode ||
                          _isKSectionMode ||
                          _isLSectionMode ||
                          _isNSchemeSectionMode ||
                          _isPSectionMode ||
                          _isRSectionMode ||
                          _isSSectionMode ||
                          _isTSectionMode ||
                          _isXSectionMode ||
                          _isYSectionMode ||
                          _isZSectionMode ||
                          _isDSectionMode ||
                          _isMarketingSectionMode ||
                          _isQSectionMode ||
                          _isCSectionMode ||
                          _isAssetMatrixMode ||
                          _isLivestockSectionMode ||
                          _isCroppingPatternMode
                      ? _goPrev
                      : null,
                  onNext: _isReviewMode ? null : _goNext,
                  onReview: () {
                    if (_isReviewMode) return null;
                    // In Section C mode, show Review only if no section after C
                    if (_isCSectionMode) {
                      final afterCId = _sectionAfterAssetMatrix;
                      if (afterCId == null) {
                        return () => setState(() {
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In Asset Matrix mode, show Review only if no section after C
                    if (_isAssetMatrixMode) {
                      final afterCId = _sectionAfterAssetMatrix;
                      if (afterCId == null) {
                        return () => setState(() {
                          _isAssetMatrixMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In C-10 Livestock mode, show Review only if no section after C
                    if (_isLivestockSectionMode) {
                      final afterCId = _sectionAfterAssetMatrix;
                      if (afterCId == null) {
                        return () => setState(() {
                          _isLivestockSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In Q9 Cropping Pattern mode, show Review only if no section after D
                    // and no E/F/L/K sections
                    if (_isCroppingPatternMode) {
                      final afterDId = _sectionAfterD;
                      if (afterDId == null &&
                          !_hasPestSection &&
                          !_hasFSection &&
                          !_hasLSection) {
                        return () => setState(() {
                          _isCroppingPatternMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In L section mode, show Review only if no section after L
                    if (_isLSectionMode) {
                      final afterLId = _sectionAfterL;
                      if (afterLId == null) {
                        return () => setState(() {
                          _isLSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In O section mode, show Review only if no section after O
                    if (_isOSectionMode) {
                      final afterOId = _sectionAfterO;
                      if (afterOId == null) {
                        return () => setState(() {
                          _isOSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In P section mode, show Review only if no section after P
                    if (_isPSectionMode) {
                      final afterPId = _sectionAfterP;
                      if (afterPId == null) {
                        return () => setState(() {
                          _isPSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In R section mode, show Review only if no section after R
                    if (_isRSectionMode) {
                      final afterRId = _sectionAfterR;
                      if (afterRId == null) {
                        return () => setState(() {
                          _isRSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In S section mode, show Review only if no section after S
                    if (_isSSectionMode) {
                      final afterSId = _sectionAfterS;
                      if (afterSId == null) {
                        return () => setState(() {
                          _isSSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In T section mode, show Review only if no section after T
                    if (_isTSectionMode) {
                      final afterTId = _sectionAfterT;
                      if (afterTId == null) {
                        return () => setState(() {
                          _isTSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In X section mode, show Review only if no section after X
                    if (_isXSectionMode) {
                      final afterXId = _sectionAfterX;
                      if (afterXId == null) {
                        return () => setState(() {
                          _isXSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In Y section mode, show Review only if no section after Y
                    if (_isYSectionMode) {
                      final afterYId = _sectionAfterY;
                      if (afterYId == null) {
                        return () => setState(() {
                          _isYSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In Z section mode, show Review
                    if (_isZSectionMode) {
                      return () => setState(() {
                        _isZSectionMode = false;
                        _isReviewMode = true;
                      });
                    }
                    // In K section mode, show Review only if no section after K and no E/F/L
                    if (_isKSectionMode) {
                      final afterKId = _sectionAfterK;
                      if (afterKId == null &&
                          !_hasPestSection &&
                          !_hasFSection &&
                          !_hasLSection) {
                        return () => setState(() {
                          _isKSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In F section mode, show Review only if no section after F and no L
                    if (_isFSectionMode) {
                      final afterFId = _sectionAfterF;
                      if (afterFId == null && !_hasLSection) {
                        return () => setState(() {
                          _isFSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    // In pest section mode, show Review only if no section after E and no F/L
                    if (_isPestSectionMode) {
                      final afterId = _sectionAfterPest;
                      if (afterId == null && !_hasFSection && !_hasLSection) {
                        return () => setState(() {
                          _isPestSectionMode = false;
                          _isReviewMode = true;
                        });
                      }
                      return null;
                    }
                    int next = _currentQuestionIndex + 1;
                    while (next < _questions.length &&
                        !_isQuestionVisible(_questions[next])) {
                      next++;
                    }
                    final isLastVisible = next >= _questions.length;
                    if (!isLastVisible) return null;

                    final currentSecId =
                        _questions[_currentQuestionIndex].sectionId;
                    final currentSecOrder =
                        (_orderedSections.firstWhere(
                              (s) => s['id'] == currentSecId,
                              orElse: () => {'displayOrder': -1},
                            )['displayOrder']
                            as int?) ??
                        -1;

                    // If any specialized screen is pending strictly after current section, don't show review yet
                    if (_hasPestSection &&
                        _pestSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasFSection &&
                        _fSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasKSection &&
                        _kSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasLSection &&
                        _lSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasRSection &&
                        _rSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasSSSection &&
                        _sSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasTSection &&
                        _tSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasXSection &&
                        _xSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasYSection &&
                        _ySectionDisplayOrder > currentSecOrder) {
                      return null;
                    }
                    if (_hasZSection &&
                        _zSectionDisplayOrder > currentSecOrder) {
                      return null;
                    }

                    return () => setState(() => _isReviewMode = true);
                  }(),
                  onSubmit:
                      (_isReviewMode && (_isReviewConfirmed || _isReadOnly))
                      ? _submitSurvey
                      : null,
                  onSaveDraft: _saveDraft,
                )
              else
                // Read-only bottom bar: just a close/back button
                Container(
                  color: theme.colorScheme.surface,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text(
                        'Back to Households',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: const BorderSide(color: AppTheme.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the I-07 ITK table card, styled like a QuestionCardWidget.
  Widget _buildI07Card(bool isTablet) {
    final theme = Theme.of(context);
    final q = _questions[_currentQuestionIndex];
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.table_chart_rounded,
                      size: 12,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Table',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Optional',
                  style: GoogleFonts.manrope(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            q.questionText,
            style: GoogleFonts.manrope(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          ItkTableWidget(
            answer: _answers[q.id],
            onAnswer: _isReadOnly ? (_) {} : (value) => _onAnswer(q.id, value),
            isReadOnly: _isReadOnly,
            allAnswers: _answers,
            onSaveKey: _isReadOnly
                ? null
                : (k, v) {
                    _onAnswer(k, v);
                    _answers[k] = v;
                  },
          ),
        ],
      ),
    );
  }

  static final RegExp _kSeededHyphenCodeRegex = RegExp(
    r'^(?:[A-Z]+\d*-(?:SD-)?\d+(?:\.\d+)?|F-LIVESTOCK-[A-Z0-9-]+|Q-(?:BASIC|B-SKILL|G)-\d+)$',
    caseSensitive: false,
  );
  static final RegExp _kSeededSectionACodeRegex = RegExp(
    r'^A-?0?[1-9]$|^A-?10$',
    caseSensitive: false,
  );

  /// True when [q] is an admin-added dynamic question inside a custom section
  /// (not one of the built-in seeded questions already rendered by the widget).
  bool _isExtraDynamicQuestion(SurveyQuestion q) {
    if (q.id.startsWith('B1_')) return false;
    final code = q.questionCode?.trim() ?? '';
    if (code.isEmpty) return true;
    if (_kSeededHyphenCodeRegex.hasMatch(code)) return false;
    if (q.sectionId == _aSectionId &&
        _kSeededSectionACodeRegex.hasMatch(code)) {
      return false;
    }
    return true;
  }

  /// Wraps a custom section widget with any admin-added dynamic questions
  /// belonging to [sectionId] so they render below the built-in form.
  Widget _wrapWithExtraSectionQuestions(
    Widget sectionWidget,
    String? sectionId,
  ) {
    if (sectionId == null) return sectionWidget;
    final extras = _questions
        .where(
          (q) =>
              q.sectionId == sectionId &&
              _isQuestionVisible(q) &&
              _isExtraDynamicQuestion(q),
        )
        .toList();
    if (extras.isEmpty) return sectionWidget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionWidget,
        ...extras.map(
          (q) => Padding(
            padding: const EdgeInsets.only(top: 16),
            child: QuestionCardWidget(
              question: q,
              answer: _answers[q.id],
              onAnswer: _isReadOnly
                  ? (_) {}
                  : (value) => _onAnswer(q.id, value),
            ),
          ),
        ),
      ],
    );
  }

  /// Builds the Section J grouped income distribution screen.
  Widget _buildKSectionWidget(ThemeData theme) {
    return HouseholdIncomeSectionWidget(
      answer:
          _answers[kHouseholdIncomeKey] ??
          _answers['J-HOUSEHOLD-INCOME'] ??
          _answers['k_section_income'],
      allAnswers: _answers,
      onAnswer: _isReadOnly
          ? (_) {}
          : (val) {
              _onAnswer(kHouseholdIncomeKey, val);
              _answers[kHouseholdIncomeKey] = val;
              if (val['categories'] is Map) {
                final cats = val['categories'] as Map;
                cats.forEach((catKey, catVal) {
                  if (catVal is Map && catVal['amount'] != null) {
                    _onAnswer('income_$catKey', catVal['amount']);
                  }
                });
              }
              if (val['total_annual_income'] != null) {
                _onAnswer('income_total', val['total_annual_income']);
              }
            },
      isReadOnly: _isReadOnly,
    );
  }

  Widget _buildAppBar(ThemeData theme) {
    return Container(
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () async {
              if (!_isReadOnly) {
                await _performSaveDraft(silent: true);
              }
              _exitedViaAppBar = true;
              if (mounted) context.pop();
            },
            color: theme.colorScheme.onSurface,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.householdName,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'ID: ${widget.householdId} · $_modeLabel',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _syncStatus == 'Failed'
                  ? AppTheme.error.withValues(alpha: 0.12)
                  : _syncStatus == 'Pending'
                  ? AppTheme.warning.withValues(alpha: 0.14)
                  : AppTheme.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _syncStatus,
              style: GoogleFonts.manrope(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _syncStatus == 'Failed'
                    ? AppTheme.error
                    : _syncStatus == 'Pending'
                    ? AppTheme.warning
                    : AppTheme.success,
              ),
            ),
          ),
          if (!_isReadOnly) ...[
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              tooltip: 'Refresh survey questions',
              onPressed: _isLoadingQuestions
                  ? null
                  : () => _loadQuestionsFromDb(
                      showFeedback: true,
                      isRefresh: true,
                    ),
              color: AppTheme.primary,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
            TextButton.icon(
              onPressed: _saveDraft,
              icon: const Icon(Icons.save_outlined, size: 16),
              label: Text(
                'Save Draft',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              ),
            ),
          ] else if (!widget.isHouseholdView)
            // Show a status chip for read-only modes (Field Agent only)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _isReadOnly && widget.surveyMode == 'view'
                    ? AppTheme.statusApproved.withAlpha(26)
                    : AppTheme.statusSubmitted.withAlpha(26),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _isReadOnly && widget.surveyMode == 'view'
                      ? AppTheme.statusApproved.withAlpha(102)
                      : AppTheme.statusSubmitted.withAlpha(102),
                ),
              ),
              child: Text(
                widget.surveyMode == 'view' ? 'Approved' : 'Awaiting Review',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: widget.surveyMode == 'view'
                      ? AppTheme.statusApproved
                      : AppTheme.statusSubmitted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SurveyLogicalPage {
  final String key;
  final String? sectionId;
  final String? questionId;
  final int subPage;

  const _SurveyLogicalPage({
    required this.key,
    this.sectionId,
    this.questionId,
    this.subPage = 0,
  });
}
