import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/media_capture_helper.dart';
import '../../../services/supabase_service.dart';
import '../../../services/local_database_service.dart';
import '../../../services/connectivity_service.dart';
import '../../../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Data model for a single livestock row
// ─────────────────────────────────────────────────────────────────────────────
class _LivestockRow {
  /// DB row id — null means not yet saved
  String? dbId;

  /// Fixed animal type key (e.g. "Yak"). For "Other" row this is always "Other".
  final String animalType;

  /// Display label shown in the UI.
  final String animalLabel;

  /// True only for the "Other if any" row — enables the custom name text field.
  final bool isOther;

  /// True for Fishery row — shows species sub-selection.
  final bool isFishery;

  /// True for Bee keeping row — count label changes to "Nos. of Box".
  final bool isBeeKeeping;

  // ── User-entered values ──────────────────────────────────────────────────

  /// For "Other if any": the user-entered animal/enterprise name.
  String otherAnimalName;

  /// For Fishery: selected species (Trout / Carp / Tilapia / Other species).
  String? fisherySpecies;

  /// For Fishery "Other species": free text.
  String fisheryOtherSpecies;

  /// Stored in livestock.breed
  String breed;

  /// Stored in livestock.count
  int? count;

  /// Stored in livestock.purpose — comma-separated list of selected purposes.
  List<String> selectedPurposes;

  /// Stored in livestock.market_value — JSON-like string of sub-field values.
  /// We store as a pipe-separated "key=value|key=value" string for simplicity.
  Map<String, String> marketValues;

  /// Stored in livestock.feed_source — comma-separated list of selected sources.
  List<String> selectedFeedSources;

  /// "Other" feed source free text (appended to feed_source).
  String otherFeedSource;

  /// Stored in livestock.remarks
  String remarks;

  _LivestockRow({
    this.dbId,
    required this.animalType,
    required this.animalLabel,
    this.isOther = false,
    this.isFishery = false,
    this.isBeeKeeping = false,
    this.otherAnimalName = '',
    this.fisherySpecies,
    this.fisheryOtherSpecies = '',
    this.breed = '',
    this.count,
    List<String>? selectedPurposes,
    Map<String, String>? marketValues,
    List<String>? selectedFeedSources,
    this.otherFeedSource = '',
    this.remarks = '',
  }) : selectedPurposes = selectedPurposes ?? [],
       marketValues = marketValues ?? {},
       selectedFeedSources = selectedFeedSources ?? [];

  /// Encode marketValues map to a storable string: "Adult=1000|Calf=500"
  static String _encodeMarketValues(Map<String, String> mv) {
    if (mv.isEmpty) return '';
    return mv.entries
        .where((e) => e.value.trim().isNotEmpty)
        .map((e) => '${e.key}=${e.value.trim()}')
        .join('|');
  }

  /// Decode storable string back to map.
  static Map<String, String> _decodeMarketValues(String? raw) {
    if (raw == null || raw.trim().isEmpty) return {};
    final result = <String, String>{};
    for (final part in raw.split('|')) {
      final idx = part.indexOf('=');
      if (idx > 0) {
        result[part.substring(0, idx)] = part.substring(idx + 1);
      }
    }
    return result;
  }

  /// Encode feed sources list + other text to storable string.
  static String _encodeFeedSources(List<String> sources, String otherText) {
    final list = List<String>.from(sources);
    if (list.contains('Others (Specify)') && otherText.trim().isNotEmpty) {
      // Replace "Others (Specify)" with "Other:<text>"
      list.remove('Others (Specify)');
      list.add('Other:${otherText.trim()}');
    }
    return list.join(',');
  }

  /// Decode feed sources string back to list + other text.
  static ({List<String> sources, String otherText}) _decodeFeedSources(
    String? raw,
  ) {
    if (raw == null || raw.trim().isEmpty) {
      return (sources: [], otherText: '');
    }
    final parts = raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final sources = <String>[];
    String otherText = '';
    for (final p in parts) {
      if (p.startsWith('Other:')) {
        sources.add('Others (Specify)');
        otherText = p.substring(6);
      } else if (p.toLowerCase().startsWith('other')) {
        sources.add('Others (Specify)');
      } else {
        sources.add(p);
      }
    }
    return (sources: sources, otherText: otherText);
  }

  /// Encode purposes list to storable string.
  static String _encodePurposes(List<String> purposes) => purposes.join(',');

