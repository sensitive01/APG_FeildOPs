import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../../theme/app_theme.dart';

/// A single scheme/service item in the matrix.
class _SchemeItem {
  /// Stable client-generated UUID — generated once, reused on every reopen.
  final String id;
  final String schemeCode;
  final String sector;
  String schemeName; // mutable for "other"
  String status; // "availed" | "not_availed" | ""
  String aware; // N4: "Aware" | "Partially aware" | "Not aware" | ""
  String applied; // N5: "Yes" | "No" | "Don't know" | ""
  String benefitReceived; // N7: "Yes" | "No" | "Partly" | "Not applicable" | ""
  List<String> benefitTypes; // N8: multi-select benefit types
  String benefitOtherText; // N8: Other specify
  String utility;
  List<String> notAvailedReasons; // N9: structured reasons
  String reason;
  String
  applicationStatus; // Pending / Under process | Approved | Rejected | Other / Not known
  String recipientMemberId;
  String financialYear;
  List<String>
  assistingAgencies; // N11: structured agencies ('No one' exclusive)
  String assistingAgency;
  List<String> assistanceNeeded; // N12: structured assistance needed
  String n12NeedsAssistance; // N12: "Yes" | "No" | "Maybe" | ""
  bool? apgFacilitationRequested;
  String implementingDepartment; // N13
  String schemeCategory; // N13: "Central" | "State" | "Not sure" | ""
  String n13BenefitText; // N13

  _SchemeItem({
    required this.id,
    required this.schemeCode,
    this.sector = 'Other Schemes',
    required this.schemeName,
    this.status = '',
    this.aware = '',
    this.applied = '',
    this.benefitReceived = '',
    List<String>? benefitTypes,
    this.benefitOtherText = '',
    this.utility = '',
    List<String>? notAvailedReasons,
    this.reason = '',
    this.applicationStatus = '',
    this.recipientMemberId = '',
    this.financialYear = '',
    List<String>? assistingAgencies,
    this.assistingAgency = '',
    List<String>? assistanceNeeded,
    this.n12NeedsAssistance = '',
    this.apgFacilitationRequested,
    this.implementingDepartment = '',
    this.schemeCategory = '',
    this.n13BenefitText = '',
  }) : benefitTypes = benefitTypes ?? [],
       notAvailedReasons = notAvailedReasons ?? [],
       assistingAgencies = assistingAgencies ?? [],
       assistanceNeeded = assistanceNeeded ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'scheme_code': schemeCode,
    'sector': sector,
    'scheme_name': schemeName,
    'status': status,
    'n4_aware': aware,
    'n5_applied': applied,
    'n7_benefit_received': benefitReceived,
    'n8_benefit_type': benefitTypes.isNotEmpty ? benefitTypes.join(', ') : '',
    'n8_benefit_types': benefitTypes,
    'n8_benefit_other': benefitOtherText,
    'utility': utility,
    'n9_reasons': notAvailedReasons,
    'reason': reason,
    'application_status': applicationStatus,
    'recipient_member_id': recipientMemberId,
    'financial_year': financialYear,
    'n11_assisting_agencies': assistingAgencies,
    'assisting_agency': assistingAgency,
    'n12_assistance_needed': assistanceNeeded,
    'n12_needs_assistance': n12NeedsAssistance,
    'apg_facilitation_requested': apgFacilitationRequested,
    if (implementingDepartment.isNotEmpty)
      'implementing_department': implementingDepartment,
    if (schemeCategory.isNotEmpty) 'scheme_category': schemeCategory,
    if (n13BenefitText.isNotEmpty) 'n13_benefit_text': n13BenefitText,
  };

  factory _SchemeItem.fromJson(Map<String, dynamic> json) {
    // Reuse the persisted id if present; otherwise generate a new stable one.
    final persistedId = (json['id'] as String?)?.trim() ?? '';
    final code = (json['scheme_code'] as String?) ?? '';
    final defaultSector =
        _kFixedSchemes
            .where((s) => s['code'] == code)
            .map((s) => s['sector'])
            .firstOrNull ??
        'Other Schemes';
    var awareVal = (json['n4_aware'] as String?) ?? '';
    if (awareVal == 'Yes') awareVal = 'Aware';
    if (awareVal == 'No') awareVal = 'Not aware';

    final parsedBenefitTypes = _toStringList(json['n8_benefit_types']);
    if (parsedBenefitTypes.isEmpty) {
      final legacy = (json['n8_benefit_type'] as String?)?.trim() ?? '';
      if (legacy.isNotEmpty) {
        parsedBenefitTypes.addAll(
          legacy.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty),
        );
      }
    }

    return _SchemeItem(
      id: persistedId.isNotEmpty ? persistedId : const Uuid().v4(),
      schemeCode: code,
      sector: (json['sector'] as String?)?.trim().isNotEmpty == true
          ? (json['sector'] as String).trim()
          : defaultSector,
      schemeName: (json['scheme_name'] as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      aware: awareVal,
      applied: (json['n5_applied'] as String?) ?? '',
      benefitReceived: (json['n7_benefit_received'] as String?) ?? '',
      benefitTypes: parsedBenefitTypes,
      benefitOtherText: (json['n8_benefit_other'] as String?) ?? '',
      utility: (json['utility'] as String?) ?? '',
      notAvailedReasons: _toStringList(json['n9_reasons']),
      reason: (json['reason'] as String?) ?? '',
      applicationStatus: (json['application_status'] as String?) ?? '',
      recipientMemberId: (json['recipient_member_id'] as String?) ?? '',
      financialYear: (json['financial_year'] as String?) ?? '',
      assistingAgencies: _toStringList(json['n11_assisting_agencies']),
      assistingAgency: (json['assisting_agency'] as String?) ?? '',
      assistanceNeeded: _toStringList(json['n12_assistance_needed']),
      n12NeedsAssistance: (json['n12_needs_assistance'] as String?) ?? '',
      apgFacilitationRequested: json['apg_facilitation_requested'] as bool?,
      implementingDepartment:
          (json['implementing_department'] as String?) ?? '',
      schemeCategory: (json['scheme_category'] as String?) ?? '',
      n13BenefitText: (json['n13_benefit_text'] as String?) ?? '',
    );
  }

  static List<String> _toStringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return [];
  }
}

