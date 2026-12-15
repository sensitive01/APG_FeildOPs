import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../../theme/app_theme.dart';

// ─── Data model ──────────────────────────────────────────────────────────────

class _EnterpriseItem {
  /// Stable client-generated UUID — generated once, reused on every reopen.
  final String id;
  final String enterpriseCode;
  String enterpriseName; // mutable for "other"
  String currentlyPracticing; // "yes" | "no" | "interested" | ""
  String trainingReceived; // "yes" | "no" | ""
  String
  trainingReceivedDetails; // topic / crop / livestock when trainingReceived == "yes"
  String skillLevel; // "low" | "medium" | "high" | ""
  String needTraining; // "yes" | "no" | ""
  String priorityLevel; // "high" | "medium" | "low" | ""
  List<String> preferredTrainingAreas; // list of area codes
  String otherSpecify; // free text for "other" enterprise name
  String otherTrainingAreaText; // free text for "other" preferred training area
  String otherTopic1;
  String otherTopic2;
  String specificDetails; // specific crop/livestock name(s)

  _EnterpriseItem({
    required this.id,
    required this.enterpriseCode,
    required this.enterpriseName,
    this.currentlyPracticing = '',
    this.trainingReceived = '',
    this.trainingReceivedDetails = '',
    this.skillLevel = '',
    this.needTraining = '',
    this.priorityLevel = '',
    List<String>? preferredTrainingAreas,
    this.otherSpecify = '',
    this.otherTrainingAreaText = '',
    this.otherTopic1 = '',
    this.otherTopic2 = '',
    this.specificDetails = '',
  }) : preferredTrainingAreas = preferredTrainingAreas ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'enterprise_code': enterpriseCode,
    'enterprise_name': enterpriseName,
    'currently_practicing': currentlyPracticing,
    'training_received': trainingReceived,
    'training_received_details': trainingReceivedDetails,
    'skill_level': skillLevel,
    'need_training': needTraining,
    'priority_level': priorityLevel,
    'preferred_training_areas': preferredTrainingAreas,
    'other_specify': otherSpecify,
    'other_training_area_text': otherTrainingAreaText,
    'other_topic_1': otherTopic1,
    'other_topic_2': otherTopic2,
    'specific_details': specificDetails,
  };

  factory _EnterpriseItem.fromJson(Map<String, dynamic> json) {
    final persistedId = (json['id'] as String?)?.trim() ?? '';
    final areas = json['preferred_training_areas'];
    List<String> areaList = [];
    if (areas is List) {
      areaList = areas
          .map((e) => e?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return _EnterpriseItem(
      id: persistedId.isNotEmpty ? persistedId : const Uuid().v4(),
      enterpriseCode: (json['enterprise_code'] as String?) ?? '',
      enterpriseName: (json['enterprise_name'] as String?) ?? '',
      currentlyPracticing: (json['currently_practicing'] as String?) ?? '',
      trainingReceived: (json['training_received'] as String?) ?? '',
      trainingReceivedDetails:
          (json['training_received_details'] as String?) ?? '',
      skillLevel: (json['skill_level'] as String?) ?? '',
      needTraining: (json['need_training'] as String?) ?? '',
      priorityLevel: (json['priority_level'] as String?) ?? '',
      preferredTrainingAreas: areaList,
      otherSpecify: (json['other_specify'] as String?) ?? '',
      otherTrainingAreaText:
          (json['other_training_area_text'] as String?) ?? '',
      otherTopic1: (json['other_topic_1'] as String?) ?? '',
      otherTopic2: (json['other_topic_2'] as String?) ?? '',
      specificDetails: (json['specific_details'] as String?) ?? '',
    );
  }
}

// ─── Fixed enterprise definitions ────────────────────────────────────────────

const List<Map<String, dynamic>> _kFixedEnterprises = [
  {
    'code': 'crop_production',
    'name': 'Agriculture',
    'training_areas': [
      {'code': 'improved_seeds', 'label': 'Improved varieties'},
      {'code': 'seed_production', 'label': 'Seed production'},
      {'code': 'seed_treatment', 'label': 'Seed treatment'},
      {'code': 'nursery_management', 'label': 'Nursery management'},
      {'code': 'planting_methods', 'label': 'Planting methods'},
      {'code': 'spacing_seed_rate', 'label': 'Spacing and seed rate'},
      {'code': 'inm', 'label': 'INM'},
      {'code': 'ipm', 'label': 'IPM'},
      {'code': 'weed_management', 'label': 'Weed management'},
      {'code': 'water_management', 'label': 'Irrigation/water management'},
      {'code': 'mechanisation', 'label': 'Mechanisation'},
      {'code': 'harvesting', 'label': 'Harvesting'},
    ],
  },
  {
    'code': 'horticulture',
    'name': 'Horticulture',
    'training_areas': [
      {'code': 'nursery', 'label': 'Nursery raising'},
      {'code': 'propagation_seed', 'label': 'Propagation/seed production'},
      {'code': 'orchard_establishment', 'label': 'Orchard establishment'},
      {'code': 'pruning', 'label': 'Pruning'},
      {'code': 'canopy_management', 'label': 'Canopy management'},
      {'code': 'nutrient_management', 'label': 'Nutrient management'},
      {'code': 'pest_management', 'label': 'Pest and disease management'},
      {'code': 'protected_cultivation', 'label': 'Protected cultivation'},
      {'code': 'harvesting', 'label': 'Harvesting'},
    ],
  },
  {
    'code': 'livestock',
    'name': 'Livestock',
    'training_areas': [
      {'code': 'breed_mgmt', 'label': 'Improved breeds'},
      {'code': 'feeding', 'label': 'Feeding and nutrition'},
      {'code': 'fodder_production', 'label': 'Fodder production'},
      {'code': 'housing', 'label': 'Housing'},
      {'code': 'breeding', 'label': 'Breeding'},
      {'code': 'vaccination', 'label': 'Vaccination'},
      {'code': 'health_care', 'label': 'Disease management'},
      {'code': 'hygienic_milk', 'label': 'Hygienic milk production'},
    ],
  },
  {
    'code': 'piggery',
    'name': 'Piggery',
    'training_areas': [
      {'code': 'breed', 'label': 'Breed selection'},
      {'code': 'housing', 'label': 'Housing'},
      {'code': 'feed', 'label': 'Feeding'},
      {'code': 'breeding', 'label': 'Breeding'},
      {'code': 'piglet_management', 'label': 'Piglet management'},
      {'code': 'disease_control', 'label': 'Disease prevention'},
      {'code': 'vaccination', 'label': 'Vaccination'},
      {'code': 'marketing', 'label': 'Marketing'},
    ],
  },
  {
    'code': 'poultry',
    'name': 'Poultry',
    'training_areas': [
      {'code': 'backyard', 'label': 'Improved backyard poultry'},
      {'code': 'breeds', 'label': 'Breeds'},
      {'code': 'housing', 'label': 'Housing'},
      {'code': 'feeding', 'label': 'Feeding'},
      {'code': 'vaccination', 'label': 'Vaccination'},
      {'code': 'disease_management', 'label': 'Disease management'},
      {'code': 'egg_production', 'label': 'Egg production'},
      {'code': 'marketing', 'label': 'Marketing'},
    ],
  },
  {
    'code': 'fishery',
    'name': 'Fishery',
    'training_areas': [
      {'code': 'pond_mgmt', 'label': 'Pond preparation'},
      {'code': 'species_selection', 'label': 'Species selection'},
      {'code': 'stocking', 'label': 'Stocking density'},
      {'code': 'feeding_fish', 'label': 'Feeding'},
      {'code': 'water_quality', 'label': 'Water quality'},
      {'code': 'disease_management', 'label': 'Disease management'},
      {'code': 'harvesting', 'label': 'Harvesting'},
      {'code': 'marketing', 'label': 'Marketing'},
    ],
  },
  {
    'code': 'beekeeping',
    'name': 'Beekeeping',
    'training_areas': [
      {'code': 'hive_mgmt', 'label': 'Hive management'},
      {'code': 'colony_management', 'label': 'Colony management'},
      {'code': 'bee_flora', 'label': 'Bee flora'},
      {'code': 'seasonal_management', 'label': 'Seasonal management'},
      {'code': 'honey_extraction', 'label': 'Honey extraction'},
      {'code': 'processing', 'label': 'Processing'},
      {'code': 'packaging', 'label': 'Packaging'},
    ],
  },
  {
    'code': 'mushroom',
    'name': 'Mushroom cultivation',
    'training_areas': [
      {'code': 'spawn', 'label': 'Spawn production'},
      {'code': 'substrate_prep', 'label': 'Substrate preparation'},
      {'code': 'cultivation', 'label': 'Cultivation techniques'},
      {'code': 'env_management', 'label': 'Environmental management'},
      {'code': 'harvesting', 'label': 'Harvesting'},
      {'code': 'processing', 'label': 'Processing'},
      {'code': 'marketing_mushroom', 'label': 'Marketing'},
    ],
  },
  {
    'code': 'food_processing',
    'name': 'Food processing / value addition',
    'training_areas': [
      {'code': 'cleaning', 'label': 'Cleaning'},
      {'code': 'grading', 'label': 'Grading'},
      {'code': 'drying', 'label': 'Drying'},
      {'code': 'milling', 'label': 'Milling'},
      {'code': 'value_addition', 'label': 'Processing'},
      {'code': 'packaging', 'label': 'Packaging'},
      {'code': 'labelling', 'label': 'Labelling'},
      {'code': 'food_safety', 'label': 'Food safety'},
      {'code': 'shelf_life', 'label': 'Shelf-life management'},
    ],
  },
  {
    'code': 'marketing_business',
    'name': 'Marketing and agribusiness',
    'training_areas': [
      {'code': 'business_planning', 'label': 'Business planning'},
      {'code': 'cost_profit', 'label': 'Cost and profit calculation'},
      {'code': 'market_assessment', 'label': 'Market assessment'},
      {'code': 'fpo_formation', 'label': 'FPO formation'},
      {'code': 'branding', 'label': 'Branding'},
      {'code': 'packaging', 'label': 'Packaging'},
      {'code': 'digital_sales', 'label': 'Digital marketing'},
      {'code': 'value_chain', 'label': 'Value-chain development'},
    ],
  },
  {
    'code': 'smart_digital_agriculture',
    'name': 'Smart / digital agriculture',
    'training_areas': [
      {'code': 'mobile_advisory', 'label': 'Mobile advisory applications'},
      {'code': 'gis', 'label': 'GIS'},
      {'code': 'gps', 'label': 'GPS'},
      {'code': 'drone_apps', 'label': 'Drone applications'},
      {'code': 'iot_sensors', 'label': 'IoT sensors'},
      {'code': 'precision_farming', 'label': 'Precision farming'},
      {'code': 'digital_data', 'label': 'Digital data collection'},
      {'code': 'ai_advisory', 'label': 'AI-based advisory'},
    ],
  },
  {
    'code': 'other',
    'name': 'Others (Specify)',
    'training_areas': <Map<String, dynamic>>[],
  },
];

// ─── Widget ───────────────────────────────────────────────────────────────────

/// P2 — Enterprise-wise Training Needs Assessment.
///
/// Shows 11 fixed enterprise accordion cards. One expanded at a time.
/// Stores the complete matrix under "P2-TRAINING-NEEDS" via [onAnswer].
const String kSectionUTrainingExtrasKey = 'U-TRAINING-EXTRAS';

class P2TrainingNeedsSectionWidget extends StatefulWidget {
  /// Current value of `_answers['P2-TRAINING-NEEDS']`.
  final dynamic answer;

  /// Called whenever any enterprise item changes.
  final ValueChanged<dynamic> onAnswer;

  final bool isReadOnly;

  /// Optional set of enterprise codes automatically identified as practiced
  /// from Section D (cropping/enterprises), Section E (livestock), and Section I (processing).
  final Set<String>? practicingEnterprises;

  /// Optional full answers map (used for Section B1 member linkage & U-TRAINING-EXTRAS).
  final Map<String, dynamic>? allAnswers;

  /// Optional callback to persist auxiliary Section U keys (e.g. U-TRAINING-EXTRAS).
  final void Function(String key, dynamic value)? onSaveKey;

  const P2TrainingNeedsSectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
    this.practicingEnterprises,
    this.allAnswers,
    this.onSaveKey,
  });

  @override
  State<P2TrainingNeedsSectionWidget> createState() =>
      _P2TrainingNeedsSectionWidgetState();
}