  /// Decode purposes string to list.
  static List<String> _decodePurposes(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    return raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  factory _LivestockRow.fromDbRow(
    Map<String, dynamic> row,
    String animalLabel,
    bool isOther,
    bool isFishery,
    bool isBeeKeeping,
  ) {
    final feedDecoded = _decodeFeedSources(row['feed_source'] as String?);
    final purposeList = _decodePurposes(row['purpose'] as String?);
    final mvMap = _decodeMarketValues(row['market_value'] as String?);

    // For Fishery: breed stores species; remarks stores other species text
    String? fisherySpecies;
    String fisheryOtherSpecies = '';
    String breed = (row['breed'] as String?) ?? '';
    String remarks = (row['remarks'] as String?) ?? '';

    if (isFishery) {
      fisherySpecies = breed.isNotEmpty ? breed : null;
      if (fisherySpecies == 'Other species') {
        fisheryOtherSpecies = remarks;
        remarks = '';
      }
    }

    return _LivestockRow(
      dbId: row['id'] as String?,
      animalType: (row['animal_type'] as String?) ?? '',
      animalLabel: animalLabel,
      isOther: isOther,
      isFishery: isFishery,
      isBeeKeeping: isBeeKeeping,
      otherAnimalName: isOther ? ((row['breed'] as String?) ?? '') : '',
      fisherySpecies: fisherySpecies,
      fisheryOtherSpecies: fisheryOtherSpecies,
      breed: isFishery || isOther ? '' : breed,
      count: row['count'] as int?,
      selectedPurposes: purposeList,
      marketValues: mvMap,
      selectedFeedSources: feedDecoded.sources,
      otherFeedSource: feedDecoded.otherText,
      remarks: isFishery && fisherySpecies == 'Other species' ? '' : remarks,
    );
  }

  Map<String, dynamic> toDbMap(
    String householdId,
    String surveyId,
    String? createdBy,
  ) {
    // For Fishery: store species in breed; other species text in remarks
    String dbBreed = breed;
    String dbRemarks = remarks;
    if (isFishery) {
      dbBreed = fisherySpecies ?? '';
      if (fisherySpecies == 'Other species') {
        dbRemarks = fisheryOtherSpecies.trim();
      }
    }
    // For Other: store user-entered name in breed
    if (isOther) {
      dbBreed = otherAnimalName.trim();
    }

    final dbPurpose = selectedPurposes.isEmpty
        ? null
        : _encodePurposes(selectedPurposes);
    final dbMarketValue = marketValues.isEmpty
        ? null
        : _encodeMarketValues(marketValues);
    final dbFeedSource = selectedFeedSources.isEmpty
        ? null
        : _encodeFeedSources(selectedFeedSources, otherFeedSource);

    return {
      'household_id': householdId,
      'survey_id': surveyId,
      'animal_type': animalType,
      'breed': dbBreed.isEmpty ? null : dbBreed,
      'count': count,
      'purpose': dbPurpose,
      'market_value': dbMarketValue,
      'feed_source': dbFeedSource,
      'remarks': dbRemarks.trim().isEmpty ? null : dbRemarks.trim(),
      if (createdBy != null) 'created_by': createdBy,
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Livestock definitions
// ─────────────────────────────────────────────────────────────────────────────
class _LivestockDef {
  final String type;
  final String label;
  final bool isOther;
  final bool isFishery;
  final bool isBeeKeeping;
  final List<String> purposes;
  final List<String> marketValueKeys; // sub-field labels for market value
  final List<String> feedSources;

  const _LivestockDef({
    required this.type,
    required this.label,
    this.isOther = false,
    this.isFishery = false,
    this.isBeeKeeping = false,
    required this.purposes,
    required this.marketValueKeys,
    required this.feedSources,
  });
}

const List<String> _kStandardFeed = [
  'Farm-produced',
  'Purchased',
  'Community grazing land',
  'Others (Specify)',
];
const List<String> _kFisheryFeed = ['Farm-produced', 'Purchased'];

const List<_LivestockDef> _kLivestockDefs = [
  _LivestockDef(
    type: 'Cattle',
    label: 'Cattle (Indigenous / Crossbred)',
    purposes: ['Milk', 'Draught', 'Meat'],
    marketValueKeys: ['Adult', 'Calf', 'Milk yield (L/day)'],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Mithun',
    label: 'Mithun',
    purposes: ['Milk', 'Draught', 'Meat'],
    marketValueKeys: ['Adult', 'Calf', 'Milk yield (L/day)'],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Yak',
    label: 'Yak',
    purposes: ['Milk', 'Draught', 'Meat'],
    marketValueKeys: ['Adult', 'Calf', 'Milk yield (L/day)'],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Buffalo',
    label: 'Buffalo',
    purposes: ['Milk', 'Draught', 'Meat'],
    marketValueKeys: ['Adult', 'Calf', 'Milk yield (L/day)'],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Goat',
    label: 'Goat',
    purposes: ['Milk', 'Meat'],
    marketValueKeys: [
      'Adult',
      'Kid',
      'Milk yield (L/day)',
      'Meat yield (kg/yr)',
    ],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Sheep',
    label: 'Sheep',
    purposes: ['Milk', 'Meat'],
    marketValueKeys: [
      'Adult',
      'Lamb',
      'Milk yield (L/day)',
      'Meat yield (kg/yr)',
    ],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Pig',
    label: 'Pig',
    purposes: ['Meat', 'Others'],
    marketValueKeys: ['Adult', 'Piglet', 'Meat yield (kg/yr)'],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Poultry',
    label: 'Poultry',
    purposes: ['Meat', 'Egg', 'Chicks'],
    marketValueKeys: ['Adult', 'Chick', 'Eggs / week', 'Meat yield (kg/yr)'],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Duck',
    label: 'Duck',
    purposes: ['Meat', 'Egg', 'Ducklings'],
    marketValueKeys: ['Adult', 'Duckling', 'Eggs / week', 'Meat yield (kg/yr)'],
    feedSources: _kStandardFeed,
  ),
  _LivestockDef(
    type: 'Fish Farming',
    label: 'Fish farming',
    isFishery: true,
    purposes: ['Meat', 'Fingerlings'],
    marketValueKeys: [
      'Meat (Rs/kg)',
      'Fingerlings (Rs/kg)',
      'Cycle yield (kg)',
    ],
    feedSources: _kFisheryFeed,
  ),
  _LivestockDef(
    type: 'Bee keeping',
    label: 'Beekeeping',
    isBeeKeeping: true,
    purposes: ['Honey', 'Pollination', 'Others'],
    marketValueKeys: ['Honey (Rs/kg)', 'Others (Rs/kg)', 'Honey yield (kg/yr)'],
    feedSources: [],
  ),
  _LivestockDef(
    type: 'Other',
    label: 'Others (Specify)',
    isOther: true,
    purposes: [],
    marketValueKeys: [],
    feedSources: _kStandardFeed,
  ),
];

const List<String> _kFisherySpecies = [
  'Trout',
  'Carp',
  'Tilapia',
  'Other species',
];

const String kLivestockManagementKey = 'E-LIVESTOCK-MANAGEMENT';

// ─────────────────────────────────────────────────────────────────────────────
// Livestock Section Widget (E)
// ─────────────────────────────────────────────────────────────────────────────
class LivestockSectionWidget extends StatefulWidget {
  final String householdId;
  final String surveyId;
  final bool isReadOnly;
  final Map<String, dynamic>? initialAnswers;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  const LivestockSectionWidget({
    super.key,
    required this.householdId,
    required this.surveyId,
    this.isReadOnly = false,
    this.initialAnswers,
    this.onDataChanged,
    this.initialPage = 0,
    this.onPageChanged,
  });

  @override
  State<LivestockSectionWidget> createState() => LivestockSectionWidgetState();
}

class LivestockSectionWidgetState extends State<LivestockSectionWidget> {
  int _currentPage = 0; // 0: Inventory (E1-E2), 1: Health & Management (E3-E13)

  int get currentPage => _currentPage;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  late List<_LivestockRow> _rows;

  // ── E3–E13 Management State ───────────────────────────────────────────────
  final List<Map<String, dynamic>> _diseaseRecords = [];
  final Set<String> _parasiteControlMethods = {};
  String _e5Other = '';
  final Set<String> _vetServiceProviders = {};
  String _e6Other = '';
  String? _vaccinationRegularity;
  String? _dewormingRegularity;
  String? _e8MortalityStatus;
  final List<Map<String, dynamic>> _mortalityRecords = [];
  bool? _interestedHealthTraining;
  String _interestedTrainingMemberId = '';
  final Set<String> _feedingPractices = {};
  String _e10Other = '';
  final Set<String> _rearingDifficulties = {};
  String _e11Other = '';
  final Set<String> _breedingMethods = {};
  String _e12Other = '';
  String? _primarySupportChoice;
  String _e13Other = '';

  // ── E2 Hiring Livestock Facility / Equipment State ────────────────────────
  bool? _e2HiresFacility;
  String _e2FacilityName = '';
  String _e2QtyHired = '';
  String _e2HiringCharge = '';
  String _e2RateUnit = 'Per day';
  String _e2HiringSource = '';

  void goToPage(int page) {
    setState(() => _currentPage = page.clamp(0, 1));
  }

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, 1);
    _initRows();
    _loadManagementFromAnswers();
    _loadFromDb();
  }

  void _loadManagementFromAnswers() {
    final raw = widget.initialAnswers?[kLivestockManagementKey];
    Map<String, dynamic> data = {};
    if (raw is Map) {
      data = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    _diseaseRecords.clear();
    if (data['disease_records'] is List) {
      for (final d in data['disease_records']) {
        if (d is Map) _diseaseRecords.add(Map<String, dynamic>.from(d));
      }
    }
    _parasiteControlMethods.clear();
    if (data['parasite_control_methods'] is List) {
      _parasiteControlMethods.addAll(
        (data['parasite_control_methods'] as List).map((e) => e.toString()),
      );
    }
    _e5Other = data['e5_other']?.toString() ?? '';
    _vetServiceProviders.clear();
    if (data['vet_service_providers'] is List) {
      _vetServiceProviders.addAll(
        (data['vet_service_providers'] as List).map((e) => e.toString()),
      );
    } else if (data['vet_service_provider'] is String &&
        (data['vet_service_provider'] as String).isNotEmpty) {
      _vetServiceProviders.add(data['vet_service_provider'] as String);
    }
    _e6Other = data['e6_other']?.toString() ?? '';
    _vaccinationRegularity = data['vaccination_regularity'] as String?;
    _dewormingRegularity = data['deworming_regularity'] as String?;
    _mortalityRecords.clear();
    if (data['mortality_records'] is List) {
      for (final m in data['mortality_records']) {
        if (m is Map) _mortalityRecords.add(Map<String, dynamic>.from(m));
      }
    }
    _e8MortalityStatus = data['e8_mortality_status'] as String?;
    if (_e8MortalityStatus == null && _mortalityRecords.isNotEmpty) {
      _e8MortalityStatus = 'Yes';
    }
    _interestedHealthTraining = data['interested_health_training'] as bool?;
    _interestedTrainingMemberId =
        (data['interested_training_member_id'] as String?) ?? '';
    _feedingPractices.clear();
    if (data['feeding_practices'] is List) {
      _feedingPractices.addAll(
        (data['feeding_practices'] as List).map((e) => e.toString()),
      );
    }
    _e10Other = data['e10_other']?.toString() ?? '';
    _rearingDifficulties.clear();
    if (data['rearing_difficulties'] is List) {
      _rearingDifficulties.addAll(
        (data['rearing_difficulties'] as List).map((e) => e.toString()),
      );
    }
    _e11Other = data['e11_other']?.toString() ?? '';
    _breedingMethods.clear();
    if (data['breeding_methods'] is List) {
      _breedingMethods.addAll(
        (data['breeding_methods'] as List).map((e) => e.toString()),
      );
    } else if (data['breeding_method'] is String &&
        (data['breeding_method'] as String).isNotEmpty) {
      _breedingMethods.add(data['breeding_method'] as String);
    }
    _e12Other = data['e12_other']?.toString() ?? '';
    _primarySupportChoice = data['primary_support_choice'] as String?;
    if (_primarySupportChoice == null &&
        data['primary_support_required'] is List &&
        (data['primary_support_required'] as List).isNotEmpty) {
      _primarySupportChoice = (data['primary_support_required'] as List).first
          .toString();
    }
    _e13Other = data['e13_other']?.toString() ?? '';
    if (data['e2_hiring'] is Map) {
      final h = Map<String, dynamic>.from(data['e2_hiring'] as Map);
      _e2HiresFacility = h['hires_facility'] as bool?;
      _e2FacilityName = h['facility_name']?.toString() ?? '';
      _e2QtyHired = h['quantity_hired']?.toString() ?? '';
      _e2HiringCharge = h['hiring_charge']?.toString() ?? '';
      _e2RateUnit = h['rate_unit']?.toString() ?? 'Per day';
      _e2HiringSource = h['hiring_source']?.toString() ?? '';
    }
  }

  void _notifyManagementChanged() {
    if (widget.isReadOnly) return;
    final payload = {
      'disease_records': _diseaseRecords,
      'parasite_control_methods': _parasiteControlMethods.toList(),
      'e5_other': _e5Other,
      'itk_linked':
          _parasiteControlMethods.contains('Traditional/ITK') ||
          _parasiteControlMethods.contains('Traditional herbal / ITK'),
      'vet_service_providers': _vetServiceProviders.toList(),
      'e6_other': _e6Other,
      'vaccination_regularity': _vaccinationRegularity,
      'deworming_regularity': _dewormingRegularity,
      'e8_mortality_status': _e8MortalityStatus,
      'mortality_records': _mortalityRecords,
      'interested_health_training': _interestedHealthTraining,
      'interested_training_member_id': _interestedTrainingMemberId,
      'feeding_practices': _feedingPractices.toList(),
      'e10_other': _e10Other,
      'rearing_difficulties': _rearingDifficulties.toList(),
      'e11_other': _e11Other,
      'breeding_methods': _breedingMethods.toList(),
      'e12_other': _e12Other,
      'primary_support_choice': _primarySupportChoice,
      'e13_other': _e13Other,
      'e2_hiring': {
        'hires_facility': _e2HiresFacility,
        if (_e2HiresFacility == true) ...{
          'facility_name': _e2FacilityName,
          'quantity_hired': _e2QtyHired,
          'hiring_charge': _e2HiringCharge,
          'rate_unit': _e2RateUnit,
          'hiring_source': _e2HiringSource,
        },
      },
    };
    if (widget.initialAnswers != null) {
      widget.initialAnswers![kLivestockManagementKey] = payload;
      widget.onDataChanged?.call(widget.initialAnswers!);
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    final existingByType = {for (final r in _rows) r.animalType: r};
    _rows = _kLivestockDefs.map((def) {
      final prev = existingByType[def.type];
      if (prev != null) {
        return _LivestockRow(
          dbId: prev.dbId,
          animalType: def.type,
          animalLabel: def.label,
          isOther: def.isOther,
          isFishery: def.isFishery,
          isBeeKeeping: def.isBeeKeeping,
          otherAnimalName: prev.otherAnimalName,
          fisherySpecies: prev.fisherySpecies,
          fisheryOtherSpecies: prev.fisheryOtherSpecies,
          breed: prev.breed,
          count: prev.count,
          selectedPurposes: prev.selectedPurposes,
          marketValues: prev.marketValues,
          selectedFeedSources: prev.selectedFeedSources,
          otherFeedSource: prev.otherFeedSource,
          remarks: prev.remarks,
        );
      }
      return _LivestockRow(
        animalType: def.type,
        animalLabel: def.label,
        isOther: def.isOther,
        isFishery: def.isFishery,
        isBeeKeeping: def.isBeeKeeping,
      );
    }).toList();
  }

  void _initRows() {
    final d3b = widget.initialAnswers?['D3b_enterprises'];
    final d3bSubs = <String>{};
    if (d3b is Map) {
      for (final mapEntry in d3b.entries) {
        final key = mapEntry.key.toString();
        final entry = mapEntry.value;
        if (entry is! Map) continue;
        final status = entry['status']?.toString() ?? '';
        final isActive =
            status.isNotEmpty && status != 'None' && status != 'Not practised';
        if (!isActive) continue;

        // Current flat format: 'Livestock/Cattle', 'Poultry/Duck rearing', etc.
        final cat = entry['category']?.toString() ?? '';
        final ent = entry['enterprise']?.toString() ?? '';
        if (cat == 'Livestock' ||
            cat == 'Poultry' ||
            cat == 'Fishery' ||
            cat == 'Apiculture' ||
            key.startsWith('Livestock/') ||
            key.startsWith('Poultry/') ||
            key.startsWith('Fishery/') ||
            key.startsWith('Apiculture/')) {
          if (ent.isNotEmpty) d3bSubs.add(ent.toLowerCase());
          if (cat == 'Apiculture' || key.startsWith('Apiculture/')) {
            d3bSubs.add('bee');
          }
          if (cat == 'Fishery' || key.startsWith('Fishery/')) {
            d3bSubs.add('fish');
          }
        }

        // Legacy nested format: d3b['Livestock']['selected']
        if (const [
              'Livestock',
              'Poultry',
              'Fishery',
              'Apiculture',
            ].contains(key) &&
            entry['selected'] is List) {
          d3bSubs.addAll(
            (entry['selected'] as List).map((e) => e.toString().toLowerCase()),
          );
          if (key == 'Apiculture') d3bSubs.add('bee');
          if (key == 'Fishery') d3bSubs.add('fish');
        }
      }
    }
    _rows = _kLivestockDefs.map((def) {
      final tLower = def.type.toLowerCase();
      final linked = d3bSubs.any((s) {
        if (tLower == 'poultry' && s.contains('duck')) return false;
        if (tLower == 'other') {
          return s.contains('other livestock') || s.contains('other poultry');
        }
        return tLower.contains(s) ||
            s.contains(tLower) ||
            (def.isFishery && s.contains('fish')) ||
            (def.isBeeKeeping && (s.contains('bee') || s.contains('honey')));
      });
      return _LivestockRow(
        animalType: def.type,
        animalLabel: def.label,
        isOther: def.isOther,
        isFishery: def.isFishery,
        isBeeKeeping: def.isBeeKeeping,
        marketValues: linked ? {'e1_practised': 'true'} : null,
      );
    }).toList();
  }

  Map<String, dynamic>? _findDbRowForType(
    Map<String, Map<String, dynamic>> dbByType,
    String animalType,
  ) {
    if (dbByType.containsKey(animalType)) return dbByType[animalType];
    if (animalType == 'Cattle') {
      return dbByType['Cow'] ?? dbByType['Cattle/Buffalo'];
    }
    if (animalType == 'Goat') {
      return dbByType['Goat/sheep'];
    }
    return null;
  }

  /// Returns the set of enterprise codes practiced based on livestock possessed.
  Set<String> get practicedLivestockEnterprises {
    final Set<String> practiced = {};
    for (final r in _rows) {
      final hasCount = r.count != null && r.count! > 0;
      final hasData =
          hasCount ||
          r.breed.trim().isNotEmpty ||
          r.selectedPurposes.isNotEmpty;
      if (hasData) {
        final t = r.animalType.toLowerCase();
        if (t == 'pig') {
          practiced.add('piggery');
        } else if (t == 'poultry' || t == 'duck') {
          practiced.add('poultry');
        } else if (t == 'fishery' || r.isFishery) {
          practiced.add('fishery');
        } else if (t == 'bee keeping' || r.isBeeKeeping) {
          practiced.add('beekeeping');
        } else {
          practiced.add('livestock');
        }
      }
    }
    return practiced;
  }

  Future<void> _loadFromDb() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final isOnline = ConnectivityService.instance.isOnline;
      List<dynamic> data = [];

      if (isOnline) {
        final client = SupabaseService.instance.client;
        data = await client
            .from('livestock')
            .select()
            .eq('household_id', widget.householdId)
            .eq('survey_id', widget.surveyId);
      } else {
        // Offline: load from local DB
        final localRows = await LocalDatabaseService.instance.getLivestock(
          surveyId: widget.surveyId,
          householdId: widget.householdId,
        );
        data = localRows.map((r) {
          final decoded = <String, dynamic>{};
          try {
            final json = r['livestock_data_json'] as String? ?? '{}';
            decoded.addAll(
              Map<String, dynamic>.from((jsonDecode(json) as Map? ?? {})),
            );
          } catch (_) {}
          decoded['id'] = r['id'];
          decoded['animal_type'] = r['animal_type'];
          decoded['survey_id'] = r['survey_id'];
          decoded['household_id'] = r['household_id'];
          return decoded;
        }).toList();
      }

      if (!mounted) return;

      // Map DB rows by animal_type for quick lookup.
      final dbByType = <String, Map<String, dynamic>>{};
      for (final row in data) {
        final type = (row['animal_type'] as String?) ?? '';
        if (type.isNotEmpty) dbByType[type] = Map<String, dynamic>.from(row);
      }

      // Merge DB data into predefined rows
      for (int i = 0; i < _rows.length; i++) {
        final def = _kLivestockDefs[i];
        final dbRow = _findDbRowForType(dbByType, _rows[i].animalType);
        if (dbRow != null) {
          _rows[i] = _LivestockRow.fromDbRow(
            dbRow,
            def.label,
            def.isOther,
            def.isFishery,
            def.isBeeKeeping,
          );
        }
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint(
        'LivestockSection load error (Supabase): $e — trying local DB',
      );
      // Supabase failed: fall back to local DB
      try {
        final localRows = await LocalDatabaseService.instance.getLivestock(
          surveyId: widget.surveyId,
          householdId: widget.householdId,
        );
        if (localRows.isNotEmpty) {
          final dbByType = <String, Map<String, dynamic>>{};
          for (final r in localRows) {
            final decoded = <String, dynamic>{};
            try {
              final json = r['livestock_data_json'] as String? ?? '{}';
              decoded.addAll(
                Map<String, dynamic>.from((jsonDecode(json) as Map? ?? {})),
              );
            } catch (_) {}
            decoded['id'] = r['id'];
            decoded['animal_type'] = r['animal_type'];
            final type = r['animal_type'] as String? ?? '';
            if (type.isNotEmpty) dbByType[type] = decoded;
          }
          for (int i = 0; i < _rows.length; i++) {
            final def = _kLivestockDefs[i];
            final dbRow = _findDbRowForType(dbByType, _rows[i].animalType);
            if (dbRow != null) {
              _rows[i] = _LivestockRow.fromDbRow(
                dbRow,
                def.label,
                def.isOther,
                def.isFishery,
                def.isBeeKeeping,
              );
            }
          }
          if (mounted) setState(() => _isLoading = false);
          return;
        }
      } catch (localErr) {
        debugPrint('LivestockSection local fallback error: $localErr');
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Failed to load livestock data. Tap retry to try again.';
        });
      }
    }
  }

  /// Save all rows to DB: INSERT if no dbId, UPDATE if dbId exists.
  /// Only saves rows that have at least one field filled in.
  Future<void> saveData() async {
    _notifyManagementChanged();
    if (_isSaving) return;
    if (!mounted) return;
    setState(() => _isSaving = true);

    try {
      final client = SupabaseService.instance.client;
      final uid = SupabaseService.instance.currentUser?.id;
      final isOnline = ConnectivityService.instance.isOnline;

      for (final row in _rows) {
        final hasData =
            row.count != null ||
            row.selectedPurposes.isNotEmpty ||
            row.marketValues.isNotEmpty ||
            row.selectedFeedSources.isNotEmpty ||
            row.breed.trim().isNotEmpty ||
            row.remarks.trim().isNotEmpty ||
            (row.isOther && row.otherAnimalName.trim().isNotEmpty) ||
            (row.isFishery && row.fisherySpecies != null) ||
            (row.isBeeKeeping && row.remarks.trim().isNotEmpty);

        if (!hasData && row.dbId == null) continue;

        final payload = row.toDbMap(widget.householdId, widget.surveyId, uid);

        // ── Local DB dual-write ─────────────────────────────────────────────
        if (LocalDatabaseService.instance.isAvailable) {
          try {
            final localId = row.dbId ?? const Uuid().v4();
            await LocalDatabaseService.instance.upsertLivestock({
              'id': localId,
              'survey_id': widget.surveyId,
              'household_id': widget.householdId,
              'animal_type': row.animalType,
              'livestock_data_json': jsonEncode(payload),
              'created_at': DateTime.now().toIso8601String(),
            });
            final opId = 'livestock_${widget.surveyId}_${row.animalType}';
            final opPayload = jsonEncode({...payload, 'id': localId});
            await LocalDatabaseService.instance.enqueueSyncOperation(
              operationId: opId,
              targetTable: 'livestock',
              operationType: 'upsert',
              surveyId: widget.surveyId,
              householdId: widget.householdId,
              recordId: localId,
              conflictKey: '${widget.surveyId}|${row.animalType}',
              payloadJson: opPayload,
            );
            // Fix 2: refresh payload on repeated saves
            await LocalDatabaseService.instance.updatePendingSyncPayload(
              operationId: opId,
              payloadJson: opPayload,
            );
          } catch (localErr) {
            debugPrint(
              '[LocalDB] Livestock dual-write error (non-fatal): $localErr',
            );
          }
        }

        // ── Supabase write (online only) ────────────────────────────────────
        if (isOnline) {
          if (row.dbId != null) {
            await client
                .from('livestock')
                .update({
                  ...payload,
                  'updated_at': DateTime.now().toIso8601String(),
                })
                .eq('id', row.dbId!);
          } else {
            final inserted = await client
                .from('livestock')
                .insert(payload)
                .select('id')
                .single();
            final newId = inserted['id'] as String?;
            if (newId != null) row.dbId = newId;
          }
        }
      }

      if (mounted) setState(() => _isSaving = false);
      Fluttertoast.showToast(
        msg: isOnline ? 'Livestock data saved' : 'Livestock data saved locally',
        backgroundColor: AppTheme.success,
        textColor: Colors.white,
      );
    } catch (e) {
      debugPrint('LivestockSection save error: $e');
      if (mounted) setState(() => _isSaving = false);
      Fluttertoast.showToast(
        msg: 'Failed to save livestock data. Please try again.',
        backgroundColor: AppTheme.error,
        textColor: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: AppTheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadFromDb,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  'Retry',
                  style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Section E: Livestock Inventory & Management',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  if (_isSaving)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  if (!widget.isReadOnly && !_isSaving)
                    TextButton.icon(
                      onPressed: saveData,
                      icon: const Icon(Icons.save_outlined, size: 15),
                      label: Text(
                        'Save',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Record livestock and enterprises: breed, count, purpose, market value and feed source.',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: AppTheme.primary.withAlpha(179),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── 2-Page Sub-Navigation (E1–E2 vs E3–E13) ─────────────────────────
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() => _currentPage = 0);
                    widget.onPageChanged?.call(0);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _currentPage == 0
                          ? AppTheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '1. Inventory (E1–E2)',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _currentPage == 0
                            ? Colors.white
                            : Colors.grey.shade700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() => _currentPage = 1);
                    widget.onPageChanged?.call(1);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _currentPage == 1
                          ? AppTheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '2. Health & Mgmt (E3–E13)',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _currentPage == 1
                            ? Colors.white
                            : Colors.grey.shade700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_currentPage == 0) ...[
          // ── Livestock rows ────────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outline.withAlpha(51),
              ),
            ),
            child: Column(
              children: [
                for (int i = 0; i < _rows.length; i++) ...[
                  KeyedSubtree(
                    key: ValueKey(_rows[i].animalType),
                    child: _buildLivestockRow(theme, i),
                  ),
                  if (i < _rows.length - 1)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: theme.colorScheme.outline.withAlpha(26),
                      indent: 12,
                      endIndent: 12,
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildE2HiringCard(theme),
        ] else
          _buildManagementPage(theme),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildLivestockRow(ThemeData theme, int rowIndex) {
    final row = _rows[rowIndex];
    final def = _kLivestockDefs.firstWhere(
      (d) => d.type == row.animalType,
      orElse: () => _kLivestockDefs[rowIndex],
    );
    final isReadOnly = widget.isReadOnly;
    final tLower = def.type.toLowerCase();
    final hasAnyData =
        (row.count != null && row.count! > 0) ||
        row.breed.trim().isNotEmpty ||
        row.selectedPurposes.isNotEmpty ||
        row.otherAnimalName.trim().isNotEmpty ||
        row.marketValues.entries.any(
          (e) => e.key != 'e1_practised' && e.value.trim().isNotEmpty,
        );
    final isPractised =
        row.marketValues['e1_practised'] == 'true' ||
        (row.marketValues['e1_practised'] != 'false' && hasAnyData);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Animal label + Owned / Not practised toggle ──────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  def.label,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isPractised
                        ? AppTheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isPractised
                      ? const Color(0xFFD8F3DC)
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isPractised ? 'Practised' : 'Not practised',
                  style: GoogleFonts.manrope(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isPractised
                        ? const Color(0xFF1B4332)
                        : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildChoiceChip(
                theme: theme,
                label: 'Owned / Rearing',
                selected: isPractised,
                isReadOnly: isReadOnly,
                onTap: () => setState(
                  () => _rows[rowIndex].marketValues['e1_practised'] = 'true',
                ),
              ),
              const SizedBox(width: 8),
              _buildChoiceChip(
                theme: theme,
                label: 'Not practised',
                selected: !isPractised,
                isReadOnly: isReadOnly,
                onTap: () => setState(
                  () => _rows[rowIndex].marketValues['e1_practised'] = 'false',
                ),
              ),
            ],
          ),
          if (isPractised) ...[
            // ── Cattle / Buffalo: Indigenous / Crossbred / Both ────────────
            if (tLower == 'cattle' || tLower == 'buffalo') ...[
              const SizedBox(height: 10),
              Text(
                'Breed Type (Indigenous / Crossbred)',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: ['Indigenous', 'Crossbred', 'Both'].map((opt) {
                  return _buildChoiceChip(
                    theme: theme,
                    label: opt,
                    selected: row.marketValues['breed_category'] == opt,
                    isReadOnly: isReadOnly,
                    onTap: () => setState(() {
                      _rows[rowIndex].marketValues['breed_category'] = opt;
                    }),
                  );
                }).toList(),
              ),
            ],

            // ── "Other if any" — animal/enterprise name text field ─────────
            if (row.isOther) ...[
              const SizedBox(height: 8),
              _buildTextField(
                theme: theme,
                label: 'Livestock / Enterprise Name',
                value: row.otherAnimalName,
                isReadOnly: isReadOnly,
                hint: 'Enter name',
                onChanged: (v) =>
                    setState(() => _rows[rowIndex].otherAnimalName = v),
              ),
            ],

            // ── Fishery: species, system & area/capacity ───────────────────
            if (row.isFishery) ...[
              const SizedBox(height: 10),
              Text(
                'Species',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withAlpha(179),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _kFisherySpecies.map((species) {
                  final selected = row.fisherySpecies == species;
                  return _buildChoiceChip(
                    theme: theme,
                    label: species,
                    selected: selected,
                    isReadOnly: isReadOnly,
                    onTap: () => setState(() {
                      _rows[rowIndex].fisherySpecies = selected
                          ? null
                          : species;
                      if (species != 'Other species') {
                        _rows[rowIndex].fisheryOtherSpecies = '';
                      }
                    }),
                  );
                }).toList(),
              ),
              if (row.fisherySpecies == 'Other species') ...[
                const SizedBox(height: 8),
                _buildTextField(
                  theme: theme,
                  label: 'Specify other species',
                  value: row.fisheryOtherSpecies,
                  isReadOnly: isReadOnly,
                  hint: 'Enter species name',
                  onChanged: (v) =>
                      setState(() => _rows[rowIndex].fisheryOtherSpecies = v),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _labeledField(
                      'System',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            const [
                              'Pond',
                              'Tank',
                              'Others (Specify)',
                            ].contains(
                              (row.marketValues['fish_system'] == 'Other')
                                  ? 'Others (Specify)'
                                  : row.marketValues['fish_system'],
                            )
                            ? ((row.marketValues['fish_system'] == 'Other')
                                ? 'Others (Specify)'
                                : row.marketValues['fish_system'])
                            : null,
                        hint: const Text(
                          'Select',
                          style: TextStyle(fontSize: 13),
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Pond', child: Text('Pond')),
                          DropdownMenuItem(value: 'Tank', child: Text('Tank')),
                          DropdownMenuItem(
                            value: 'Others (Specify)',
                            child: Text('Others (Specify)'),
                          ),
                        ],
                        onChanged: isReadOnly
                            ? null
                            : (v) => setState(
                                () =>
                                    _rows[rowIndex]
                                        .marketValues['fish_system'] =
                                    v ?? '',
                              ),
                      ),
                      if (row.marketValues['fish_system'] == 'Others (Specify)' ||
                          row.marketValues['fish_system'] == 'Other') ...[
                        const SizedBox(height: 8),
                        _buildTextField(
                          theme: theme,
                          label: 'Specify other fish system',
                          value: row.marketValues['fish_system_other'] ?? '',
                          isReadOnly: isReadOnly,
                          hint: 'Enter fish system',
                          onChanged: (v) => setState(
                            () =>
                                _rows[rowIndex]
                                    .marketValues['fish_system_other'] =
                                v,
                          ),
                        ),
                      ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildTextField(
                      theme: theme,
                      label: 'Area / Capacity',
                      value: row.marketValues['fish_area_capacity'] ?? '',
                      isReadOnly: isReadOnly,
                      hint: 'e.g. 0.5 ac',
                      onChanged: (v) =>
                          _rows[rowIndex].marketValues['fish_area_capacity'] =
                              v,
                    ),
                  ),
                ],
              ),
            ],

            // ── Specify breed (not for Fishery, Bee keeping, Other) ────────
            if (!row.isFishery && !row.isBeeKeeping && !row.isOther) ...[
              const SizedBox(height: 10),
              _buildTextField(
                theme: theme,
                label: 'Specify breed',
                value: row.breed,
                isReadOnly: isReadOnly,
                hint: 'Enter breed',
                onChanged: (v) => setState(() => _rows[rowIndex].breed = v),
              ),
            ],

            // ── No. / Count (hidden for Fish Farming) ─────────────────────
            if (!def.isFishery) ...[
              const SizedBox(height: 10),
              _buildNumberField(
                theme: theme,
                label: def.isBeeKeeping ? 'Nos. of Box / Colonies' : 'No.',
                value: row.count,
                isReadOnly: isReadOnly,
                onChanged: (v) => setState(() => _rows[rowIndex].count = v),
              ),
            ],

            // ── Pig: Piglets produced & sold ───────────────────────────────
            if (tLower == 'pig') ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildInlineNumberTextField(
                      theme: theme,
                      label: 'Piglets produced',
                      value: row.marketValues['piglets_produced'] ?? '',
                      isReadOnly: isReadOnly,
                      hint: '0',
                      onChanged: (v) =>
                          _rows[rowIndex].marketValues['piglets_produced'] = v,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildInlineNumberTextField(
                      theme: theme,
                      label: 'Piglets sold',
                      value: row.marketValues['piglets_sold'] ?? '',
                      isReadOnly: isReadOnly,
                      hint: '0',
                      onChanged: (v) =>
                          _rows[rowIndex].marketValues['piglets_sold'] = v,
                    ),
                  ),
                ],
              ),
            ],

            // ── Poultry / Duck: Meat production ────────────────────────────
            if (tLower == 'poultry' || tLower == 'duck') ...[
              const SizedBox(height: 8),
              _buildInlineNumberTextField(
                theme: theme,
                label: 'Meat production (kg/year)',
                value: row.marketValues['meat_production_kg'] ?? '',
                isReadOnly: isReadOnly,
                hint: '0',
                onChanged: (v) =>
                    _rows[rowIndex].marketValues['meat_production_kg'] = v,
              ),
            ],

            // ── Mithun / Yak / Bee keeping: Other products ─────────────────
            if (tLower == 'mithun' || tLower == 'yak' || row.isBeeKeeping) ...[
              const SizedBox(height: 8),
              _buildTextField(
                theme: theme,
                label: 'Other products (if applicable)',
                value: row.marketValues['other_products'] ?? '',
                isReadOnly: isReadOnly,
                hint: 'e.g. Wax, cheese, hides',
                onChanged: (v) =>
                    _rows[rowIndex].marketValues['other_products'] = v,
              ),
            ],

            // ── Purpose ────────────────────────────────────────────────────
            if (def.purposes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Purpose',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: def.purposes.map((purpose) {
                  final selected = row.selectedPurposes.contains(purpose);
                  return _buildChoiceChip(
                    theme: theme,
                    label: purpose,
                    selected: selected,
                    isReadOnly: isReadOnly,
                    onTap: () => setState(() {
                      if (selected) {
                        _rows[rowIndex].selectedPurposes.remove(purpose);
                      } else {
                        _rows[rowIndex].selectedPurposes.add(purpose);
                      }
                    }),
                  );
                }).toList(),
              ),
            ],

            // ── Present Market Value & Production Sale/Consumption ─────────
            if (def.marketValueKeys.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Present Market Value (Rs)',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              ...def.marketValueKeys.map((key) {
                final isYield =
                    key.toLowerCase().contains('yield') ||
                    key.toLowerCase().contains('egg');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text(
                          key,
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _buildInlineNumberTextField(
                          theme: theme,
                          value: row.marketValues[key] ?? '',
                          isReadOnly: isReadOnly,
                          hint: isYield ? 'Enter yield' : 'Rs',
                          onChanged: (v) => setState(() {
                            _rows[rowIndex].marketValues[key] = v;
                          }),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 8),
            Text(
              'Production Consumption & Sales',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _buildInlineNumberTextField(
                    theme: theme,
                    label: 'Home consumed',
                    value: row.marketValues['qty_consumed_home'] ?? '',
                    isReadOnly: isReadOnly,
                    hint: '0',
                    onChanged: (v) =>
                        _rows[rowIndex].marketValues['qty_consumed_home'] = v,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildInlineNumberTextField(
                    theme: theme,
                    label: 'Qty sold',
                    value: row.marketValues['qty_sold'] ?? '',
                    isReadOnly: isReadOnly,
                    hint: '0',
                    onChanged: (v) =>
                        _rows[rowIndex].marketValues['qty_sold'] = v,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildInlineNumberTextField(
                    theme: theme,
                    label: 'Avg price (₹)',
                    value: row.marketValues['avg_selling_price'] ?? '',
                    isReadOnly: isReadOnly,
                    hint: '0',
                    onChanged: (v) =>
                        _rows[rowIndex].marketValues['avg_selling_price'] = v,
                  ),
                ),
              ],
            ),

            // ── Source of feed/fodder ──────────────────────────────────────
            if (def.feedSources.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Source of feed/fodder',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: def.feedSources.map((source) {
                  final selected = row.selectedFeedSources.contains(source);
                  return _buildChoiceChip(
                    theme: theme,
                    label: source,
                    selected: selected,
                    isReadOnly: isReadOnly,
                    onTap: () => setState(() {
                      if (selected) {
                        _rows[rowIndex].selectedFeedSources.remove(source);
                        if (source == 'Others (Specify)') {
                          _rows[rowIndex].otherFeedSource = '';
                        }
                      } else {
                        _rows[rowIndex].selectedFeedSources.add(source);
                      }
                    }),
                  );
                }).toList(),
              ),
              if (row.selectedFeedSources.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                _buildTextField(
                  theme: theme,
                  label: 'Specify other feed source',
                  value: row.otherFeedSource,
                  isReadOnly: isReadOnly,
                  hint: 'Enter other feed source',
                  onChanged: (v) =>
                      setState(() => _rows[rowIndex].otherFeedSource = v),
                ),
              ],
            ],
          ],

          // ── Remarks ──────────────────────────────────────────────────────
          if (row.isBeeKeeping || row.isOther) ...[
            const SizedBox(height: 10),
            _buildTextField(
              theme: theme,
              label: 'Remarks if any',
              value: row.remarks,
              isReadOnly: isReadOnly,
              hint: 'Enter remarks',
              onChanged: (v) => setState(() => _rows[rowIndex].remarks = v),
            ),
          ],
        ],
      ),
    );
  }

  // ── Helper widgets ─────────────────────────────────────────────────────────

  Widget _buildChoiceChip({
    required ThemeData theme,
    required String label,
    required bool selected,
    required bool isReadOnly,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: isReadOnly ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withAlpha(26)
              : theme.colorScheme.surface,
          border: Border.all(
            color: selected ? AppTheme.primary : Colors.grey.shade400,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppTheme.primary : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required ThemeData theme,
    required String label,
    required String value,
    required bool isReadOnly,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        TextFormField(
          initialValue: value,
          readOnly: isReadOnly,
          onChanged: onChanged,
          style: GoogleFonts.manrope(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.manrope(
              fontSize: 12,
              color: const Color(0xFF64748B),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade400),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade400),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppTheme.primary),
            ),
            filled: true,
            fillColor: isReadOnly
                ? theme.colorScheme.surfaceContainerHighest.withAlpha(77)
                : theme.colorScheme.surface,
          ),
        ),
      ],
    );
  }

  Widget _buildNumberField({
    required ThemeData theme,
    required String label,
    required int? value,
    required bool isReadOnly,
    required ValueChanged<int?> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        SizedBox(
          width: 100,
          child: TextFormField(
            initialValue: value?.toString() ?? '',
            readOnly: isReadOnly,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) => onChanged(int.tryParse(v)),
            style: GoogleFonts.manrope(fontSize: 13),
            decoration: InputDecoration(
              hintText: '0',
              hintStyle: GoogleFonts.manrope(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade400),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade400),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppTheme.primary),
              ),
              filled: true,
              fillColor: isReadOnly
                  ? theme.colorScheme.surfaceContainerHighest.withAlpha(77)
                  : theme.colorScheme.surface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _labeledField(String label, Widget field) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 6),
        field,
      ],
    );
  }

  Widget _buildInlineNumberTextField({
    required ThemeData theme,
    String? label,
    required String value,
    required bool isReadOnly,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    final field = TextFormField(
      initialValue: value,
      readOnly: isReadOnly,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      onChanged: onChanged,
      style: GoogleFonts.manrope(fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.manrope(
          fontSize: 12,
          color: const Color(0xFF64748B),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade400),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade400),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppTheme.primary),
        ),
        filled: true,
        fillColor: isReadOnly
            ? theme.colorScheme.surfaceContainerHighest.withAlpha(77)
            : theme.colorScheme.surface,
      ),
    );
    if (label == null || label.isEmpty) return field;
    return _labeledField(label, field);
  }

  Widget _buildE2HiringCard(ThemeData theme) {
    final isReadOnly = widget.isReadOnly;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'E2. Does the household hire any livestock-related facility or equipment?',
            style: GoogleFonts.manrope(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [true, false].map((val) {
              final sel = _e2HiresFacility == val;
              return ChoiceChip(
                label: Text(val ? 'Yes' : 'No'),
                selected: sel,
                selectedColor: AppTheme.primary.withValues(alpha: 0.16),
                onSelected: isReadOnly
                    ? null
                    : (_) {
                        setState(() => _e2HiresFacility = val);
                        _notifyManagementChanged();
                      },
              );
            }).toList(),
          ),
          if (_e2HiresFacility == true) ...[
            const SizedBox(height: 10),
            _labeledField(
              'Facility / equipment hired',
              TextFormField(
                initialValue: _e2FacilityName,
                readOnly: isReadOnly,
                decoration: const InputDecoration(
                  hintText: 'Enter facility or equipment name',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) {
                  _e2FacilityName = v;
                  _notifyManagementChanged();
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _labeledField(
                    'Quantity hired',
                    TextFormField(
                      initialValue: _e2QtyHired,
                      readOnly: isReadOnly,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: '0',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        _e2QtyHired = v;
                        _notifyManagementChanged();
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _labeledField(
                    'Hiring charge (₹)',
                    TextFormField(
                      initialValue: _e2HiringCharge,
                      readOnly: isReadOnly,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: '0',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        _e2HiringCharge = v;
                        _notifyManagementChanged();
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _labeledField(
              'Rate unit',
              DropdownButtonFormField<String>(
                initialValue:
                    [
                      'Per day',
                      'Per month',
                      'Per production cycle',
                    ].contains(_e2RateUnit)
                    ? _e2RateUnit
                    : 'Per day',
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: ['Per day', 'Per month', 'Per production cycle']
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: isReadOnly
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _e2RateUnit = v);
                          _notifyManagementChanged();
                        }
                      },
              ),
            ),
            const SizedBox(height: 8),
            _labeledField(
              'Source of hiring',
              DropdownButtonFormField<String>(
                initialValue:
                    [
                      'Government department / institution',
                      'FPO / Cooperative',
                      'Private agency',
                      'Individual farmer',
                      'Other',
                    ].contains(_e2HiringSource)
                    ? _e2HiringSource
                    : null,
                hint: const Text('Select source'),
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items:
                    [
                          'Government department / institution',
                          'FPO / Cooperative',
                          'Private agency',
                          'Individual farmer',
                          'Other',
                        ]
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                onChanged: isReadOnly
                    ? null
                    : (v) {
                        setState(() => _e2HiringSource = v ?? '');
                        _notifyManagementChanged();
                      },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIncidentSectionCard(
    ThemeData theme,
    List<String> speciesOptions, {
    required bool isPest,
  }) {
    final matchingEntries = _diseaseRecords
        .asMap()
        .entries
        .where(
          (e) => isPest
              ? e.value['record_type']?.toString() != 'Disease'
              : e.value['record_type']?.toString() == 'Disease',
        )
        .toList();

    return _mgmtCard(
      theme,
      isPest
          ? 'E3. Livestock Pest Management'
          : 'E4. Livestock Disease Management',
      isPest ? Icons.bug_report_outlined : Icons.medical_services_outlined,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isPest
                      ? 'Record insect pests affecting owned livestock:'
                      : 'Record diseases affecting owned livestock:',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              if (!widget.isReadOnly)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _diseaseRecords.add({
                        'record_type': isPest ? 'Pest' : 'Disease',
                        'species': speciesOptions.first,
                        'disease_name': '',
                        'stages': <String>[],
                        'infestation_level': 'Medium',
                        'attack_frequency': 'Seasonal',
                        'disease_type': 'Fungal',
                        'severity': 'Moderate',
                        'symptoms': '',
                        'control_methods': <String>[],
                        'control_method': '',
                        'photo_ref': null,
                      });
                      _notifyManagementChanged();
                    });
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(isPest ? 'Add Pest' : 'Add Disease'),
                ),
            ],
          ),
          if (matchingEntries.isEmpty)
            Text(
              isPest
                  ? 'No pest incidents recorded. Tap "Add Pest" if applicable.'
                  : 'No disease incidents recorded. Tap "Add Disease" if applicable.',
              style: GoogleFonts.manrope(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          ...matchingEntries.asMap().entries.map((entry) {
            final displayIdx = entry.key + 1;
            final idx = entry.value.key;
            final rec = entry.value.value;
            final stages = (rec['stages'] is List)
                ? (rec['stages'] as List).map((e) => e.toString()).toSet()
                : <String>{};
            final controlMethods = (rec['control_methods'] is List)
                ? (rec['control_methods'] as List)
                      .map((e) => e.toString())
                      .toSet()
                : <String>{};
            final photoRef = rec['photo_ref']?.toString();
            return Container(
              key: ValueKey('${isPest ? 'pest' : 'disease'}_$idx'),
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isPest
                              ? 'E3 Pest #$displayIdx'
                              : 'E4 Disease #$displayIdx',
                          style: GoogleFonts.manrope(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (!widget.isReadOnly)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 18,
                          ),
                          onPressed: () => setState(() {
                            _diseaseRecords.removeAt(idx);
                            _notifyManagementChanged();
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _labeledField(
                    isPest
                        ? 'E3.1 Name of livestock'
                        : 'E4.1 Name of livestock',
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: speciesOptions.contains(rec['species'])
                          ? rec['species'] as String?
                          : speciesOptions.first,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: speciesOptions
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                s,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: widget.isReadOnly
                          ? null
                          : (v) => setState(() {
                              rec['species'] = v;
                              _notifyManagementChanged();
                            }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _labeledField(
                    isPest
                        ? 'E3.2 Name of major insect pests observed'
                        : 'E4.2 Name of major diseases observed',
                    TextFormField(
                      initialValue: rec['disease_name']?.toString() ?? '',
                      readOnly: widget.isReadOnly,
                      decoration: InputDecoration(
                        hintText: isPest
                            ? 'Enter insect pest name(s)'
                            : 'Enter disease name(s)',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        rec['disease_name'] = v;
                        _notifyManagementChanged();
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isPest
                        ? 'E3.3 Stage when animal is affected:'
                        : 'E4.3 Stage when animal is affected:',
                    style: GoogleFonts.manrope(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children:
                        [
                          'Young',
                          'Adult',
                          'Pregnancy',
                          'Old',
                          'All stages',
                        ].map((st) {
                          final sel = stages.contains(st);
                          return FilterChip(
                            label: Text(
                              st,
                              style: GoogleFonts.manrope(
                                fontSize: 12.5,
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: sel
                                    ? AppTheme.primary
                                    : const Color(0xFF1E293B),
                              ),
                            ),
                            selected: sel,
                            selectedColor: AppTheme.primaryContainer,
                            onSelected: widget.isReadOnly
                                ? null
                                : (v) => setState(() {
                                    if (v) {
                                      if (st == 'All stages') {
                                        stages.clear();
                                      } else {
                                        stages.remove('All stages');
                                      }
                                      stages.add(st);
                                    } else {
                                      stages.remove(st);
                                    }
                                    rec['stages'] = stages.toList();
                                    _notifyManagementChanged();
                                  }),
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 8),
                  if (isPest) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _labeledField(
                            'E3.4 Pest infestation level',
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  const ['Low', 'Medium', 'High'].contains(
                                    rec['infestation_level']?.toString(),
                                  )
                                  ? rec['infestation_level']?.toString()
                                  : 'Medium',
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Low',
                                  child: Text(
                                    'Low',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Medium',
                                  child: Text(
                                    'Medium',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'High',
                                  child: Text(
                                    'High',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                              onChanged: widget.isReadOnly
                                  ? null
                                  : (v) => setState(() {
                                      rec['infestation_level'] = v;
                                      _notifyManagementChanged();
                                    }),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _labeledField(
                            'E3.5 Attack frequency',
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  const [
                                    'Rare',
                                    'Seasonal',
                                    'Frequent',
                                  ].contains(
                                    rec['attack_frequency']?.toString(),
                                  )
                                  ? rec['attack_frequency']?.toString()
                                  : 'Seasonal',
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Rare',
                                  child: Text(
                                    'Rare',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Seasonal',
                                  child: Text(
                                    'Seasonal',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Frequent',
                                  child: Text(
                                    'Frequent',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                              onChanged: widget.isReadOnly
                                  ? null
                                  : (v) => setState(() {
                                      rec['attack_frequency'] = v;
                                      _notifyManagementChanged();
                                    }),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: _labeledField(
                            'E4.4 Type of disease',
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  const [
                                    'Fungal',
                                    'Bacterial',
                                    'Viral',
                                    'Others (Specify)',
                                    'Not known',
                                  ].contains(
                                    rec['disease_type']?.toString() == 'Other'
                                        ? 'Others (Specify)'
                                        : rec['disease_type']?.toString(),
                                  )
                                  ? (rec['disease_type']?.toString() == 'Other'
                                      ? 'Others (Specify)'
                                      : rec['disease_type']?.toString())
                                  : 'Fungal',
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Fungal',
                                  child: Text(
                                    'Fungal',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Bacterial',
                                  child: Text(
                                    'Bacterial',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Viral',
                                  child: Text(
                                    'Viral',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Others (Specify)',
                                  child: Text(
                                    'Others (Specify)',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Not known',
                                  child: Text(
                                    'Not known',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                              onChanged: widget.isReadOnly
                                  ? null
                                  : (v) => setState(() {
                                      rec['disease_type'] = v;
                                      _notifyManagementChanged();
                                    }),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _labeledField(
                            'E4.5 Severity',
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  const [
                                    'Mild',
                                    'Moderate',
                                    'Severe',
                                  ].contains(rec['severity']?.toString())
                                  ? rec['severity']?.toString()
                                  : 'Moderate',
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Mild',
                                  child: Text(
                                    'Mild',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Moderate',
                                  child: Text(
                                    'Moderate',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'Severe',
                                  child: Text(
                                    'Severe',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                              onChanged: widget.isReadOnly
                                  ? null
                                  : (v) => setState(() {
                                      rec['severity'] = v;
                                      _notifyManagementChanged();
                                    }),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  _labeledField(
                    isPest
                        ? 'E3.6 Symptoms observed'
                        : 'E4.6 Symptoms observed',
                    TextFormField(
                      initialValue: rec['symptoms']?.toString() ?? '',
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(
                        hintText: 'Describe observed symptoms',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                      onChanged: (v) {
                        rec['symptoms'] = v;
                        _notifyManagementChanged();
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!widget.isReadOnly ||
                      (photoRef != null && photoRef.isNotEmpty))
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: widget.isReadOnly
                              ? null
                              : () async {
                                  final path =
                                      await MediaCaptureHelper.pickImagePath(
                                        context,
                                        fallbackPrefix: 'livestock_pest_photo',
                                        existingRef: rec['photo_ref']?.toString(),
                                      );
                                  if (!mounted || path == null) return;
                                  setState(() {
                                    rec['photo_ref'] = path;
                                    _notifyManagementChanged();
                                  });
                                },
                          icon: Icon(
                            photoRef != null && photoRef.isNotEmpty
                                ? Icons.check_circle_outline
                                : Icons.camera_alt_outlined,
                            size: 16,
                          ),
                          label: Text(
                            photoRef != null && photoRef.isNotEmpty
                                ? 'Photo Attached (Tap to Retake)'
                                : 'Attach Symptom Photo (Optional)',
                            style: GoogleFonts.manrope(fontSize: 11.5),
                          ),
                        ),
                        if (!widget.isReadOnly &&
                            photoRef != null &&
                            photoRef.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () => setState(() {
                              rec['photo_ref'] = null;
                              _notifyManagementChanged();
                            }),
                          ),
                      ],
                    ),
                  if (photoRef != null && photoRef.isNotEmpty)
                    MediaCaptureHelper.buildPhotoPreview(
                      context,
                      path: photoRef,
                      isReadOnly: widget.isReadOnly,
                      onRemove: () => setState(() {
                        rec['photo_ref'] = null;
                        _notifyManagementChanged();
                      }),
                    ),
                  if (!isPest) ...[
                    const SizedBox(height: 8),
                    Text(
                      'E4.7 Methods used to control (Multi-select):',
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children:
                          [
                            'Veterinary treatment',
                            'Vaccination',
                            'Traditional/ITK',
                            'Isolation',
                            'Biosecurity',
                            'Others (Specify)',
                          ].map((m) {
                            final sel = controlMethods.contains(m);
                            return FilterChip(
                              label: Text(
                                m,
                                style: GoogleFonts.manrope(
                                  fontSize: 12.5,
                                  fontWeight: sel
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: sel
                                      ? AppTheme.primary
                                      : const Color(0xFF1E293B),
                                ),
                              ),
                              selected: sel,
                              selectedColor: AppTheme.primaryContainer,
                              onSelected: widget.isReadOnly
                                  ? null
                                  : (v) => setState(() {
                                      if (v) {
                                        controlMethods.add(m);
                                      } else {
                                        controlMethods.remove(m);
                                      }
                                      rec['control_methods'] = controlMethods
                                          .toList();
                                      _notifyManagementChanged();
                                    }),
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 6),
                    _labeledField(
                      'Additional control notes',
                      TextFormField(
                        initialValue: rec['control_method']?.toString() ?? '',
                        readOnly: widget.isReadOnly,
                        decoration: const InputDecoration(
                          hintText: 'Enter additional control notes',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) {
                          rec['control_method'] = v;
                          _notifyManagementChanged();
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Page 2: E3–E13 Livestock Health, Mortality & Management ───────────────
  Widget _buildManagementPage(ThemeData theme) {
    final ownedSpecies = _rows
        .where(
          (r) =>
              r.marketValues['e1_practised'] == 'true' ||
              (r.count ?? 0) > 0 ||
              r.breed.isNotEmpty,
        )
        .map((r) => r.animalLabel)
        .toList();
    final speciesOptions = ownedSpecies.isNotEmpty
        ? ownedSpecies
        : _kLivestockDefs.map((d) => d.label).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // E3. Livestock Pest Management
        _buildIncidentSectionCard(theme, speciesOptions, isPest: true),

        const SizedBox(height: 14),

        // E4. Livestock Disease Management
        _buildIncidentSectionCard(theme, speciesOptions, isPest: false),

        const SizedBox(height: 14),

        // E5–E7: Parasite Control, Vet Services, Vaccination & Deworming
        _mgmtCard(
          theme,
          'E5–E7. Veterinary Care, Vaccination & Deworming',
          Icons.vaccines_outlined,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _mgmtMultiChips(
                'E5. Methods followed to control external parasites:',
                [
                  'Spraying',
                  'Dipping',
                  'Dusting',
                  'Veterinary medicines',
                  'Traditional/ITK',
                  'Shed sanitation',
                  'Not controlled',
                  'Others (Specify)',
                ],
                _parasiteControlMethods,
                exclusiveOption: 'Not controlled',
              ),
              if (_parasiteControlMethods.contains('Others (Specify)')) ...[
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: _e5Other,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    hintText: 'Specify other parasite control method',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    _e5Other = v;
                    _notifyManagementChanged();
                  },
                ),
              ],
              if (_parasiteControlMethods.contains('Traditional/ITK')) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer.withAlpha(80),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.link, size: 14, color: AppTheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Linked to Section H (ITK practices)',
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _mgmtMultiChips(
                'E6. Who provides treatment or veterinary advice?',
                [
                  'Veterinary doctor',
                  'Para-veterinarian',
                  'Livestock department',
                  'Local healer/ITK',
                  'Input/medicine seller',
                  'Self',
                  'No advice received',
                  'Others (Specify)',
                ],
                _vetServiceProviders,
                exclusiveOption: 'No advice received',
              ),
              if (_vetServiceProviders.contains('Others (Specify)')) ...[
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: _e6Other,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    hintText: 'Specify other advisor',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    _e6Other = v;
                    _notifyManagementChanged();
                  },
                ),
              ],
              const SizedBox(height: 12),
              _mgmtChoiceChips(
                'E7. Are animals/birds vaccination / deworming followed?',
                [
                  'Regularly',
                  'Occasionally',
                  'Never',
                  'Not aware',
                  'Not applicable',
                ],
                _vaccinationRegularity,
                (v) => _vaccinationRegularity = v,
              ),
              const SizedBox(height: 12),
              _mgmtChoiceChips(
                'E7(b). Deworming regularity:',
                [
                  'Regularly',
                  'Occasionally',
                  'Never',
                  'Not aware',
                  'Not applicable',
                ],
                _dewormingRegularity,
                (v) => _dewormingRegularity = v,
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // E8: Livestock Mortality in last 12 months
        _mgmtCard(
          theme,
          'E8. Livestock Mortality (Last 12 Months)',
          Icons.warning_amber_outlined,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _mgmtChoiceChips(
                'Any livestock/poultry mortality due to disease in the last 12 months?',
                const ['Yes', 'No', "Don't know"],
                _e8MortalityStatus,
                (v) => _e8MortalityStatus = v,
              ),
              if (_e8MortalityStatus == 'Yes') ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Capture species, number died and approximate month:',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                    if (!widget.isReadOnly)
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _mortalityRecords.add({
                            'species': speciesOptions.first,
                            'count': '1',
                            'month': 'Jan',
                            'cause': '',
                          });
                          _notifyManagementChanged();
                        }),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Loss'),
                      ),
                  ],
                ),
                ...List.generate(_mortalityRecords.length, (idx) {
                  final m = _mortalityRecords[idx];
                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _labeledField(
                                'Species',
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue:
                                      speciesOptions.contains(m['species'])
                                      ? m['species'] as String?
                                      : speciesOptions.first,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  items: speciesOptions
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(
                                            s,
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: widget.isReadOnly
                                      ? null
                                      : (v) => setState(() {
                                          m['species'] = v;
                                          _notifyManagementChanged();
                                        }),
                                ),
                              ),
                            ),
                            if (!widget.isReadOnly)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 18,
                                ),
                                onPressed: () => setState(() {
                                  _mortalityRecords.removeAt(idx);
                                  _notifyManagementChanged();
                                }),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _labeledField(
                                'Number died',
                                TextFormField(
                                  initialValue: m['count']?.toString() ?? '1',
                                  readOnly: widget.isReadOnly,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: '0',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (v) {
                                    m['count'] = v;
                                    _notifyManagementChanged();
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _labeledField(
                                'Approx. month',
                                TextFormField(
                                  initialValue: m['month']?.toString() ?? '',
                                  readOnly: widget.isReadOnly,
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. Oct',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (v) {
                                    m['month'] = v;
                                    _notifyManagementChanged();
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _labeledField(
                                'Cause',
                                TextFormField(
                                  initialValue: m['cause']?.toString() ?? '',
                                  readOnly: widget.isReadOnly,
                                  decoration: const InputDecoration(
                                    hintText: 'Enter cause',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (v) {
                                    m['cause'] = v;
                                    _notifyManagementChanged();
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // E9–E13: Training, Feeding, Breeding & Support
        _mgmtCard(
          theme,
          'E9–E13. Feeding, Breeding & Support Needs',
          Icons.support_agent_outlined,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'E9. Are you interested in livestock health & feed management training?',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  ChoiceChip(
                    label: Text(
                      'Yes',
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        fontWeight: _interestedHealthTraining == true
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: _interestedHealthTraining == true
                            ? AppTheme.primary
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    selected: _interestedHealthTraining == true,
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: widget.isReadOnly
                        ? null
                        : (_) {
                            FocusScope.of(context).unfocus();
                            setState(() {
                              _interestedHealthTraining = true;
                              _notifyManagementChanged();
                            });
                          },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(
                      'No',
                      style: GoogleFonts.manrope(
                        fontSize: 12.5,
                        fontWeight: _interestedHealthTraining == false
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: _interestedHealthTraining == false
                            ? AppTheme.primary
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    selected: _interestedHealthTraining == false,
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: widget.isReadOnly
                        ? null
                        : (_) {
                            FocusScope.of(context).unfocus();
                            setState(() {
                              _interestedHealthTraining = false;
                              _notifyManagementChanged();
                            });
                          },
                  ),
                ],
              ),
              if (_interestedHealthTraining == true) ...[
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final rawMembers =
                        (widget.initialAnswers?['B8_members'] ??
                                widget.initialAnswers?['household_members'] ??
                                widget.initialAnswers?['b1_members'])
                            as List? ??
                        [];
                    final memberOptions = rawMembers
                        .whereType<Map>()
                        .map((m) {
                          final id = m['member_id']?.toString() ?? '';
                          final name = m['member_name']?.toString() ?? '';
                          return id.isNotEmpty
                              ? '$id${name.isNotEmpty ? ' - $name' : ''}'
                              : name;
                        })
                        .where((s) => s.isNotEmpty)
                        .toList();
                    if (memberOptions.isNotEmpty) {
                      return _labeledField(
                        'Interested Household Member (Linked to Section U)',
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue:
                              memberOptions.contains(
                                _interestedTrainingMemberId,
                              )
                              ? _interestedTrainingMemberId
                              : null,
                          hint: const Text('Select member'),
                          decoration: InputDecoration(
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          items: memberOptions
                              .map(
                                (opt) => DropdownMenuItem(
                                  value: opt,
                                  child: Text(
                                    opt,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: widget.isReadOnly
                              ? null
                              : (v) {
                                  setState(
                                    () => _interestedTrainingMemberId = v ?? '',
                                  );
                                  _notifyManagementChanged();
                                },
                        ),
                      );
                    }
                    return _labeledField(
                      'Interested Household Member ID / Name (Linked to Section U)',
                      TextFormField(
                        initialValue: _interestedTrainingMemberId,
                        readOnly: widget.isReadOnly,
                        decoration: InputDecoration(
                          hintText: 'e.g. M-01 or Member Name',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (v) {
                          _interestedTrainingMemberId = v.trim();
                          _notifyManagementChanged();
                        },
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 12),
              _mgmtMultiChips(
                'E10. How do you manage feeding and fodder requirements for your livestock?',
                [
                  'Grazing',
                  'Stall feeding',
                  'Cut-and-carry green fodder',
                  'Crop residues',
                  'Purchased feed',
                  'Tree leaves and forest fodder',
                  'Combination',
                  'Others (Specify)',
                ],
                _feedingPractices,
              ),
              if (_feedingPractices.contains('Others (Specify)')) ...[
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: _e10Other,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    hintText: 'Specify other feeding practice',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    _e10Other = v;
                    _notifyManagementChanged();
                  },
                ),
              ],
              const SizedBox(height: 12),
              _mgmtMultiChips(
                'E11. What are the major difficulties you face in livestock rearing?',
                [
                  'Shortage of green fodder',
                  'Seasonal shortage of feed',
                  'High feed cost',
                  'Lack of grazing land',
                  'Poor housing facilities',
                  'Breeding difficulties',
                  'Veterinary services unavailable',
                  'Labour shortage',
                  'Lack of improved breeds',
                  'Marketing difficulties',
                  'Lack of awareness',
                  'Others (Specify)',
                ],
                _rearingDifficulties,
              ),
              if (_rearingDifficulties.contains('Others (Specify)')) ...[
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: _e11Other,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    hintText: 'Specify other difficulty',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    _e11Other = v;
                    _notifyManagementChanged();
                  },
                ),
              ],
              const SizedBox(height: 12),
              _mgmtMultiChips(
                'E12. How do you manage breeding/insemination and replacement of livestock?',
                [
                  'Natural mating',
                  'Controlled mating',
                  'Artificial insemination',
                  'Purchase of breeding animals',
                  'Own-reared replacement',
                  'Not followed',
                  'Others (Specify)',
                ],
                _breedingMethods,
                exclusiveOption: 'Not followed',
              ),
              if (_breedingMethods.contains('Others (Specify)')) ...[
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: _e12Other,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    hintText: 'Specify other breeding method',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    _e12Other = v;
                    _notifyManagementChanged();
                  },
                ),
              ],
              const SizedBox(height: 12),
              _mgmtChoiceChips(
                'E13. What primary support would you require to improve and sustain your livestock-based livelihood? ',
                [
                  'Improved breeds',
                  'Quality animals or chicks',
                  'Fodder development',
                  'Feed and nutrition support',
                  'Housing improvement',
                  'Veterinary and vaccination services',
                  'Breeding services',
                  'Training',
                  'Processing and value addition',
                  'Marketing and market linkages',
                  'Credit or financial assistance',
                  'Others (Specify)',
                ],
                _primarySupportChoice,
                (v) => _primarySupportChoice = v,
              ),
              if (_primarySupportChoice == 'Others (Specify)') ...[
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: _e13Other,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    hintText: 'Specify other primary support',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    _e13Other = v;
                    _notifyManagementChanged();
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _mgmtCard(ThemeData theme, String title, IconData icon, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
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

  Widget _mgmtMultiChips(
    String label,
    List<String> options,
    Set<String> target, {
    String? exclusiveOption,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((opt) {
            final isSel = target.contains(opt);
            return FilterChip(
              label: Text(
                opt,
                style: GoogleFonts.manrope(
                  fontSize: 12.5,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                  color: isSel ? AppTheme.primary : const Color(0xFF1E293B),
                ),
              ),
              selected: isSel,
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (v) {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        if (v) {
                          if (exclusiveOption != null) {
                            if (opt == exclusiveOption) {
                              target.clear();
                            } else {
                              target.remove(exclusiveOption);
                            }
                          }
                          target.add(opt);
                        } else {
                          target.remove(opt);
                        }
                        _notifyManagementChanged();
                      });
                    },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _mgmtChoiceChips(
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
          style: GoogleFonts.manrope(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((opt) {
            final isSel = selected == opt;
            return ChoiceChip(
              label: Text(
                opt,
                style: GoogleFonts.manrope(
                  fontSize: 12.5,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                  color: isSel ? AppTheme.primary : const Color(0xFF1E293B),
                ),
              ),
              selected: isSel,
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (v) {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        onChanged(v ? opt : null);
                        _notifyManagementChanged();
                      });
                    },
            );
          }).toList(),
        ),
      ],
    );
  }
}