/// Canonical government scheme definitions (code → display name + sector).
const List<Map<String, String>> _kFixedSchemes = [
  {
    'code': 'pm_kisan_samman_nidhi',
    'name': 'PM-KISAN / Farmer Income Support',
    'sector': 'Agriculture & Farmers',
  },
  {
    'code': 'kisan_credit_card',
    'name': 'Kisan Credit Card (KCC)',
    'sector': 'Agriculture & Farmers',
  },
  {
    'code': 'pmfby',
    'name': 'PMFBY / Crop Insurance',
    'sector': 'Agriculture & Farmers',
  },
  {
    'code': 'namo_drone_didi',
    'name': 'Namo Drone Didi scheme',
    'sector': 'Agriculture & Farmers',
  },
  {
    'code': 'midh_horticulture',
    'name': 'MIDH / State Horticulture',
    'sector': 'Horticulture',
  },
  {'code': 'pmksy', 'name': 'PMKSY / Irrigation', 'sector': 'Irrigation'},
  {
    'code': 'soil_health_card',
    'name': 'Soil Health Card / Soil Testing',
    'sector': 'Soil Health',
  },
  {
    'code': 'pkvy_organic',
    'name': 'PKVY / Organic & Natural Farming',
    'sector': 'Organic Farming',
  },
  {
    'code': 'mgnrega_job_card',
    'name': 'VB–G RAM G / MGNREGA Job Card',
    'sector': 'Rural Employment',
  },
  {
    'code': 'shg_membership',
    'name': 'DAY-NRLM / SHG Membership',
    'sector': 'Livelihood / SHG',
  },
  {
    'code': 'skill_entrepreneurship',
    'name': 'Skill / Entrepreneurship Schemes',
    'sector': 'Livelihood / SHG',
  },
  {
    'code': 'fpo_membership',
    'name': 'FPO Support / Membership',
    'sector': 'FPO',
  },
  {
    'code': 'livestock_development',
    'name': 'Livestock Development Schemes',
    'sector': 'Livestock',
  },
  {
    'code': 'pmmsy_fisheries',
    'name': 'PMMSY / State Fisheries',
    'sector': 'Fisheries',
  },
  {
    'code': 'pmay_g',
    'name': 'PMAY-G (Rural Housing)',
    'sector': 'Social Welfare / Health',
  },
  {
    'code': 'health_insurance_pmjay',
    'name': 'Ayushman Bharat / PM-JAY / State Health',
    'sector': 'Social Welfare / Health',
  },
  {
    'code': 'ration_card',
    'name': 'NFSA / PDS Ration Card',
    'sector': 'Social Welfare / Health',
  },
  {
    'code': 'pm_ujjwala',
    'name': 'PM Ujjwala / Clean Cooking',
    'sector': 'Social Welfare / Health',
  },
  {'code': 'other', 'name': '', 'sector': 'Other Schemes'},
];

const List<String> _kN8BenefitTypes = [
  'DBT',
  'Input',
  'Subsidy',
  'Equipment',
  'Training',
  'Wage employment',
  'Credit',
  'Insurance',
  'Service / Infrastructure',
  'Seed/planting material',
  'Others (Specify)',
];

const List<String> _kN9ReasonOptions = [
  'Not aware',
  'Information gap',
  'Not eligible',
  'Land / document issue',
  'ID / document issue',
  'Bank issue',
  'Difficult application',
  'No internet / digital access',
  'Distance to office / CSC',
  'No official support',
  'Rejected',
  'Not available locally',
  'Others (Specify)',
];

const List<String> _kN11AgencyOptions = [
  'Panchayat',
  'Government department',
  'CSC',
  'Bank',
  'KVK / CAU / ICAR',
  'SHG',
  'FPO / Cooperative',
  'NGO',
  'Village leader / Community member',
  'Family / Friend',
  'No one',
  'Others (Specify)',
];

const List<String> _kN12AssistanceOptions = [
  'Awareness / Info',
  'Documentation',
  'Online application',
  'Bank / Dept follow-up',
  'None',
];

/// Section O — combined screen: O-01 (awareness), O-02 (availed any), and
/// Scheme / Service Details matrix widget.
///
/// All three are shown on ONE logical screen.
/// Stores the matrix as a JSON list under the key "O-SCHEME-MATRIX" via
/// [onMatrixAnswer].
class SchemeMatrixSectionWidget extends StatefulWidget {
  // ── O-01 ──────────────────────────────────────────────────────────────────
  /// Current answer for O-01 (awareness question).
  final dynamic o01Answer;

  /// O-01 question text (loaded from DB).
  final String o01QuestionText;

  /// O-01 options (loaded from DB).
  final List<String> o01Options;

  /// Called when O-01 answer changes.
  final ValueChanged<dynamic> onO01Answer;