class _P2TrainingNeedsSectionWidgetState
    extends State<P2TrainingNeedsSectionWidget> {
  late List<_EnterpriseItem> _items;
  int? _expandedIndex; // null = all collapsed
  bool _showPracticedOnly = false;

  final GlobalKey _u1Key = GlobalKey();
  final GlobalKey _u2Key = GlobalKey();
  final GlobalKey _u3to5Key = GlobalKey();
  final GlobalKey _u6to11Key = GlobalKey();

  void _scrollToSection(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  // Text controllers for free-text fields
  final Map<String, TextEditingController> _controllers = {};

  // ── U1, U3–U11 Extras State ────────────────────────────────────────────────
  bool? _receivedPastTraining;
  final List<Map<String, dynamic>> _pastTrainings = [];
  final Set<String> _preferredTrainingModes = {};
  String? _trainingBarrier;
  String _trainingBarrierOther = '';
  String? _householdWillingToTrain;
  final Set<String> _willingMemberIds = {};

  final _trainingBarrierOtherCtrl = TextEditingController();

  String? _interestedInStartup;
  final Set<String> _preferredStartupActivities = {};
  String _preferredStartupOther = '';
  final Set<String> _ownershipModels = {};
  String _ownershipOther = '';
  final Set<String> _startupSupportRequired = {};
  String _startupSupportOther = '';
  String? _willingToInvestOwnFunds;
  String? _investmentBudgetBracket;

  final _preferredStartupOtherCtrl = TextEditingController();
  final _ownershipOtherCtrl = TextEditingController();
  final _startupSupportOtherCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _items = _buildInitialItems();
    _initControllers();
    _loadExtras();
  }

  void _loadExtras() {
    final raw = widget.allAnswers?[kSectionUTrainingExtrasKey];
    Map<String, dynamic> data = {};
    if (raw is Map) {
      data = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    _receivedPastTraining = data['received_past_training'] as bool?;
    _pastTrainings.clear();
    if (data['past_trainings'] is List) {
      for (final t in data['past_trainings']) {
        if (t is Map) _pastTrainings.add(Map<String, dynamic>.from(t));
      }
    }
    _preferredTrainingModes.clear();
    if (data['preferred_training_modes'] is List) {
      _preferredTrainingModes.addAll(
        (data['preferred_training_modes'] as List).map((e) => e.toString()),
      );
    }
    final rawBarrier = data['training_barrier'];
    if (rawBarrier is String && rawBarrier.isNotEmpty) {
      _trainingBarrier = rawBarrier;
    } else if (data['training_barriers'] is List &&
        (data['training_barriers'] as List).isNotEmpty) {
      _trainingBarrier = (data['training_barriers'] as List).first.toString();
    } else {
      _trainingBarrier = null;
    }
    _trainingBarrierOther = (data['training_barrier_other'] as String?) ?? '';
    _trainingBarrierOtherCtrl.text = _trainingBarrierOther;
    final rawWillingTrain = data['household_willing_to_train'];
    if (rawWillingTrain is bool) {
      _householdWillingToTrain = rawWillingTrain ? 'Yes' : 'No';
    } else if (rawWillingTrain is String && rawWillingTrain.isNotEmpty) {
      _householdWillingToTrain = rawWillingTrain;
    } else {
      _householdWillingToTrain = null;
    }
    _willingMemberIds.clear();
    if (data['willing_member_ids'] is List) {
      _willingMemberIds.addAll(
        (data['willing_member_ids'] as List).map((e) => e.toString()),
      );
    }
    final rawInterested = data['interested_in_startup'];
    if (rawInterested is bool) {
      _interestedInStartup = rawInterested ? 'Yes' : 'No';
    } else if (rawInterested is String && rawInterested.isNotEmpty) {
      _interestedInStartup = rawInterested;
    } else {
      _interestedInStartup = null;
    }

    _preferredStartupActivities.clear();
    if (data['preferred_startup_activities'] is List) {
      _preferredStartupActivities.addAll(
        (data['preferred_startup_activities'] as List).map((e) => e.toString()),
      );
    } else if (data['preferred_startup_activity'] is String &&
        (data['preferred_startup_activity'] as String).isNotEmpty) {
      _preferredStartupActivities.add(
        data['preferred_startup_activity'] as String,
      );
    }
    _preferredStartupOther = (data['preferred_startup_other'] as String?) ?? '';
    _preferredStartupOtherCtrl.text = _preferredStartupOther;

    _ownershipModels.clear();
    if (data['ownership_models'] is List) {
      _ownershipModels.addAll(
        (data['ownership_models'] as List).map((e) => e.toString()),
      );
    } else if (data['ownership_model'] is String &&
        (data['ownership_model'] as String).isNotEmpty) {
      final legacy = data['ownership_model'] as String;
      _ownershipModels.add(legacy == 'SHG' ? 'Women SHG' : legacy);
    }
    _ownershipOther = (data['ownership_other'] as String?) ?? '';
    _ownershipOtherCtrl.text = _ownershipOther;

    _startupSupportRequired.clear();
    if (data['startup_support_required'] is List) {
      _startupSupportRequired.addAll(
        (data['startup_support_required'] as List).map((e) => e.toString()),
      );
    }
    _startupSupportOther = (data['startup_support_other'] as String?) ?? '';
    _startupSupportOtherCtrl.text = _startupSupportOther;

    final rawWillingInvest = data['willing_to_invest_own_funds'];
    if (rawWillingInvest is bool) {
      _willingToInvestOwnFunds = rawWillingInvest ? 'Yes' : 'No';
    } else if (rawWillingInvest is String && rawWillingInvest.isNotEmpty) {
      _willingToInvestOwnFunds = rawWillingInvest;
    } else {
      _willingToInvestOwnFunds = null;
    }
    _investmentBudgetBracket = data['investment_budget_bracket'] as String?;
  }

  void _notifyExtras() {
    if (widget.isReadOnly) return;
    final payload = {
      'received_past_training': _receivedPastTraining,
      'past_trainings': _pastTrainings,
      'preferred_training_modes': _preferredTrainingModes.toList(),
      'training_barrier': _trainingBarrier,
      'training_barriers': _trainingBarrier != null
          ? [_trainingBarrier!]
          : <String>[],
      'training_barrier_other': _trainingBarrier == 'Others (Specify)'
          ? _trainingBarrierOther
          : '',
      'household_willing_to_train': _householdWillingToTrain,
      'willing_member_ids': _willingMemberIds.toList(),
      'interested_in_startup': _interestedInStartup,
      'preferred_startup_activities': _preferredStartupActivities.toList(),
      'preferred_startup_other':
          _preferredStartupActivities.contains('Others (Specify)')
              ? _preferredStartupOther
              : '',
      'ownership_models': _ownershipModels.toList(),
      'ownership_other': _ownershipModels.contains('Others (Specify)')
          ? _ownershipOther
          : '',
      'startup_support_required': _startupSupportRequired.toList(),
      'startup_support_other':
          _startupSupportRequired.contains('Others (Specify)')
              ? _startupSupportOther
              : '',
      'willing_to_invest_own_funds': _willingToInvestOwnFunds,
      'investment_budget_bracket': _investmentBudgetBracket,
    };
    widget.onSaveKey?.call(kSectionUTrainingExtrasKey, payload);
    if (widget.allAnswers != null) {
      widget.allAnswers![kSectionUTrainingExtrasKey] = payload;
    }
  }

  List<Map<String, String>> _getHouseholdMembers() {
    final raw =
        widget.allAnswers?['b1_members'] ??
        widget.allAnswers?['B8_members'] ??
        widget.allAnswers?['household_members'];
    final list = <Map<String, String>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final id = (item['member_id'] ?? item['id'])?.toString() ?? '';
          final name =
              (item['member_name'] ?? item['name'] ?? item['full_name'])
                  ?.toString() ??
              '';
          if (id.isNotEmpty) {
            list.add({'id': id, 'label': name.isNotEmpty ? '$id – $name' : id});
          }
        }
      }
    }
    return list;
  }

  @override
  void didUpdateWidget(P2TrainingNeedsSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer ||
        !setEquals(
          oldWidget.practicingEnterprises,
          widget.practicingEnterprises,
        )) {
      final newItems = _buildInitialItems();
      for (int i = 0; i < _items.length && i < newItems.length; i++) {
        final newItem = newItems[i];
        if (oldWidget.answer != widget.answer) {
          _items[i].currentlyPracticing = newItem.currentlyPracticing;
          _items[i].trainingReceived = newItem.trainingReceived;
          _items[i].skillLevel = newItem.skillLevel;
          _items[i].needTraining = newItem.needTraining;
          _items[i].priorityLevel = newItem.priorityLevel;
          _items[i].preferredTrainingAreas = newItem.preferredTrainingAreas;
          _items[i].otherSpecify = newItem.otherSpecify;
          _items[i].otherTrainingAreaText = newItem.otherTrainingAreaText;
          _items[i].specificDetails = newItem.specificDetails;
          if (_items[i].enterpriseCode.startsWith('other')) {
            _items[i].enterpriseName = newItem.enterpriseName;
          }
        } else if (_items[i].currentlyPracticing.isEmpty &&
            newItem.currentlyPracticing.isNotEmpty) {
          _items[i].currentlyPracticing = newItem.currentlyPracticing;
        }
        _syncControllers(_items[i]);
      }
    }
  }

  /// Builds the initial list of enterprise items, merging saved data if available.
  List<_EnterpriseItem> _buildInitialItems() {
    final Map<String, _EnterpriseItem> savedByCode = {};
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
            final parsed = _EnterpriseItem.fromJson(item);
            if (parsed.enterpriseCode.isNotEmpty) {
              savedByCode[parsed.enterpriseCode] = parsed;
            }
          }
        }
      }
    }

    return _kFixedEnterprises.map((def) {
      final code = def['code'] as String;
      final defaultName = def['name'] as String;
      final isAutoPracticed =
          widget.practicingEnterprises?.contains(code) ?? false;

      if (savedByCode.containsKey(code)) {
        final existing = savedByCode[code]!;
        if (existing.currentlyPracticing.isEmpty && isAutoPracticed) {
          existing.currentlyPracticing = 'yes';
        }
        return existing;
      }
      // New item — generate a stable UUID now
      return _EnterpriseItem(
        id: const Uuid().v4(),
        enterpriseCode: code,
        enterpriseName: defaultName,
        currentlyPracticing: isAutoPracticed ? 'yes' : '',
      );
    }).toList();
  }

  void _initControllers() {
    for (final item in _items) {
      _syncControllers(item);
    }
  }

  void _syncControllers(_EnterpriseItem item) {
    final otherAreaKey = '${item.enterpriseCode}_other_area';
    _controllers.putIfAbsent(otherAreaKey, () => TextEditingController());
    if (_controllers[otherAreaKey]!.text != item.otherTrainingAreaText) {
      _controllers[otherAreaKey]!.text = item.otherTrainingAreaText;
    }
    if (item.enterpriseCode.startsWith('other')) {
      final nameKey = '${item.enterpriseCode}_enterprise_name';
      _controllers.putIfAbsent(nameKey, () => TextEditingController());
      final displayName = item.enterpriseName.startsWith('Other')
          ? ''
          : item.enterpriseName;
      if (_controllers[nameKey]!.text != displayName) {
        _controllers[nameKey]!.text = displayName;
      }
    }
    if (const [
      'crop_production',
      'horticulture',
      'livestock',
    ].contains(item.enterpriseCode)) {
      final specKey = '${item.enterpriseCode}_specific_details';
      _controllers.putIfAbsent(specKey, () => TextEditingController());
      if (_controllers[specKey]!.text != item.specificDetails) {
        _controllers[specKey]!.text = item.specificDetails;
      }
    }
    final trKey = '${item.enterpriseCode}_training_received_details';
    _controllers.putIfAbsent(trKey, () => TextEditingController());
    if (_controllers[trKey]!.text != item.trainingReceivedDetails) {
      _controllers[trKey]!.text = item.trainingReceivedDetails;
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _trainingBarrierOtherCtrl.dispose();
    _preferredStartupOtherCtrl.dispose();
    _ownershipOtherCtrl.dispose();
    _startupSupportOtherCtrl.dispose();
    super.dispose();
  }

  void _notifyChange() {
    widget.onAnswer(_items.map((e) => e.toJson()).toList());
  }

  void _updateItem(int index, void Function(_EnterpriseItem) updater) {
    setState(() {
      updater(_items[index]);
    });
    _notifyChange();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Section U: Skill-Based Need Assessment & Training',
                style: GoogleFonts.manrope(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A2B4A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'For each enterprise, please provide the following information.',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
        // Quick-jump pills for U1 / U2 / U3-U5 / U6-U11
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              _quickJumpPill('U1 Past Training', _u1Key),
              const SizedBox(width: 8),
              _quickJumpPill('U2 Matrix (${_items.length})', _u2Key),
              const SizedBox(width: 8),
              _quickJumpPill('U3–U5 Preferences', _u3to5Key),
              const SizedBox(width: 8),
              _quickJumpPill('U6–U11 Enterprise', _u6to11Key),
            ],
          ),
        ),
        // U1: Past Training History (Last 5 Years)
        KeyedSubtree(key: _u1Key, child: _buildU1PastTrainingCard()),
        const SizedBox(height: 14),
        // U2: Enterprise cards
        KeyedSubtree(
          key: _u2Key,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'U2. Enterprise-Wise Skill & Training Needs Matrix',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A2B4A),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: Text(
                  'Practiced only',
                  style: GoogleFonts.manrope(fontSize: 11),
                ),
                selected: _showPracticedOnly,
                selectedColor: AppTheme.primaryContainer,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: (v) => setState(() => _showPracticedOnly = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ...List.generate(_items.length, (i) {
          final item = _items[i];
          if (_showPracticedOnly) {
            final isPracticed =
                widget.practicingEnterprises?.contains(item.enterpriseCode) ==
                    true ||
                item.currentlyPracticing == 'yes' ||
                item.currentlyPracticing == 'interested' ||
                item.needTraining == 'yes';
            if (!isPracticed) return const SizedBox.shrink();
          }
          return _buildEnterpriseCard(i);
        }),
        const SizedBox(height: 14),
        // U3–U5: Training Preferences & Barriers
        KeyedSubtree(key: _u3to5Key, child: _buildU3toU5Card()),
        const SizedBox(height: 14),
        // U6–U11: Enterprise Startup & Investment
        KeyedSubtree(key: _u6to11Key, child: _buildU6toU11Card()),
      ],
    );
  }

  Widget _quickJumpPill(String label, GlobalKey targetKey) {
    return ActionChip(
      label: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppTheme.primary,
        ),
      ),
      backgroundColor: AppTheme.primaryContainer.withAlpha(70),
      side: BorderSide(color: AppTheme.primary.withAlpha(60)),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onPressed: () => _scrollToSection(targetKey),
    );
  }

  Widget _buildEnterpriseCard(int index) {
    final item = _items[index];
    final isExpanded = _expandedIndex == index;
    final def = _kFixedEnterprises[index];
    final trainingAreas = (def['training_areas'] as List)
        .cast<Map<String, dynamic>>();
    final isOther = item.enterpriseCode.startsWith('other');

    // Display name
    final displayName =
        isOther &&
            item.enterpriseName.isNotEmpty &&
            !item.enterpriseName.startsWith('Other')
        ? item.enterpriseName
        : def['name'] as String;

    // Number badge color
    final badgeColors = [
      const Color(0xFF4CAF50),
      const Color(0xFF2196F3),
      const Color(0xFFFF9800),
      const Color(0xFF9C27B0),
      const Color(0xFFE91E63),
      const Color(0xFF00BCD4),
      const Color(0xFF795548),
      const Color(0xFF607D8B),
      const Color(0xFFFF5722),
      const Color(0xFF3F51B5),
      const Color(0xFF9E9E9E),
    ];
    final badgeColor = badgeColors[index % badgeColors.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isExpanded ? AppTheme.primary : const Color(0xFFE2E8F0),
          width: isExpanded ? 1.5 : 1,
        ),
        boxShadow: isExpanded
            ? [
                BoxShadow(
                  color: AppTheme.primary.withAlpha(25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          // Header row (tap to expand/collapse)
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () {
                setState(() {
                  _expandedIndex = isExpanded ? null : index;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${index + 1}',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              style: GoogleFonts.manrope(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1A2B4A),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (widget.practicingEnterprises?.contains(
                                item.enterpriseCode,
                              ) ==
                              true) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFA5D6A7),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 11,
                                    color: Color(0xFF2E7D32),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Practiced',
                                    style: GoogleFonts.manrope(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (item.enterpriseCode == 'livestock' &&
                              widget.allAnswers?['E-LIVESTOCK-MGMT'] is Map &&
                              (widget.allAnswers!['E-LIVESTOCK-MGMT']
                                      as Map)['interested_health_training'] ==
                                  true) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryContainer.withAlpha(80),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                () {
                                  final mId =
                                      (widget.allAnswers!['E-LIVESTOCK-MGMT']
                                              as Map)['interested_training_member_id']
                                          ?.toString() ??
                                      '';
                                  return mId.isNotEmpty
                                      ? 'E9: $mId'
                                      : 'E9 Linked';
                                }(),
                                style: GoogleFonts.manrope(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: const Color(0xFF6B7280),
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Expanded content
          if (isExpanded) ...[
            const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // "Other" enterprise name field
                  if (isOther) ...[
                    _buildLabel('Enterprise name (specify)'),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: _controllers.putIfAbsent(
                        '${item.enterpriseCode}_enterprise_name',
                        () => TextEditingController(),
                      ),
                      hint: 'Enter enterprise name',
                      onChanged: (v) {
                        _updateItem(index, (it) {
                          it.enterpriseName = v.trim().isEmpty
                              ? 'Others (Specify)'
                              : v.trim();
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  // Currently practicing
                  _buildLabel('Currently practising?'),
                  const SizedBox(height: 8),
                  _buildThreeOptionRow(
                    options: const ['Yes', 'No', 'Interested in Starting'],
                    values: const ['yes', 'no', 'interested'],
                    selected: item.currentlyPracticing,
                    onChanged: (v) =>
                        _updateItem(index, (it) => it.currentlyPracticing = v),
                  ),
                  if (const [
                        'crop_production',
                        'horticulture',
                        'livestock',
                      ].contains(item.enterpriseCode) &&
                      (item.currentlyPracticing == 'yes' ||
                          item.currentlyPracticing == 'interested' ||
                          item.needTraining == 'yes')) ...[
                    const SizedBox(height: 12),
                    _buildLabel(
                      item.enterpriseCode == 'livestock'
                          ? 'Specific livestock species / breed(s)'
                          : 'Specific crop(s) / activity',
                    ),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: _controllers.putIfAbsent(
                        '${item.enterpriseCode}_specific_details',
                        () => TextEditingController(),
                      ),
                      hint: item.enterpriseCode == 'livestock'
                          ? 'e.g. Dairy cow, backyard poultry, goat...'
                          : 'e.g. Paddy, maize, ginger, mandarin...',
                      onChanged: (v) => _updateItem(
                        index,
                        (it) => it.specificDetails = v.trim(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Training received
                  _buildLabel('Training received?'),
                  const SizedBox(height: 8),
                  _buildYesNoRow(
                    value: item.trainingReceived,
                    onChanged: (v) => _updateItem(index, (it) {
                      it.trainingReceived = v;
                      if (v != 'yes') {
                        it.trainingReceivedDetails = '';
                        _controllers['${item.enterpriseCode}_training_received_details']
                            ?.clear();
                      }
                    }),
                  ),
                  if (item.trainingReceived == 'yes') ...[
                    const SizedBox(height: 10),
                    _buildLabel(
                      'Specify training area (including crop / livestock)',
                    ),
                    const SizedBox(height: 6),
                    _buildTextField(
                      controller: _controllers.putIfAbsent(
                        '${item.enterpriseCode}_training_received_details',
                        () => TextEditingController(),
                      ),
                      hint:
                          'e.g. SRI paddy cultivation, poultry vaccination...',
                      onChanged: (v) => _updateItem(
                        index,
                        (it) => it.trainingReceivedDetails = v.trim(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Skill level
                  _buildLabel('Your skill level'),
                  const SizedBox(height: 8),
                  _buildThreeOptionRow(
                    options: const ['Low', 'Medium', 'High'],
                    values: const ['low', 'medium', 'high'],
                    selected: item.skillLevel,
                    onChanged: (v) =>
                        _updateItem(index, (it) => it.skillLevel = v),
                  ),
                  const SizedBox(height: 14),
                  // Need training
                  _buildLabel('Do you need training?'),
                  const SizedBox(height: 8),
                  _buildYesNoRow(
                    value: item.needTraining,
                    onChanged: (v) => _updateItem(index, (it) {
                      it.needTraining = v;
                      if (v != 'yes') {
                        it.priorityLevel = '';
                        it.preferredTrainingAreas = [];
                        it.otherTrainingAreaText = '';
                        it.otherTopic1 = '';
                        it.otherTopic2 = '';
                        _controllers['${item.enterpriseCode}_other_area']
                            ?.clear();
                      }
                    }),
                  ),
                  if (item.needTraining == 'yes') ...[
                    const SizedBox(height: 14),
                    // Priority level
                    _buildLabel('Priority level'),
                    const SizedBox(height: 8),
                    _buildThreeOptionRow(
                      options: const ['High', 'Medium', 'Low'],
                      values: const ['high', 'medium', 'low'],
                      selected: item.priorityLevel,
                      onChanged: (v) =>
                          _updateItem(index, (it) => it.priorityLevel = v),
                    ),
                    const SizedBox(height: 14),
                    // Preferred training areas
                    _buildLabel(
                      'Preferred training area (select all that apply)',
                    ),
                    const SizedBox(height: 8),
                    if (isOther) ...[
                      // Free text for "other" enterprise
                      _buildTextField(
                        controller: _controllers.putIfAbsent(
                          '${item.enterpriseCode}_other_area',
                          () => TextEditingController(),
                        ),
                        hint: 'Enter preferred training area(s)',
                        onChanged: (v) {
                          _updateItem(
                            index,
                            (it) => it.otherTrainingAreaText = v,
                          );
                        },
                      ),
                    ] else ...[
                      // Multi-select checkboxes
                      ...trainingAreas.map((area) {
                        final areaCode = area['code'] as String;
                        final areaLabel = area['label'] as String;
                        final isChecked = item.preferredTrainingAreas.contains(
                          areaCode,
                        );
                        return _buildCheckboxRow(
                          label: areaLabel,
                          checked: isChecked,
                          onChanged: widget.isReadOnly
                              ? null
                              : (checked) {
                                  _updateItem(index, (it) {
                                    if (checked == true) {
                                      if (!it.preferredTrainingAreas.contains(
                                        areaCode,
                                      )) {
                                        it.preferredTrainingAreas = [
                                          ...it.preferredTrainingAreas,
                                          areaCode,
                                        ];
                                      }
                                    } else {
                                      it.preferredTrainingAreas = it
                                          .preferredTrainingAreas
                                          .where((c) => c != areaCode)
                                          .toList();
                                    }
                                  });
                                },
                        );
                      }),
                      const SizedBox(height: 10),
                      _buildLabel('Additional training topics (optional)'),
                      const SizedBox(height: 6),
                      TextFormField(
                        initialValue: item.otherTopic1,
                        readOnly: widget.isReadOnly,
                        decoration: const InputDecoration(
                          hintText: 'Other training topic 1',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) =>
                            _updateItem(index, (it) => it.otherTopic1 = v),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        initialValue: item.otherTopic2,
                        readOnly: widget.isReadOnly,
                        decoration: const InputDecoration(
                          hintText: 'Other training topic 2',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) =>
                            _updateItem(index, (it) => it.otherTopic2 = v),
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

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.manrope(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF374151),
      ),
    );
  }

  Widget _buildYesNoRow({
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Row(
      children: [
        _buildRadioOption(
          label: 'Yes',
          selected: value == 'yes',
          onTap: widget.isReadOnly ? null : () => onChanged('yes'),
        ),
        const SizedBox(width: 16),
        _buildRadioOption(
          label: 'No',
          selected: value == 'no',
          onTap: widget.isReadOnly ? null : () => onChanged('no'),
        ),
      ],
    );
  }

  Widget _buildThreeOptionRow({
    required List<String> options,
    required List<String> values,
    required String selected,
    required ValueChanged<String> onChanged,
  }) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: List.generate(options.length, (i) {
        return _buildRadioOption(
          label: options[i],
          selected: selected == values[i],
          onTap: widget.isReadOnly ? null : () => onChanged(values[i]),
        );
      }),
    );
  }

  Widget _buildRadioOption({
    required String label,
    required bool selected,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppTheme.primary : const Color(0xFFD1D5DB),
                width: 2,
              ),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.primary,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 13,
              color: selected ? AppTheme.primary : const Color(0xFF374151),
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckboxRow({
    required String label,
    required bool checked,
    ValueChanged<bool?>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged(!checked),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: checked ? AppTheme.primary : Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: checked ? AppTheme.primary : const Color(0xFFD1D5DB),
                  width: 2,
                ),
              ),
              child: checked
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.manrope(
                fontSize: 13,
                color: const Color(0xFF374151),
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
  }) {
    return TextField(
      controller: controller,
      readOnly: widget.isReadOnly,
      onChanged: onChanged,
      style: GoogleFonts.manrope(fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.manrope(
          fontSize: 13,
          color: const Color(0xFF9CA3AF),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppTheme.primary),
        ),
        isDense: true,
      ),
    );
  }

  Widget _buildU1PastTrainingCard() {
    final members = _getHouseholdMembers();
    return _uCard(
      'U1. Past Training Received (Last 5 Years)',
      Icons.history_edu_outlined,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _uYesNo(
            'Has any household member received agricultural / allied training in the last 5 years?',
            _receivedPastTraining,
            (val) {
              _receivedPastTraining = val;
              if (val && _pastTrainings.isEmpty) {
                _pastTrainings.add({
                  'member_id': members.isNotEmpty ? members.first['id'] : '',
                  'topic': '',
                  'year': '',
                  'agency': '',
                });
              }
            },
          ),
          if (_receivedPastTraining == true) ...[
            const SizedBox(height: 10),
            Text(
              'Training record',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Repeatable record – link to household member ID.',
              style: GoogleFonts.manrope(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
            ...List.generate(_pastTrainings.length, (idx) {
              final rec = _pastTrainings[idx];
              final currentId = rec['member_id']?.toString() ?? '';
              final usedByOthers = <String>{
                for (int j = 0; j < _pastTrainings.length; j++)
                  if (j != idx &&
                      (_pastTrainings[j]['member_id']?.toString() ?? '')
                          .isNotEmpty)
                    _pastTrainings[j]['member_id']!.toString(),
              };
              final availableMembers = members
                  .where(
                    (m) =>
                        m['id'] == currentId || !usedByOthers.contains(m['id']),
                  )
                  .toList();
              final selectedMemberId =
                  availableMembers.any((m) => m['id'] == currentId)
                  ? currentId
                  : (availableMembers.isNotEmpty
                        ? availableMembers.first['id']
                        : null);
              return Container(
                key: ObjectKey(rec),
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: members.isNotEmpty
                              ? DropdownButtonFormField<String>(
                                  key: ValueKey(
                                    'u1_member_${idx}_$selectedMemberId',
                                  ),
                                  isExpanded: true,
                                  initialValue: selectedMemberId,
                                  decoration: const InputDecoration(
                                    labelText: 'Select member ID',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  items: availableMembers
                                      .map(
                                        (m) => DropdownMenuItem(
                                          value: m['id'],
                                          child: Text(
                                            m['label']!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: widget.isReadOnly
                                      ? null
                                      : (v) {
                                          setState(() => rec['member_id'] = v);
                                          _notifyExtras();
                                        },
                                )
                              : TextFormField(
                                  initialValue:
                                      rec['member_id']?.toString() ?? '',
                                  readOnly: widget.isReadOnly,
                                  decoration: const InputDecoration(
                                    labelText: 'Select member ID',
                                    hintText:
                                        'Enter household member ID / name',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (v) {
                                    rec['member_id'] = v;
                                    _notifyExtras();
                                  },
                                ),
                        ),
                        if (!widget.isReadOnly && _pastTrainings.length > 1)
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 18,
                            ),
                            onPressed: () => setState(() {
                              _pastTrainings.removeAt(idx);
                              _notifyExtras();
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: rec['topic']?.toString() ?? '',
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(
                        labelText: 'Training area / topic',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        rec['topic'] = v;
                        _notifyExtras();
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: rec['year']?.toString() ?? '',
                            readOnly: widget.isReadOnly,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Year of training',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) {
                              rec['year'] = v;
                              _notifyExtras();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: rec['agency']?.toString() ?? '',
                            readOnly: widget.isReadOnly,
                            decoration: const InputDecoration(
                              labelText: 'Organising institution',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) {
                              rec['agency'] = v;
                              _notifyExtras();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            if (!widget.isReadOnly &&
                (members.isEmpty ||
                    _pastTrainings.length < members.length)) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final usedIds = _pastTrainings
                        .map((r) => r['member_id']?.toString() ?? '')
                        .where((id) => id.isNotEmpty)
                        .toSet();
                    final nextMemberId = members.isNotEmpty
                        ? members.firstWhere(
                            (m) => !usedIds.contains(m['id']),
                            orElse: () => members.first,
                          )['id']
                        : '';
                    setState(() {
                      _pastTrainings.add({
                        'member_id': nextMemberId,
                        'topic': '',
                        'year': '',
                        'agency': '',
                      });
                      _notifyExtras();
                    });
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add another training record'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildU3toU5Card() {
    final members = _getHouseholdMembers();
    final showMemberSelect =
        (_householdWillingToTrain == 'Yes' ||
            _householdWillingToTrain == 'Maybe') &&
        members.isNotEmpty;
    return _uCard(
      'U3–U5. Training Preferences, Barriers & Willingness',
      Icons.school_outlined,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _uMultiChips('U3. Preferred mode of training:', const [
            'Oncampus',
            'Off-campus at cluster/Village',
            'Online',
            'Demonstration/Field based',
            'Exposure Visit',
          ], _preferredTrainingModes),
          const SizedBox(height: 12),
          _uChoiceChips(
            'U4. Barriers to attending training',
            const [
              'Time constraint',
              'Distance',
              'Lack of awareness',
              'Financial issues',
              'Hopishold Responsiblities',
              'Language barrier',
              'Others (Specify)',
            ],
            _trainingBarrier,
            (val) {
              _trainingBarrier = val;
              if (val != 'Others (Specify)') {
                _trainingBarrierOther = '';
                _trainingBarrierOtherCtrl.clear();
              }
            },
          ),
          if (_trainingBarrier == 'Others (Specify)') ...[
            const SizedBox(height: 8),
            TextField(
              controller: _trainingBarrierOtherCtrl,
              readOnly: widget.isReadOnly,
              decoration: const InputDecoration(
                labelText: 'Specify other barrier',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) {
                _trainingBarrierOther = v;
                _notifyExtras();
              },
            ),
          ],
          const SizedBox(height: 12),
          _uChoiceChips(
            'U5. Is the household willing to participate in skill-development programmes?',
            const ['Yes', 'No', 'Maybe'],
            _householdWillingToTrain,
            (val) => _householdWillingToTrain = val,
          ),
          if (showMemberSelect) ...[
            const SizedBox(height: 10),
            Text(
              'Select participating household members:',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: members.map((m) {
                final id = m['id'] ?? '';
                return FilterChip(
                  label: Text(
                    m['label'] ?? id,
                    style: GoogleFonts.manrope(fontSize: 11),
                  ),
                  selected: _willingMemberIds.contains(id),
                  selectedColor: AppTheme.primaryContainer,
                  onSelected: widget.isReadOnly
                      ? null
                      : (v) {
                          setState(() {
                            if (v) {
                              _willingMemberIds.add(id);
                            } else {
                              _willingMemberIds.remove(id);
                            }
                            _notifyExtras();
                          });
                        },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildU6toU11Card() {
    final showStartupDetails =
        _interestedInStartup == 'Yes' || _interestedInStartup == 'Maybe';
    final showInvestmentBracket =
        _willingToInvestOwnFunds == 'Yes' ||
        _willingToInvestOwnFunds == 'Maybe';
    return _uCard(
      'U6–U11. Enterprise / Livelihood Interest & Investment',
      Icons.rocket_launch_outlined,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _uChoiceChips(
            'U6. Interested in starting/expanding an income-generating activity?',
            const ['Yes', 'No', 'Maybe'],
            _interestedInStartup,
            (val) => _interestedInStartup = val,
          ),
          if (showStartupDetails) ...[
            const SizedBox(height: 12),
            _uMultiChips('U7. Preferred enterprise/activity:', const [
              'Food processing',
              'Millet processing',
              'Horticulture',
              'Nursery',
              'Livestock',
              'Poultry',
              'Fishery',
              'Mushroom',
              'Honey/beekeeping',
              'MAPs',
              'NTFP processing',
              'Handicraft',
              'Weaving',
              'Tourism/homestay',
              'Digital service',
              'Machinery/custom hiring',
              'Transport',
              'Others (Specify)',
            ], _preferredStartupActivities),
            if (_preferredStartupActivities.contains('Others (Specify)')) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _preferredStartupOtherCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(
                  labelText: 'Specify other enterprise/activity',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) {
                  _preferredStartupOther = v;
                  _notifyExtras();
                },
              ),
            ],
            const SizedBox(height: 12),
            _uMultiChips('U8. Preferred ownership model:', const [
              'Individual',
              'Family',
              'Women SHG',
              'Youth group',
              'FPO',
              'Cooperative',
              'Others (Specify)',
            ], _ownershipModels),
            if (_ownershipModels.contains('Others (Specify)')) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _ownershipOtherCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(
                  labelText: 'Specify other ownership model',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) {
                  _ownershipOther = v;
                  _notifyExtras();
                },
              ),
            ],
            const SizedBox(height: 12),
            _uMultiChips('U9. Support required:', const [
              'Training',
              'Capital',
              'Machinery',
              'Land/workspace',
              'Raw material',
              'Market linkage',
              'Packaging',
              'Branding',
              'Certification',
              'Digital marketing',
              'Business plan',
              'Loan/credit',
              'Others (Specify)',
            ], _startupSupportRequired),
            if (_startupSupportRequired.contains('Others (Specify)')) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _startupSupportOtherCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(
                  labelText: 'Specify other support required',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) {
                  _startupSupportOther = v;
                  _notifyExtras();
                },
              ),
            ],
            const SizedBox(height: 12),
            _uChoiceChips(
              'U10. Can household make some own investment?',
              const ['Yes', 'No', 'Maybe'],
              _willingToInvestOwnFunds,
              (val) => _willingToInvestOwnFunds = val,
            ),
            if (showInvestmentBracket) ...[
              const SizedBox(height: 12),
              _uChoiceChips(
                'U11. Approximate own investment possible:',
                const [
                  'Below ₹10,000',
                  '₹10,000–50,000',
                  '₹50,001–1 lakh',
                  '₹1–3 lakh',
                  'Above ₹3 lakh',
                  'Not known',
                ],
                _investmentBudgetBracket,
                (v) => _investmentBudgetBracket = v,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _uCard(String title, IconData icon, Widget child) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _uYesNo(String label, bool? value, void Function(bool) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            ChoiceChip(
              label: const Text('Yes'),
              selected: value == true,
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (_) {
                      setState(() => onChanged(true));
                      _notifyExtras();
                    },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('No'),
              selected: value == false,
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (_) {
                      setState(() => onChanged(false));
                      _notifyExtras();
                    },
            ),
          ],
        ),
      ],
    );
  }

  Widget _uMultiChips(String label, List<String> options, Set<String> target) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((opt) {
            return FilterChip(
              label: Text(opt, style: GoogleFonts.manrope(fontSize: 11)),
              selected: target.contains(opt),
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (v) {
                      setState(() {
                        if (v) {
                          target.add(opt);
                        } else {
                          target.remove(opt);
                        }
                      });
                      _notifyExtras();
                    },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _uChoiceChips(
    String label,
    List<String> options,
    String? selected,
    void Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((opt) {
            return ChoiceChip(
              label: Text(opt, style: GoogleFonts.manrope(fontSize: 11)),
              selected: selected == opt,
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (v) {
                      setState(() => onChanged(v ? opt : null));
                      _notifyExtras();
                    },
            );
          }).toList(),
        ),
      ],
    );
  }
}