  // ── O-02 ──────────────────────────────────────────────────────────────────
  /// Current answer for O-02 (have you availed any scheme?).
  final dynamic o02Answer;

  /// O-02 question text (loaded from DB).
  final String o02QuestionText;

  /// Called when O-02 answer changes.
  final ValueChanged<dynamic> onO02Answer;

  // ── Matrix ────────────────────────────────────────────────────────────────
  /// The current value of `_answers['O-SCHEME-MATRIX']`.
  final dynamic answer;

  /// Called whenever any scheme item changes.
  final ValueChanged<dynamic> onMatrixAnswer;

  final bool isReadOnly;

  /// Optional full answers map (used for Section B1 household member linkage).
  final Map<String, dynamic>? allAnswers;

  const SchemeMatrixSectionWidget({
    super.key,
    required this.o01Answer,
    required this.o01QuestionText,
    required this.o01Options,
    required this.onO01Answer,
    required this.o02Answer,
    required this.o02QuestionText,
    required this.onO02Answer,
    required this.answer,
    required this.onMatrixAnswer,
    this.isReadOnly = false,
    this.allAnswers,
  });

  // Legacy constructor alias kept for backward compatibility (review widget).
  // Callers that only need the matrix (read-only review) can use this.
  factory SchemeMatrixSectionWidget.reviewOnly({
    Key? key,
    required dynamic answer,
    required dynamic o01Answer,
    required String o01QuestionText,
    required List<String> o01Options,
    required dynamic o02Answer,
    required String o02QuestionText,
    Map<String, dynamic>? allAnswers,
  }) {
    return SchemeMatrixSectionWidget(
      key: key,
      o01Answer: o01Answer,
      o01QuestionText: o01QuestionText,
      o01Options: o01Options,
      onO01Answer: (_) {},
      o02Answer: o02Answer,
      o02QuestionText: o02QuestionText,
      onO02Answer: (_) {},
      answer: answer,
      onMatrixAnswer: (_) {},
      isReadOnly: true,
      allAnswers: allAnswers,
    );
  }

  @override
  State<SchemeMatrixSectionWidget> createState() =>
      _SchemeMatrixSectionWidgetState();
}

class _SchemeMatrixSectionWidgetState extends State<SchemeMatrixSectionWidget> {
  late List<_SchemeItem> _items;
  final List<_SchemeItem> _n13Items = [];
  bool? _n13HasOtherSchemes;
  int? _expandedIndex; // null = all collapsed
  dynamic _o01LocalAnswer;
  dynamic _o02LocalAnswer;

  // Text controllers for free-text fields (keyed by scheme_code + field)
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _o01LocalAnswer = widget.o01Answer;
    _o02LocalAnswer = widget.o02Answer;
    _items = _buildInitialItems();
    _initControllers();
  }

  @override
  void didUpdateWidget(SchemeMatrixSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.o01Answer != widget.o01Answer) {
      _o01LocalAnswer = widget.o01Answer;
    }
    if (oldWidget.o02Answer != widget.o02Answer) {
      _o02LocalAnswer = widget.o02Answer;
    }
    if (oldWidget.answer != widget.answer) {
      // Re-parse if the answer was loaded from DB after widget was created
      final newItems = _buildInitialItems();
      for (int i = 0; i < _items.length && i < newItems.length; i++) {
        final newItem = newItems[i];
        _items[i].status = newItem.status;
        _items[i].utility = newItem.utility;
        _items[i].reason = newItem.reason;
        if (_items[i].schemeCode == 'other') {
          _items[i].schemeName = newItem.schemeName;
        }
        _syncController(_items[i]);
      }
    }
  }

  /// Builds the initial list of scheme items, merging saved data if available.
  /// Stable UUIDs are restored from saved data; new items get a fresh UUID.
  List<_SchemeItem> _buildInitialItems() {
    // Parse saved matrix from answer
    final Map<String, _SchemeItem> savedByCode = {};
    final List<_SchemeItem> savedOthers = [];
    _n13Items.clear();
    final raw = widget.answer;
    if (raw != null) {
      List<dynamic>? list;
      if (raw is List) {
        list = raw;
      } else if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) list = decoded;
        } catch (_) {}
      }
      if (list != null) {
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final parsed = _SchemeItem.fromJson(item);
            if (parsed.schemeCode == 'n13_other') {
              _n13Items.add(parsed);
            } else if (parsed.schemeCode == 'other') {
              savedOthers.add(parsed);
            } else if (parsed.schemeCode.isNotEmpty) {
              savedByCode[parsed.schemeCode] = parsed;
            }
          }
        }
      }
    }
    if (_n13Items.isNotEmpty) {
      _n13HasOtherSchemes = true;
    }

    final result = <_SchemeItem>[];
    for (final def in _kFixedSchemes) {
      final code = def['code']!;
      final defaultName = def['name']!;
      final sector = def['sector'] ?? 'Other Schemes';
      if (code == 'other') {
        if (savedOthers.isNotEmpty) {
          result.addAll(savedOthers);
        } else {
          result.add(
            _SchemeItem(
              id: const Uuid().v4(),
              schemeCode: 'other',
              sector: sector,
              schemeName: '',
            ),
          );
        }
        continue;
      }
      final saved = savedByCode[code];
      if (saved != null) {
        result.add(
          _SchemeItem(
            id: saved.id,
            schemeCode: code,
            sector: sector,
            schemeName: saved.schemeName.isNotEmpty
                ? saved.schemeName
                : defaultName,
            status: saved.status,
            aware: saved.aware,
            applied: saved.applied,
            benefitReceived: saved.benefitReceived,
            benefitTypes: List<String>.from(saved.benefitTypes),
            benefitOtherText: saved.benefitOtherText,
            utility: saved.utility,
            notAvailedReasons: List<String>.from(saved.notAvailedReasons),
            reason: saved.reason,
            applicationStatus: saved.applicationStatus,
            recipientMemberId: saved.recipientMemberId,
            financialYear: saved.financialYear,
            assistingAgencies: List<String>.from(saved.assistingAgencies),
            assistingAgency: saved.assistingAgency,
            assistanceNeeded: List<String>.from(saved.assistanceNeeded),
            n12NeedsAssistance: saved.n12NeedsAssistance,
            apgFacilitationRequested: saved.apgFacilitationRequested,
          ),
        );
      } else {
        result.add(
          _SchemeItem(
            id: const Uuid().v4(),
            schemeCode: code,
            sector: sector,
            schemeName: defaultName,
          ),
        );
      }
    }
    return result;
  }

  TextEditingController _ctrl(String key, String initialText) {
    return _controllers.putIfAbsent(
      key,
      () => TextEditingController(text: initialText),
    );
  }

  List<Map<String, String>> _getHouseholdMembers() {
    final raw =
        widget.allAnswers?['B8_members'] ??
        widget.allAnswers?['household_members'] ??
        widget.allAnswers?['b1_members'];
    final list = <Map<String, String>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final id = item['member_id']?.toString() ?? '';
          final name = item['member_name']?.toString() ?? '';
          if (id.isNotEmpty) {
            list.add({'id': id, 'label': name.isNotEmpty ? '$id – $name' : id});
          }
        }
      }
    }
    return list;
  }

  String _schemeBriefing(String code) {
    switch (code) {
      case 'ration_card':
        return 'National Food Security Act (NFSA) / PDS subsidized foodgrains for eligible households.';
      case 'kisan_credit_card':
        return 'Short-term institutional crop/livestock working capital credit at subsidized interest rates.';
      case 'mgnrega_job_card':
        return 'Guaranteed 100 days of unskilled wage employment (VB-G RAM G / MGNREGA) per financial year for rural households.';
      case 'pm_kisan':
      case 'pmkisan':
        return 'Direct income support of ₹6,000/year in 3 equal installments to eligible landholding farmer families.';
      case 'pmfby':
      case 'crop_insurance':
        return 'Pradhan Mantri Fasal Bima Yojana: crop insurance against natural calamities, pests, and diseases.';
      case 'shg_membership':
        return 'Self-Help Group (NRLM/SRLM) membership for savings, revolving fund, and livelihood credit.';
      case 'fpo_membership':
        return 'Farmer Producer Organization membership for collective input procurement and produce marketing.';
      case 'soil_health_card':
      case 'soil_health':
        return 'Soil testing and nutrient dosage recommendation card issued by Agriculture Department.';
      default:
        return 'Central or State Government welfare / agricultural support scheme.';
    }
  }

  void _initControllers() {
    for (final item in _items) {
      _ctrl('${item.id}_utility', item.utility);
      _ctrl('${item.id}_reason', item.reason);
      _ctrl('${item.id}_year', item.financialYear);
      _ctrl('${item.id}_agency', item.assistingAgency);
      _ctrl('${item.id}_benefit_other', item.benefitOtherText);
      if (item.schemeCode == 'other') {
        _ctrl('${item.id}_other_name', item.schemeName);
      }
    }
    for (final item in _n13Items) {
      _ctrl('${item.id}_n13_name', item.schemeName);
      _ctrl('${item.id}_n13_dept', item.implementingDepartment);
      _ctrl('${item.id}_n13_benefit', item.n13BenefitText);
    }
  }

  void _syncController(_SchemeItem item) {
    void sync(String key, String val) {
      final c = _ctrl(key, val);
      if (c.text != val) c.text = val;
    }

    sync('${item.id}_utility', item.utility);
    sync('${item.id}_reason', item.reason);
    sync('${item.id}_year', item.financialYear);
    sync('${item.id}_agency', item.assistingAgency);
    sync('${item.id}_benefit_other', item.benefitOtherText);
    if (item.schemeCode == 'other') {
      sync('${item.id}_other_name', item.schemeName);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _notifyChange() {
    final matrix = [
      ..._items.map((i) => i.toJson()),
      ..._n13Items.map((i) => i.toJson()),
    ];
    widget.onMatrixAnswer(matrix);
  }

  void _onStatusChanged(_SchemeItem item, String newStatus) {
    setState(() {
      if (newStatus == 'availed') {
        item.reason = '';
        _controllers['${item.id}_reason']?.text = '';
      } else if (newStatus == 'not_availed') {
        item.utility = '';
        _controllers['${item.id}_utility']?.text = '';
      }
      item.status = newStatus;
    });
    _notifyChange();
  }

  void _onUtilityChanged(_SchemeItem item, String value) {
    item.utility = value;
    _notifyChange();
  }

  void _onReasonChanged(_SchemeItem item, String value) {
    item.reason = value;
    _notifyChange();
  }

  void _onOtherNameChanged(_SchemeItem item, String value) {
    item.schemeName = value;
    _notifyChange();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section header ──────────────────────────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Section N: Access to Government Schemes & Services',
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ── O-01: Awareness of Govt. schemes ───────────────────────────────
        _buildO01Card(theme),
        const SizedBox(height: 12),

        // ── O-02: Have you availed any scheme? ─────────────────────────────
        _buildO02Card(theme),
        const SizedBox(height: 16),

        // ── Scheme / Service Details heading ───────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.blue.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.blue.withAlpha(51)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: Colors.blue[700],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tap a scheme to expand it and enter details.',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.blue[800],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Sector-wise expandable scheme accordions ────────────────────────
        ..._buildSectorAccordions(theme),
        const SizedBox(height: 12),
        // ── N13: Other Central / State Government Schemes ───────────────────
        _buildOtherSchemesN13Card(theme),
      ],
    );
  }

  Widget _buildOtherSchemesN13Card(ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'N13. Other Central / State Government Schemes',
              style: GoogleFonts.manrope(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Are you receiving benefits from any other government scheme not listed above?',
              style: GoogleFonts.manrope(
                fontSize: 12.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Yes'),
                  selected: _n13HasOtherSchemes == true,
                  selectedColor: AppTheme.primaryContainer,
                  onSelected: widget.isReadOnly
                      ? null
                      : (_) {
                          setState(() {
                            _n13HasOtherSchemes = true;
                            if (_n13Items.isEmpty) {
                              _n13Items.add(
                                _SchemeItem(
                                  id: const Uuid().v4(),
                                  schemeCode: 'n13_other',
                                  sector: 'Other Schemes',
                                  schemeName: '',
                                ),
                              );
                            }
                          });
                          _notifyChange();
                        },
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('No'),
                  selected: _n13HasOtherSchemes == false,
                  selectedColor: AppTheme.primaryContainer,
                  onSelected: widget.isReadOnly
                      ? null
                      : (_) {
                          setState(() {
                            _n13HasOtherSchemes = false;
                            _n13Items.clear();
                          });
                          _notifyChange();
                        },
                ),
              ],
            ),
            if (_n13HasOtherSchemes == true) ...[
              const SizedBox(height: 12),
              Text(
                'Record each additional scheme separately. If the respondent does not know the official scheme name, record the locally used name or describe the benefit received.',
                style: GoogleFonts.manrope(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              ..._n13Items.asMap().entries.map((entry) {
                final idx = entry.key;
                final rec = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Other scheme record ${idx + 1}',
                              style: GoogleFonts.manrope(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          if (_n13Items.length > 1 && !widget.isReadOnly)
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 18,
                              ),
                              onPressed: () {
                                setState(() => _n13Items.removeAt(idx));
                                _notifyChange();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _buildTextField(
                        controller: _ctrl('${rec.id}_n13_name', rec.schemeName),
                        hint: 'Scheme name / locally known name',
                        onChanged: (v) {
                          rec.schemeName = v;
                          _notifyChange();
                        },
                      ),
                      const SizedBox(height: 8),
                      _buildTextField(
                        controller: _ctrl(
                          '${rec.id}_n13_dept',
                          rec.implementingDepartment,
                        ),
                        hint: 'Implementing department (if known)',
                        onChanged: (v) {
                          rec.implementingDepartment = v;
                          _notifyChange();
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildChoiceRow(
                        label: 'Scheme category',
                        options: const ['Central', 'State', 'Not sure'],
                        selectedValue: rec.schemeCategory,
                        onSelected: (v) {
                          setState(() => rec.schemeCategory = v);
                          _notifyChange();
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildTextField(
                        controller: _ctrl(
                          '${rec.id}_n13_benefit',
                          rec.n13BenefitText,
                        ),
                        hint: 'Benefit received / support provided',
                        maxLines: 2,
                        onChanged: (v) {
                          rec.n13BenefitText = v;
                          _notifyChange();
                        },
                      ),
                    ],
                  ),
                );
              }),
              if (!widget.isReadOnly)
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _n13Items.add(
                        _SchemeItem(
                          id: const Uuid().v4(),
                          schemeCode: 'n13_other',
                          sector: 'Other Schemes',
                          schemeName: '',
                        ),
                      );
                    });
                    _notifyChange();
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Another Scheme'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  // ── O-01 card ─────────────────────────────────────────────────────────────

  Widget _buildO01Card(ThemeData theme) {
    final questionText = widget.o01QuestionText.isNotEmpty
        ? widget.o01QuestionText
        : 'Awareness of Govt. schemes:';
    final options = widget.o01Options.isNotEmpty
        ? widget.o01Options
        : ['Fully aware', 'Partially aware', 'Not aware'];
    final currentAnswer = (_o01LocalAnswer ?? widget.o01Answer)?.toString() ?? '';

    return Container(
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
      padding: const EdgeInsets.all(16),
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
                child: Text(
                  'N-01',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  questionText,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((opt) {
              final isSelected =
                  currentAnswer.trim().toLowerCase() ==
                  opt.trim().toLowerCase();
              return GestureDetector(
                onTap: widget.isReadOnly
                    ? null
                    : () {
                        setState(() => _o01LocalAnswer = opt);
                        widget.onO01Answer(opt);
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primary.withAlpha(26)
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primary.withAlpha(153)
                          : theme.colorScheme.outline.withAlpha(51),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Text(
                    opt,
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? AppTheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── O-02 card ─────────────────────────────────────────────────────────────

  Widget _buildO02Card(ThemeData theme) {
    final questionText = widget.o02QuestionText.isNotEmpty
        ? widget.o02QuestionText
        : 'Have you availed any scheme?';
    // Normalise: stored as option_value from DB (e.g. "yes"/"no") or
    // display text ("Yes"/"No"). Compare case-insensitively.
    final rawAnswer =
        (_o02LocalAnswer ?? widget.o02Answer)?.toString().trim().toLowerCase() ??
        '';
    final isYes = rawAnswer == 'yes';
    final isNo = rawAnswer == 'no';

    return Container(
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
      padding: const EdgeInsets.all(16),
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
                child: Text(
                  'N-02',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  questionText,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildYesNoButton(
                  theme: theme,
                  label: 'Yes',
                  isSelected: isYes,
                  selectedColor: AppTheme.success,
                  onTap: () {
                    setState(() => _o02LocalAnswer = 'yes');
                    widget.onO02Answer('yes');
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildYesNoButton(
                  theme: theme,
                  label: 'No',
                  isSelected: isNo,
                  selectedColor: AppTheme.error,
                  onTap: () {
                    setState(() => _o02LocalAnswer = 'no');
                    widget.onO02Answer('no');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildYesNoButton({
    required ThemeData theme,
    required String label,
    required bool isSelected,
    required Color selectedColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: widget.isReadOnly ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? selectedColor.withAlpha(26)
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? selectedColor.withAlpha(153)
                : theme.colorScheme.outline.withAlpha(51),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? selectedColor
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  // ── Sector-wise expandable menu ───────────────────────────────────────────

  List<Widget> _buildSectorAccordions(ThemeData theme) {
    final sectorOrder = <String>[];
    final sectorIndices = <String, List<int>>{};
    for (int i = 0; i < _items.length; i++) {
      final sec = _items[i].sector.isNotEmpty
          ? _items[i].sector
          : 'Other Schemes';
      if (!sectorIndices.containsKey(sec)) {
        sectorOrder.add(sec);
        sectorIndices[sec] = [];
      }
      sectorIndices[sec]!.add(i);
    }

    return sectorOrder.map((sector) {
      final indices = sectorIndices[sector]!;
      final availedCount = indices
          .where((idx) => _items[idx].status == 'availed')
          .length;
      final filledCount = indices
          .where(
            (idx) =>
                _items[idx].aware.isNotEmpty ||
                _items[idx].applied.isNotEmpty ||
                _items[idx].benefitReceived.isNotEmpty ||
                _items[idx].status.isNotEmpty,
          )
          .length;
      final containsExpanded =
          _expandedIndex != null && indices.contains(_expandedIndex);

      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outline.withAlpha(60)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded:
                  containsExpanded || sectorOrder.first == sector,
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      sector,
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$filledCount/${indices.length}${availedCount > 0 ? ' · $availedCount availed' : ''}',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              children: [
                for (final idx in indices) ...[
                  _buildSchemeCard(theme, idx),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  void _syncDerivedStatus(_SchemeItem item) {
    if (item.benefitReceived == 'Yes' || item.benefitReceived == 'Partly') {
      item.status = 'availed';
    } else if (item.benefitReceived == 'No' || item.applied == 'No') {
      item.status = 'not_availed';
    }
  }

  Widget _buildChoiceRow({
    required String label,
    required List<String> options,
    required String selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: options.map((opt) {
            final isSelected = selectedValue == opt;
            return ChoiceChip(
              label: Text(opt, style: const TextStyle(fontSize: 11.5)),
              selected: isSelected,
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (v) {
                      if (!v) return;
                      onSelected(opt);
                    },
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Scheme card ───────────────────────────────────────────────────────────

  Widget _buildSchemeCard(ThemeData theme, int index) {
    final item = _items[index];
    final isExpanded = _expandedIndex == index;
    final isOther = item.schemeCode == 'other';
    final displayName = isOther
        ? (item.schemeName.isNotEmpty ? item.schemeName : 'Other (if any)')
        : item.schemeName;

    // Status indicator color
    Color? statusColor;
    if (item.status == 'availed') {
      statusColor = AppTheme.success;
    } else if (item.status == 'not_availed') {
      statusColor = AppTheme.error;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isExpanded
              ? AppTheme.primary.withAlpha(128)
              : theme.colorScheme.outline.withAlpha(51),
          width: isExpanded ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isExpanded ? 15 : 8),
            blurRadius: isExpanded ? 8 : 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header row (always visible)
          InkWell(
            onTap: widget.isReadOnly
                ? null
                : () {
                    setState(() {
                      _expandedIndex = isExpanded ? null : index;
                    });
                  },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  // Index badge
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: isExpanded
                          ? AppTheme.primary
                          : AppTheme.primaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${index + 1}',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isExpanded ? Colors.white : AppTheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Scheme name
                  Expanded(
                    child: Text(
                      displayName,
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Status chip
                  if (item.status.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor?.withAlpha(26),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color:
                              statusColor?.withAlpha(102) ?? Colors.transparent,
                        ),
                      ),
                      child: Text(
                        item.status == 'availed' ? 'Availed' : 'Not availed',
                        style: GoogleFonts.manrope(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.info_outline, size: 18),
                    color: AppTheme.primary,
                    tooltip: 'Scheme Info',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(displayName),
                          content: Text(_schemeBriefing(item.schemeCode)),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                  // Chevron
                  AnimatedRotation(
                    turns: isExpanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: isExpanded
                          ? AppTheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Expanded content
          if (isExpanded) ...[
            Divider(
              height: 1,
              thickness: 1,
              color: AppTheme.primary.withAlpha(51),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // "Other" scheme name field
                  if (isOther) ...[
                    Text(
                      'Scheme / Service Name',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _ctrl(
                        '${item.id}_other_name',
                        item.schemeName,
                      ),
                      hint: 'Enter scheme or service name',
                      onChanged: (v) => _onOtherNameChanged(item, v),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // N4: Awareness per scheme
                  _buildChoiceRow(
                    label: 'N4. Awareness of this scheme',
                    options: const ['Aware', 'Partially aware', 'Not aware'],
                    selectedValue: item.aware,
                    onSelected: (v) {
                      setState(() => item.aware = v);
                      _notifyChange();
                    },
                  ),
                  const SizedBox(height: 12),

                  // N5: Applied for this scheme?
                  _buildChoiceRow(
                    label: 'N5. Has any household member applied?',
                    options: const ['Yes', 'No', "Don't know"],
                    selectedValue: item.applied,
                    onSelected: (v) {
                      setState(() {
                        item.applied = v;
                        if (v != 'Yes') {
                          item.applicationStatus = '';
                        }
                        _syncDerivedStatus(item);
                      });
                      _notifyChange();
                    },
                  ),

                  // N6: Application status (only if N5 == Yes)
                  if (item.applied == 'Yes') ...[
                    const SizedBox(height: 12),
                    _buildChoiceRow(
                      label: 'N6. Application status',
                      options: const [
                        'Pending / Under process',
                        'Approved',
                        'Rejected',
                        'Other / Not known',
                      ],
                      selectedValue: item.applicationStatus,
                      onSelected: (v) {
                        setState(() => item.applicationStatus = v);
                        _notifyChange();
                      },
                    ),
                  ],
                  const SizedBox(height: 12),

                  // N7: Benefit received?
                  _buildChoiceRow(
                    label: 'N7. Has any household member received benefits?',
                    options: const ['Yes', 'No', 'Partly', 'Not applicable'],
                    selectedValue: item.benefitReceived,
                    onSelected: (v) {
                      setState(() {
                        item.benefitReceived = v;
                        _syncDerivedStatus(item);
                      });
                      _notifyChange();
                    },
                  ),
                  const SizedBox(height: 14),

                  // Overall Status selection (kept in sync with N5/N7)
                  Text(
                    'Overall Status',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatusButton(
                          label: 'Availed',
                          icon: Icons.check_circle_outline_rounded,
                          isSelected: item.status == 'availed',
                          selectedColor: AppTheme.success,
                          onTap: () {
                            if (item.benefitReceived.isEmpty) {
                              item.benefitReceived = 'Yes';
                            }
                            _onStatusChanged(item, 'availed');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatusButton(
                          label: 'Not availed',
                          icon: Icons.cancel_outlined,
                          isSelected: item.status == 'not_availed',
                          selectedColor: AppTheme.error,
                          onTap: () {
                            if (item.benefitReceived.isEmpty) {
                              item.benefitReceived = 'No';
                            }
                            _onStatusChanged(item, 'not_availed');
                          },
                        ),
                      ),
                    ],
                  ),

                  // N8, Member & N10 fields (shown when availed / partly received)
                  if (item.status == 'availed' ||
                      item.benefitReceived == 'Yes' ||
                      item.benefitReceived == 'Partly') ...[
                    const SizedBox(height: 16),
                    Text(
                      'N8. Type of benefit received (Select all applicable)',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _kN8BenefitTypes.map((opt) {
                        final selected = item.benefitTypes.contains(opt);
                        return FilterChip(
                          label: Text(
                            opt,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: selected,
                          selectedColor: AppTheme.primaryContainer,
                          onSelected: widget.isReadOnly
                              ? null
                              : (val) {
                                  setState(() {
                                    if (val) {
                                      if (!item.benefitTypes.contains(opt)) {
                                        item.benefitTypes.add(opt);
                                      }
                                    } else {
                                      item.benefitTypes.remove(opt);
                                      if (opt == 'Others (Specify)') {
                                        item.benefitOtherText = '';
                                        _controllers['${item.id}_benefit_other']
                                            ?.clear();
                                      }
                                    }
                                  });
                                  _notifyChange();
                                },
                        );
                      }).toList(),
                    ),
                    if (item.benefitTypes.contains('Others (Specify)')) ...[
                      const SizedBox(height: 8),
                      _buildTextField(
                        controller: _ctrl(
                          '${item.id}_benefit_other',
                          item.benefitOtherText,
                        ),
                        hint: 'Specify other benefit type',
                        onChanged: (v) {
                          item.benefitOtherText = v;
                          _notifyChange();
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Utility',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _ctrl('${item.id}_utility', item.utility),
                      hint: 'Describe how this scheme was useful',
                      onChanged: (v) => _onUtilityChanged(item, v),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'N10. Year / financial year received',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _ctrl('${item.id}_year', item.financialYear),
                      hint: 'e.g. 2025-26; allow multiple entries',
                      onChanged: (v) {
                        item.financialYear = v;
                        _notifyChange();
                      },
                    ),
                    if (_getHouseholdMembers().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            _getHouseholdMembers().any(
                              (m) => m['id'] == item.recipientMemberId,
                            )
                            ? item.recipientMemberId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Recipient Household Member',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: _getHouseholdMembers()
                            .map(
                              (m) => DropdownMenuItem(
                                value: m['id'],
                                child: Text(
                                  m['label']!,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: widget.isReadOnly
                            ? null
                            : (v) {
                                setState(
                                  () => item.recipientMemberId = v ?? '',
                                );
                                _notifyChange();
                              },
                      ),
                    ],
                  ],

                  // N9: Structured Reasons (shown when not availed)
                  if (item.status == 'not_availed' ||
                      item.benefitReceived == 'No' ||
                      item.applied == 'No') ...[
                    const SizedBox(height: 16),
                    Text(
                      'N9. Reason(s) for not availing / not applying',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _kN9ReasonOptions.map((opt) {
                        final selected = item.notAvailedReasons.contains(opt);
                        return FilterChip(
                          label: Text(
                            opt,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: selected,
                          selectedColor: AppTheme.primaryContainer,
                          onSelected: widget.isReadOnly
                              ? null
                              : (val) {
                                  setState(() {
                                    if (val) {
                                      if (!item.notAvailedReasons.contains(
                                        opt,
                                      )) {
                                        item.notAvailedReasons.add(opt);
                                      }
                                    } else {
                                      item.notAvailedReasons.remove(opt);
                                    }
                                  });
                                  _notifyChange();
                                },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _ctrl('${item.id}_reason', item.reason),
                      hint: 'Additional details (if any)',
                      onChanged: (v) => _onReasonChanged(item, v),
                      maxLines: 2,
                    ),
                  ],

                  // N11: Assisting agency (shown if applied or received; 'No one' exclusive)
                  if (item.applied == 'Yes' ||
                      item.benefitReceived == 'Yes' ||
                      item.benefitReceived == 'Partly' ||
                      item.status == 'availed') ...[
                    const SizedBox(height: 16),
                    Text(
                      'N11. Who helped the household access this scheme?',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _kN11AgencyOptions.map((opt) {
                        final selected = item.assistingAgencies.contains(opt);
                        return FilterChip(
                          label: Text(
                            opt,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: selected,
                          selectedColor: AppTheme.primaryContainer,
                          onSelected: widget.isReadOnly
                              ? null
                              : (val) {
                                  setState(() {
                                    if (opt == 'No one') {
                                      item.assistingAgencies = val
                                          ? ['No one']
                                          : [];
                                    } else {
                                      item.assistingAgencies.remove('No one');
                                      if (val) {
                                        if (!item.assistingAgencies.contains(
                                          opt,
                                        )) {
                                          item.assistingAgencies.add(opt);
                                        }
                                      } else {
                                        item.assistingAgencies.remove(opt);
                                      }
                                    }
                                  });
                                  _notifyChange();
                                },
                        );
                      }).toList(),
                    ),
                    if (item.assistingAgencies.contains('Others (Specify)')) ...[
                      const SizedBox(height: 8),
                      _buildTextField(
                        controller: _ctrl(
                          '${item.id}_agency',
                          item.assistingAgency,
                        ),
                        hint: 'Specify other person / agency',
                        onChanged: (v) {
                          item.assistingAgency = v;
                          _notifyChange();
                        },
                      ),
                    ],
                  ],

                  // N12: Assistance needed (shown if not availed, pending, or requested)
                  if (item.benefitReceived != 'Yes' ||
                      item.applicationStatus == 'Pending / Under process' ||
                      item.n12NeedsAssistance == 'Yes' ||
                      item.n12NeedsAssistance == 'Maybe' ||
                      item.apgFacilitationRequested == true) ...[
                    const SizedBox(height: 16),
                    _buildChoiceRow(
                      label:
                          'N12. Does the household need assistance to access this scheme?',
                      options: const ['Yes', 'No', 'Maybe'],
                      selectedValue: item.n12NeedsAssistance,
                      onSelected: (v) {
                        setState(() {
                          item.n12NeedsAssistance = v;
                          if (v == 'Yes') {
                            item.apgFacilitationRequested = true;
                          } else if (v == 'No') {
                            item.apgFacilitationRequested = false;
                            item.assistanceNeeded.clear();
                          }
                        });
                        _notifyChange();
                      },
                    ),
                    if (item.n12NeedsAssistance == 'Yes' ||
                        item.n12NeedsAssistance == 'Maybe' ||
                        item.apgFacilitationRequested == true) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _kN12AssistanceOptions.map((opt) {
                          final selected = item.assistanceNeeded.contains(opt);
                          return FilterChip(
                            label: Text(
                              opt,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: selected,
                            selectedColor: AppTheme.primaryContainer,
                            onSelected: widget.isReadOnly
                                ? null
                                : (val) {
                                    setState(() {
                                      if (opt == 'None') {
                                        item.assistanceNeeded = val
                                            ? ['None']
                                            : [];
                                      } else {
                                        item.assistanceNeeded.remove('None');
                                        if (val) {
                                          if (!item.assistanceNeeded.contains(
                                            opt,
                                          )) {
                                            item.assistanceNeeded.add(opt);
                                          }
                                        } else {
                                          item.assistanceNeeded.remove(opt);
                                        }
                                      }
                                    });
                                    _notifyChange();
                                  },
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color selectedColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: widget.isReadOnly ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? selectedColor.withAlpha(26)
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? selectedColor.withAlpha(153)
                : theme.colorScheme.outline.withAlpha(51),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? selectedColor
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? selectedColor
                      : theme.colorScheme.onSurfaceVariant,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String> onChanged,
    int maxLines = 1,
  }) {
    final theme = Theme.of(context);
    return TextField(
      controller: controller,
      maxLines: maxLines,
      readOnly: widget.isReadOnly,
      style: GoogleFonts.manrope(
        fontSize: 13,
        color: theme.colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.manrope(
          fontSize: 12,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: theme.colorScheme.outline.withAlpha(102),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: theme.colorScheme.outline.withAlpha(77),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
        ),
        filled: true,
        fillColor: widget.isReadOnly
            ? theme.colorScheme.surfaceContainerHighest
            : theme.colorScheme.surfaceContainerLowest,
      ),
      onChanged: onChanged,
    );
  }
}
