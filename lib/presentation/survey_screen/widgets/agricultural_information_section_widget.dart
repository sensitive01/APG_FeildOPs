import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../../services/supabase_service.dart';
import '../../../services/local_database_service.dart';
import '../../../services/connectivity_service.dart';
import '../../../theme/app_theme.dart';

// Key for top-level survey draft persistence
const String kSectionDAgricultureKey = 'D-AGRICULTURAL-INFORMATION';
const String kSectionDCroppingPatternKey = 'D-CROPPING-PATTERN';
const String kSectionDCropsKey = 'D-CROPS-REPEATABLE';

const Color _neutralDark = Color(0xFF1E293B);

// ─────────────────────────────────────────────────────────────────────────────
// Options constants for D1 - D12
// ─────────────────────────────────────────────────────────────────────────────
const List<String> _kD2FarmingPractices = [
  'Mono-cropping',
  'Mixed cropping',
  'Intercropping',
  'Terrace cultivation',
  'Shifting cultivation',
  'Agroforestry',
  'Integrated farming',
  'Kitchen gardening',
  'Others (Specify)',
];

const Map<String, String> _kD2FarmingPracticeDescriptions = {
  'Mono-cropping': 'Growing one crop in a field',
  'Mixed cropping': 'Two or more crops grown together without fixed rows',
  'Intercropping': 'Two or more crops grown in definite rows',
  'Terrace cultivation': 'Growing crops on terraced slopes',
  'Shifting cultivation': 'Cultivating different plots by rotation',
  'Agroforestry': 'Growing trees along with crops',
  'Integrated farming': 'Combining crops with livestock, fishery etc.',
  'Kitchen gardening': 'Growing vegetables near the house',
  'Others (Specify)': 'Any other farming practice',
};

const List<String> _kD3DominantFarmingSystems = [
  'Crop-based',
  'Livestock-based',
  'Crop–livestock',
  'Crop–fish integrated farming',
  'Crop–livestock–fish',
  'Horticulture–livestock',
  'Agroforestry-based',
  'NTFP/forest-based livelihood',
  'Mixed/subsistence/Shifting cultivation',
  'Others (Specify)',
];

const List<String> _kD4SeedSources = [
  'Own-saved seeds',
  'Local farmers/neighbours',
  'Local market',
  'Private seed dealers/companies',
  'Government department/agency',
  'KVK',
  'SAU/University',
  'FPO/cooperative',
  'Others (Specify)',
];

const List<String> _kD5SeedReplacementFrequencies = [
  'Every season',
  'Every year',
  'Once in 2–3 years',
  'More than 3 years',
  'Rarely',
  'Never',
];

const List<String> _kD7VarietyCharacteristics = [
  'High yield',
  'Drought tolerance',
  'Pest resistance',
  'Disease resistance',
  'Short duration',
  'Taste/quality',
  'Good storage quality',
  'Market preference',
  'Cold tolerance',
  'Resistance to lodging',
  'Others (Specify)',
];

const List<String> _kD9ChangeReasons = [
  'Market demand',
  'Climate change/rainfall variability',
  'Crop failure',
  'Pest and disease incidence',
  'Wildlife damage',
  'Labour shortage',
  'Water availability',
  'Declining soil fertility/land degradation',
  'Government schemes/support',
  'Availability of improved seeds',
  'Better profitability from alternative crops',
  'Others (Specify)',
];

const List<String> _kD10Categories = [
  'Agriculture crops',
  'Fruits and vegetables',
  'Medicinal and aromatic plants',
  'NTFP',
  'Others (spices, flowers, etc.)',
];

const List<String> _kD5SeasonalCategories = [
  'Cereals',
  'Millets',
  'Pulses',
  'Oilseeds',
  'Vegetables',
  'Fruits',
  'Spices',
  'Flowers',
  'Medicinal plants',
  'Fibre/commercial',
  'Others',
];

const List<String> _kD5PerennialCategories = [
  'Citrus orchards',
  'Temperate fruit orchards',
  'Tropical fruit orchards',
  'Plantation crops',
  'Perennial spices',
  'Other perennial crops',
];

const List<String> _kD5ForestCategories = [
  'Bamboo',
  'Cane and rattan',
  'Timber and multipurpose trees',
  'Medicinal and aromatic forest plants',
  'Wild edible plants and fruits',
  'Other forest products / NTFP',
];

const List<String> _kCropCategories = [
  'Seasonal crops',
  'Perennial fruit orchard',
  'Plantation crops',
  'Perennial spices',
  'Forest Trees',
  'NTFP',
];

const List<Map<String, dynamic>> _kD3bEnterpriseCategories = [
  {
    'category': 'Agricultural crops',
    'options': ['Cereals', 'Millets', 'Pulses', 'Oilseeds', 'Other crops'],
  },
  {
    'category': 'Horticulture',
    'options': [
      'Fruits',
      'Vegetables',
      'Spices',
      'Flowers',
      'Plantation crops',
      'Other horticultural crops',
    ],
  },
  {
    'category': 'Livestock',
    'options': [
      'Cattle',
      'Mithun',
      'Yak',
      'Buffalo',
      'Goat',
      'Sheep',
      'Pig',
      'Other livestock',
    ],
  },
  {
    'category': 'Poultry',
    'options': [
      'Backyard poultry',
      'Commercial poultry',
      'Duck rearing',
      'Other poultry',
    ],
  },
  {
    'category': 'Fishery',
    'options': [
      'Pond-based fish farming',
      'Paddy-cum-fish farming',
      'Trout farming',
      'Tank-based fish farming',
      'Cage culture',
      'Fish hatchery and Fingerling production',
      'Ornamental fish farming',
      'Other fishery activities(specify)',
    ],
  },
  {
    'category': 'Agroforestry',
    'options': [
      'Trees grown with crops',
      'Trees grown with livestock',
      'Farm boundary plantations',
      'Woodlots and farm forestry',
      'Other agroforestry activities(specify)',
    ],
  },
  {
    'category': 'Forest-based enterprises',
    'options': [
      'NTFP collection and marketing',
      'Bamboo',
      'Cane',
      'Medicinal and aromatic plants',
      'Other forest products(specify)',
    ],
  },
  {
    'category': 'Apiculture',
    'options': [
      'Beekeeping',
      'Honey production and processing',
      'Other apiculture activities(spcify)',
    ],
  },
  {
    'category': 'Mushroom',
    'options': [
      'Mushroom spawn production',
      'Mushroom cultivation production',
      'Mushroom processing and value addition',
      'Other mushroom activities(specify)',
    ],
  },
  {
    'category': 'Nursery and seed',
    'options': [
      'Seed production',
      'Seedling production',
      'Fruit plant nursery',
      'Ornamental plant nursery',
      'Sapling production',
      'Other nursery activities (specify)',
    ],
  },
  {
    'category': 'Sericulture',
    'options': [
      'Silkworm rearing',
      'Silkworm egg production (grainage)',
      'Silk reeling',
      'Silk yarn processing',
      'Other sericulture activities(specify)',
    ],
  },
  {
    'category': 'Food processing',
    'options': [
      'Grain processing',
      'Drying, Baking',
      'Fruit and vegetable processing',
      'Oil extraction',
      'Traditional food / Beverage',
      'Other food processing activities(specify)',
    ],
  },
  {
    'category': 'Other enterprises',
    'options': [
      'Agro-tourism',
      'Homestay',
      'Handicrafts',
      'Handloom and weaving',
      'Farm input/service enterprises',
      'Other enterprises(specify)',
    ],
  },
];

const List<String> _kSeasons = [
  'Kharif',
  'Rabi',
  'Zaid',
  'Perennial / Year-round',
];

const List<String> _kVarieties = [
  'Local',
  'Improved',
  'Hybrid',
  'Others (Specify)',
];

const List<String> _kYieldUnits = ['kg', 'quintal', 'tonne'];

const List<String> _kAreaUnits = ['Acres', 'Hectares', 'Bigha', 'Sq. m'];

const List<String> _kD6CropMasterOptions = [
  'Rice',
  'Maize',
  'Wheat',
  'Barley',
  'Finger millet',
  'Foxtail millet',
  'Pearl millet',
  'Sorghum',
  'Green gram',
  'Black gram',
  'Cowpea',
  'Chickpea',
  'Pigeon pea',
  'Rajma',
  'Field pea',
  'Soybean',
  'Mustard',
  'Rapeseed',
  'Sesame',
  'Groundnut',
  'Potato',
  'Tomato',
  'Brinjal',
  'Cabbage',
  'Cauliflower',
  'Beans',
  'Chilli',
  'Cucurbits',
  'Leafy vegetables',
  'Banana',
  'Papaya',
  'Pineapple',
  'Orange / Mandarin',
  'Apple',
  'Kiwi',
  'Mango',
  'Jackfruit',
  'Guava',
  'Tea',
  'Arecanut',
  'Ginger',
  'Turmeric',
  'Large cardamom',
  'Garlic',
  'Onion',
  'Marigold',
  'Lemongrass',
  'Citronella',
  'Bamboo',
  'Cane',
  'Others (Specify)',
];

const List<String> _kCultivationPurposes = [
  'Household consumption',
  'Sale / income generation',
  'Both consumption and sale',
  'Feed / fodder',
  'Seed production',
  'Cultural / traditional use',
  'Others (Specify)',
];

// ─────────────────────────────────────────────────────────────────────────────
// Repeatable Crop Detail Model (D11 & D12)
// ─────────────────────────────────────────────────────────────────────────────
class CropRecord {
  String id;
  String cropName;
  String? localName;
  String category;
  List<String> seasons;
  String variety;
  String? varietyOther;
  double? areaAcres;
  String areaUnit;
  double? productionYield;
  String yieldUnit;
  double? quantityConsumed;
  double? quantitySold;
  double? averageSellingPrice;
  List<String> purposes;
  String? purposeOther;

  // D6 Spec extensions
  String croppingPattern;
  String? companionCrops;
  List<String> companionCropsList;
  String? rowRatio;
  String? canopyLayer; // Upper / Middle / Lower / Ground cover

  // Perennial fruit orchards
  int? totalTrees;
  int? bearingTrees;
  int? nonBearingTrees;
  int? treesUnder3Yr;
  int? trees3to5Yr;
  int? trees6to10Yr;
  int? trees11to20Yr;
  int? treesAbove20Yr;
  String? orchardCondition;
  bool? rejuvenationNeeded;

  // Forest / NTFP
  String? forestStatus;
  String? collectionFrequency;

  CropRecord({
    String? id,
    this.cropName = '',
    this.localName,
    this.category = 'Agriculture crop',
    List<String>? seasons,
    this.variety = 'Local',
    this.varietyOther,
    this.areaAcres,
    this.areaUnit = 'Acres',
    this.productionYield,
    this.yieldUnit = 'quintal',
    this.quantityConsumed,
    this.quantitySold,
    this.averageSellingPrice,
    List<String>? purposes,
    this.purposeOther,
    this.croppingPattern = 'Sole cropping',
    this.companionCrops,
    List<String>? companionCropsList,
    this.rowRatio,
    this.canopyLayer,
    this.totalTrees,
    this.bearingTrees,
    this.nonBearingTrees,
    this.treesUnder3Yr,
    this.trees3to5Yr,
    this.trees6to10Yr,
    this.trees11to20Yr,
    this.treesAbove20Yr,
    this.orchardCondition,
    this.rejuvenationNeeded,
    this.forestStatus,
    this.collectionFrequency,
  }) : id = id ?? const Uuid().v4(),
       seasons = seasons ?? ['Kharif'],
       purposes = purposes ?? ['Both consumption and sale'],
       companionCropsList = companionCropsList ?? [];

  factory CropRecord.fromJson(Map<String, dynamic> json) {
    final legacyCompanion = json['companion_crops'] as String?;
    final parsedCompanions =
        (json['companion_crops_list'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        (legacyCompanion != null && legacyCompanion.trim().isNotEmpty
            ? legacyCompanion
                  .split(RegExp(r'[,;/]+'))
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList()
            : <String>[]);
    return CropRecord(
      id: json['id'] as String?,
      cropName: json['crop_name'] as String? ?? '',
      localName: json['local_name'] as String?,
      category: json['category'] as String? ?? 'Agriculture crop',
      seasons:
          (json['seasons'] as List?)?.map((e) => e.toString()).toList() ??
          ['Kharif'],
      variety: json['variety'] as String? ?? 'Local',
      varietyOther: json['variety_other'] as String?,
      areaAcres: (json['area_acres'] as num?)?.toDouble(),
      areaUnit: json['area_unit'] as String? ?? 'Acres',
      productionYield: (json['production_yield'] as num?)?.toDouble(),
      yieldUnit: json['yield_unit'] as String? ?? 'quintal',
      quantityConsumed: (json['quantity_consumed'] as num?)?.toDouble(),
      quantitySold: (json['quantity_sold'] as num?)?.toDouble(),
      averageSellingPrice: (json['average_selling_price'] as num?)?.toDouble(),
      purposes:
          (json['purposes'] as List?)?.map((e) => e.toString()).toList() ??
          ['Both consumption and sale'],
      purposeOther: json['purpose_other'] as String?,
      croppingPattern: json['cropping_pattern'] as String? ?? 'Sole cropping',
      companionCrops: legacyCompanion,
      companionCropsList: parsedCompanions,
      rowRatio: json['row_ratio'] as String?,
      canopyLayer: json['canopy_layer'] as String?,
      totalTrees: json['total_trees'] as int?,
      bearingTrees: json['bearing_trees'] as int?,
      nonBearingTrees: json['non_bearing_trees'] as int?,
      treesUnder3Yr: json['trees_under_3_yr'] as int?,
      trees3to5Yr: json['trees_3_to_5_yr'] as int?,
      trees6to10Yr: json['trees_6_to_10_yr'] as int?,
      trees11to20Yr: json['trees_11_to_20_yr'] as int?,
      treesAbove20Yr: json['trees_above_20_yr'] as int?,
      orchardCondition: json['orchard_condition'] as String?,
      rejuvenationNeeded: json['rejuvenation_needed'] as bool?,
      forestStatus: json['forest_status'] as String?,
      collectionFrequency: json['collection_frequency'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'crop_name': cropName,
      if (localName != null && localName!.isNotEmpty) 'local_name': localName,
      'category': category,
      'seasons': seasons,
      'variety': variety,
      if (varietyOther != null && varietyOther!.isNotEmpty)
        'variety_other': varietyOther,
      'area_acres': areaAcres,
      'area_unit': areaUnit,
      'production_yield': productionYield,
      'yield_unit': yieldUnit,
      'quantity_consumed': quantityConsumed,
      'quantity_sold': quantitySold,
      'average_selling_price': averageSellingPrice,
      'purposes': purposes,
      if (purposeOther != null && purposeOther!.isNotEmpty)
        'purpose_other': purposeOther,
      'cropping_pattern': croppingPattern,
      if (companionCropsList.isNotEmpty)
        'companion_crops_list': companionCropsList,
      if (companionCropsList.isNotEmpty)
        'companion_crops': companionCropsList.join(', ')
      else if (companionCrops != null && companionCrops!.isNotEmpty)
        'companion_crops': companionCrops,
      if (rowRatio != null && rowRatio!.isNotEmpty) 'row_ratio': rowRatio,
      if (canopyLayer != null && canopyLayer!.isNotEmpty)
        'canopy_layer': canopyLayer,
      'total_trees': totalTrees,
      'bearing_trees': bearingTrees,
      'non_bearing_trees': nonBearingTrees,
      'trees_under_3_yr': treesUnder3Yr,
      'trees_3_to_5_yr': trees3to5Yr,
      'trees_6_to_10_yr': trees6to10Yr,
      'trees_11_to_20_yr': trees11to20Yr,
      'trees_above_20_yr': treesAbove20Yr,
      if (orchardCondition != null) 'orchard_condition': orchardCondition,
      'rejuvenation_needed': rejuvenationNeeded,
      if (forestStatus != null) 'forest_status': forestStatus,
      if (collectionFrequency != null)
        'collection_frequency': collectionFrequency,
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Agricultural Information Section Widget
// ─────────────────────────────────────────────────────────────────────────────
class AgriculturalInformationSectionWidget extends StatefulWidget {
  final String householdId;
  final String surveyId;
  final Map<String, dynamic> initialAnswers;
  final bool isReadOnly;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  const AgriculturalInformationSectionWidget({
    super.key,
    required this.householdId,
    required this.surveyId,
    required this.initialAnswers,
    this.isReadOnly = false,
    this.onDataChanged,
    this.initialPage = 0,
    this.onPageChanged,
  });

  @override
  State<AgriculturalInformationSectionWidget> createState() =>
      AgriculturalInformationSectionWidgetState();
}

class AgriculturalInformationSectionWidgetState
    extends State<AgriculturalInformationSectionWidget> {
  int _currentPage =
      0; // 0: Practices & Seeds (D1-D9), 1: Cropping Matrix & Crop Details (D10-D12)

  int get currentPage => _currentPage;

  // ── D1 - D9 Controllers & State ──────────────────────────────────────────
  final TextEditingController _farmingExperienceCtrl = TextEditingController();
  final Set<String> _selectedFarmingPractices = {};
  final TextEditingController _farmingPracticesOtherCtrl =
      TextEditingController();

  String? _dominantFarmingSystem;
  final TextEditingController _dominantFarmingSystemOtherCtrl =
      TextEditingController();

  final Set<String> _selectedSeedSources = {};
  final TextEditingController _seedSourceOtherCtrl = TextEditingController();

  String? _seedReplacementFrequency;

  bool? _usedImprovedVarieties; // D6: Yes / No
  final TextEditingController _improvedVarietyNamesCtrl =
      TextEditingController();

  final Set<String> _preferredVarietyCharacteristics = {};
  final TextEditingController _varietyCharacteristicsOtherCtrl =
      TextEditingController();

  bool? _changedCroppingPattern; // D8: Yes / No

  final List<String> _reasonsForChange = [];
  final TextEditingController _reasonsForChangeOtherCtrl =
      TextEditingController();

  // ── D5 Category Identification State ─────────────────────────────────────
  final Map<String, Set<String>> _d5SeasonalSelection = {};
  bool? _d5HasPerennial;
  final Set<String> _d5PerennialCategories = {};
  bool? _d5HasForestNtfp;
  final Set<String> _d5ForestCategories = {};

  // ── D10 Cropping Matrix Controllers ──────────────────────────────────────
  // Map of category -> season -> controller
  final Map<String, Map<String, TextEditingController>> _d10MatrixControllers =
      {};

  // ── D11 & D12 Repeatable Crops List ──────────────────────────────────────
  final List<CropRecord> _cropRecords = [];

  // ── D3b Enterprise Profile State ─────────────────────────────────────────
  final Map<String, Map<String, dynamic>> _d3bEnterprises = {};
  final Set<String> _expandedD3bCategories = {};
  final Set<String> _d3aReasons = {};
  final TextEditingController _d3aReasonOtherCtrl = TextEditingController();
  String? _d4AgriculturalSeasons;

  // ── D11–D32 Agronomy, Water, Weed, Soil & Harvest State ──────────────────
  final Set<String> _landPrepMethods = {};
  final TextEditingController _landPrepOtherCtrl = TextEditingController();
  final Set<String> _landPrepDifficulties = {};
  final TextEditingController _landPrepDiffOtherCtrl = TextEditingController();
  final Set<String> _sowingMethods = {};
  final TextEditingController _sowingOtherCtrl = TextEditingController();
  String? _followsRecommendedRateSpacing;
  String? _practicesSeedTreatmentChoice;
  String? _seedTreatmentType;
  final TextEditingController _seedTreatmentOtherCtrl = TextEditingController();
  final TextEditingController _seedTreatmentCropCtrl = TextEditingController();
  final TextEditingController _seedTreatmentProductCtrl =
      TextEditingController();
  final Set<String> _waterMgmtPractices = {};
  final TextEditingController _waterMgmtOtherCtrl = TextEditingController();
  bool? _recognizesWeeds;
  final Set<String> _majorWeedTypes = {};
  final TextEditingController _weedNamesCtrl = TextEditingController();
  String? _weedSeverity;
  final TextEditingController _weedAffectedCropsCtrl = TextEditingController();
  final Set<String> _weedMgmtMethods = {};
  final TextEditingController _weedMgmtOtherCtrl = TextEditingController();
  String? _weedManualCount;
  final TextEditingController _weedChemicalCtrl = TextEditingController();
  bool? _usesIndigenousWeeding;
  final TextEditingController _weedIndigenousCtrl = TextEditingController();
  final Set<String> _weedLabour = {};
  final TextEditingController _weedLabourOtherCtrl = TextEditingController();
  final Set<String> _weedConstraints = {};
  final TextEditingController _weedConstraintsOtherCtrl =
      TextEditingController();
  final Set<String> _soilProblems = {};
  final TextEditingController _soilProblemsOtherCtrl = TextEditingController();
  final Set<String> _nutrientInputs = {};
  final TextEditingController _nutrientInputsOtherCtrl =
      TextEditingController();
  final Set<String> _nutrientBasis = {};
  final TextEditingController _nutrientBasisOtherCtrl = TextEditingController();
  bool? _soilTestedEver;
  String? _soilTestedWhen;
  bool? _shcAware;
  bool? _hasSoilHealthCard;
  bool? _shcUsed;
  final Set<String> _nutrientPractices = {};
  final TextEditingController _nutrientPracticesOtherCtrl =
      TextEditingController();
  final Set<String> _nutrientConstraints = {};
  final TextEditingController _nutrientConstraintsOtherCtrl =
      TextEditingController();
  final Set<String> _generalCroppingSystems = {};
  final TextEditingController _generalCroppingSystemsOtherCtrl =
      TextEditingController();
  bool? _followsCropRotation;
  final Set<String> _harvestMethods = {};
  final TextEditingController _harvestMethodsOtherCtrl =
      TextEditingController();
  final Set<String> _harvestDifficulties = {};
  final TextEditingController _harvestDiffOtherCtrl = TextEditingController();
  final List<String> _productionGapsSupport = [];
  final TextEditingController _productionGapsOtherCtrl =
      TextEditingController();
  final List<String> _rotationSequences = [];
  final TextEditingController _rotationInputCtrl = TextEditingController();

  List<Map<String, String>> _getHouseholdMembers() {
    final raw =
        widget.initialAnswers['B8_members'] ??
        widget.initialAnswers['household_members'] ??
        widget.initialAnswers['b1_members'];
    if (raw is List && raw.isNotEmpty) {
      final list = <Map<String, String>>[];
      for (final item in raw) {
        if (item is Map) {
          final id = item['member_id']?.toString() ?? '';
          final name = item['member_name']?.toString() ?? '';
          final rel = item['relation_to_head']?.toString() ?? '';
          final label = name.isNotEmpty
              ? '$id – $name ($rel)'
              : 'Member $id ($rel)';
          list.add({'id': id, 'name': name, 'label': label});
        }
      }
      if (list.isNotEmpty) return list;
    }
    return [
      {'id': '01', 'name': 'Head', 'label': 'Member 01 – Household Head'},
      {'id': '02', 'name': 'Spouse', 'label': 'Member 02 – Spouse'},
    ];
  }

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, 2);
    _initD10Controllers();
    _loadInitialData();
  }

  void _initD10Controllers() {
    for (final cat in _kD10Categories) {
      _d10MatrixControllers[cat] = {
        'kharif': TextEditingController(),
        'rabi': TextEditingController(),
        'zaid': TextEditingController(),
        'perennial': TextEditingController(),
      };
    }
  }

  void _loadInitialData() {
    // 1. Try to load from combined JSON key
    final raw = widget.initialAnswers[kSectionDAgricultureKey];
    Map<String, dynamic> data = {};
    if (raw is Map) {
      data = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.isNotEmpty) {
      try {
        data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      } catch (_) {}
    }

    // Fall back to top-level individual keys
    if (data.isEmpty) {
      data = widget.initialAnswers;
    }

    // D1
    final exp =
        data['D1_farming_experience'] ??
        data['farming_experience'] ??
        data['D-01'];
    if (exp != null) _farmingExperienceCtrl.text = exp.toString();

    // D2
    final d2List = data['D2_farming_practices'] ?? data['farming_practices'];
    if (d2List is List) {
      _selectedFarmingPractices.addAll(
        d2List.map((e) {
          final s = e.toString();
          if (s == 'Agroforesting') return 'Agroforestry';
          if (s.toLowerCase().startsWith('other')) return 'Others (Specify)';
          return s;
        }),
      );
    }
    _farmingPracticesOtherCtrl.text =
        data['D2_farming_practices_other']?.toString() ?? '';

    // D3
    _dominantFarmingSystem =
        data['D3_dominant_farming_system']?.toString() ??
        data['dominant_farming_system']?.toString();
    _dominantFarmingSystemOtherCtrl.text =
        data['D3_dominant_farming_system_other']?.toString() ?? '';
    if (data['D3a_reasons'] is List) {
      _d3aReasons.addAll(
        (data['D3a_reasons'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _d3aReasonOtherCtrl.text = data['D3a_reasons_other']?.toString() ?? '';
    _d4AgriculturalSeasons = data['D4_agricultural_seasons']?.toString();

    // D4
    final d4List = data['D4_seed_sources'] ?? data['seed_sources'];
    if (d4List is List) {
      _selectedSeedSources.addAll(d4List.map((e) => e.toString()));
    }
    _seedSourceOtherCtrl.text = data['D4_seed_sources_other']?.toString() ?? '';

    // D5
    _seedReplacementFrequency = data['D5_seed_replacement_frequency']
        ?.toString();

    // D6
    final d6Val = data['D6_used_improved_varieties'];
    if (d6Val != null) {
      _usedImprovedVarieties =
          d6Val == true || d6Val == 'Yes' || d6Val == 'true';
    }

    // D7
    final d7List = data['D7_preferred_variety_characteristics'];
    if (d7List is List) {
      _preferredVarietyCharacteristics.addAll(d7List.map((e) => e.toString()));
    }
    _varietyCharacteristicsOtherCtrl.text =
        data['D7_preferred_variety_characteristics_other']?.toString() ?? '';

    // D8
    final d8Val = data['D8_changed_cropping_pattern'];
    if (d8Val != null) {
      _changedCroppingPattern =
          d8Val == true || d8Val == 'Yes' || d8Val == 'true';
    }

    // D9
    final d9List = data['D9_reasons_for_change'];
    if (d9List is List) {
      _reasonsForChange.addAll(d9List.map((e) => e.toString()));
    }
    _reasonsForChangeOtherCtrl.text =
        data['D9_reasons_for_change_other']?.toString() ?? '';

    // D5 Category Identification
    final d5Sel = data['D5_category_selection'];
    if (d5Sel is Map) {
      final seasonalRaw = d5Sel['seasonal'];
      if (seasonalRaw is Map) {
        _d5SeasonalSelection.clear();
        seasonalRaw.forEach((cat, seasons) {
          if (seasons is List) {
            _d5SeasonalSelection[cat.toString()] = seasons
                .map((e) => e.toString())
                .toSet();
          }
        });
      }
      _d5HasPerennial = d5Sel['has_perennial'] as bool?;
      if (d5Sel['perennial_categories'] is List) {
        _d5PerennialCategories.clear();
        _d5PerennialCategories.addAll(
          (d5Sel['perennial_categories'] as List).map((e) => e.toString()),
        );
      }
      _d5HasForestNtfp = d5Sel['has_forest_ntfp'] as bool?;
      if (d5Sel['forest_categories'] is List) {
        _d5ForestCategories.clear();
        _d5ForestCategories.addAll(
          (d5Sel['forest_categories'] as List).map((e) => e.toString()),
        );
      }
    }

    // D10 Cropping Matrix
    final d10Map =
        data['D10_season_wise_pattern'] ??
        widget.initialAnswers[kSectionDCroppingPatternKey];
    if (d10Map is Map) {
      d10Map.forEach((catKey, seasonData) {
        if (_d10MatrixControllers.containsKey(catKey) && seasonData is Map) {
          _d10MatrixControllers[catKey]!['kharif']?.text =
              seasonData['kharif']?.toString() ?? '';
          _d10MatrixControllers[catKey]!['rabi']?.text =
              seasonData['rabi']?.toString() ?? '';
          _d10MatrixControllers[catKey]!['zaid']?.text =
              seasonData['zaid']?.toString() ?? '';
          _d10MatrixControllers[catKey]!['perennial']?.text =
              seasonData['perennial']?.toString() ?? '';
        }
      });
    }

    // D11 & D12 Repeatable Crops
    final rawCrops =
        data['D11_crops_repeatable'] ??
        widget.initialAnswers[kSectionDCropsKey];
    if (rawCrops is List && rawCrops.isNotEmpty) {
      _cropRecords.clear();
      for (final item in rawCrops) {
        if (item is Map<String, dynamic>) {
          _cropRecords.add(CropRecord.fromJson(item));
        } else if (item is Map) {
          _cropRecords.add(
            CropRecord.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    // D3b Enterprises
    final d3bRaw = data['D3b_enterprises'];
    if (d3bRaw is Map) {
      _d3bEnterprises.clear();
      d3bRaw.forEach((k, v) {
        if (v is Map) {
          _d3bEnterprises[k.toString()] = Map<String, dynamic>.from(v);
        }
      });
    }

    // D11–D32 Agronomy
    final agroRaw = data['D11_to_D32_agronomy'];
    if (agroRaw is Map) {
      void loadSet(String k, Set<String> target) {
        target.clear();
        if (agroRaw[k] is List) {
          target.addAll(
            (agroRaw[k] as List).map((e) {
              final s = e.toString();
              final lower = s.trim().toLowerCase();
              if (lower == 'other' ||
                  lower == 'others' ||
                  lower == 'other (specify)' ||
                  lower == 'other(specify)' ||
                  lower == 'others (specify)') {
                return 'Others (Specify)';
              }
              return s;
            }),
          );
        }
      }

      loadSet('land_prep_methods', _landPrepMethods);
      _landPrepOtherCtrl.text = agroRaw['land_prep_other']?.toString() ?? '';
      loadSet('land_prep_difficulties', _landPrepDifficulties);
      _landPrepDiffOtherCtrl.text =
          agroRaw['land_prep_difficulties_other']?.toString() ?? '';
      loadSet('sowing_methods', _sowingMethods);
      _sowingOtherCtrl.text = agroRaw['sowing_other']?.toString() ?? '';
      final rawSpacing =
          agroRaw['follows_recommended_rate_spacing'] ??
          agroRaw['aware_recommended_spacing'];
      if (rawSpacing is bool) {
        _followsRecommendedRateSpacing = rawSpacing ? 'Yes' : 'No';
      } else if (rawSpacing != null) {
        _followsRecommendedRateSpacing = rawSpacing.toString();
      }
      final rawSeedTreat =
          agroRaw['practices_seed_treatment_choice'] ??
          agroRaw['practices_seed_treatment'];
      if (rawSeedTreat is bool) {
        _practicesSeedTreatmentChoice = rawSeedTreat ? 'Yes' : 'No';
      } else if (rawSeedTreat != null) {
        _practicesSeedTreatmentChoice = rawSeedTreat.toString();
      }
      final rawTreat = agroRaw['seed_treatment_type'] as String?;
      _seedTreatmentType =
          (rawTreat != null && rawTreat.toLowerCase().startsWith('other'))
          ? 'Others (Specify)'
          : rawTreat;
      _seedTreatmentOtherCtrl.text =
          agroRaw['seed_treatment_other']?.toString() ?? '';
      _seedTreatmentCropCtrl.text =
          agroRaw['seed_treatment_crop']?.toString() ?? '';
      _seedTreatmentProductCtrl.text =
          agroRaw['seed_treatment_product']?.toString() ?? '';
      loadSet('water_mgmt_practices', _waterMgmtPractices);
      _waterMgmtOtherCtrl.text = agroRaw['water_mgmt_other']?.toString() ?? '';
      _recognizesWeeds = agroRaw['recognizes_weeds'] as bool?;
      loadSet('major_weed_types', _majorWeedTypes);
      _weedNamesCtrl.text = agroRaw['weed_names']?.toString() ?? '';
      if (_recognizesWeeds == null &&
          (_majorWeedTypes.isNotEmpty || _weedNamesCtrl.text.isNotEmpty)) {
        _recognizesWeeds = true;
      }
      _weedSeverity = agroRaw['weed_severity'] as String?;
      _weedAffectedCropsCtrl.text =
          agroRaw['weed_affected_crops']?.toString() ?? '';
      loadSet('weed_mgmt_methods', _weedMgmtMethods);
      if (_weedMgmtMethods.any((s) => s.toLowerCase().contains('other'))) {
        _weedMgmtMethods.removeWhere((s) => s.toLowerCase().contains('other'));
        _weedMgmtMethods.add('Others (Specify)');
      }
      _weedMgmtOtherCtrl.text = agroRaw['weed_mgmt_other']?.toString() ?? '';
      _weedManualCount = agroRaw['weed_manual_count'] as String?;
      _weedChemicalCtrl.text = agroRaw['weed_chemical_names']?.toString() ?? '';
      _usesIndigenousWeeding = agroRaw['uses_indigenous_weeding'] as bool?;
      _weedIndigenousCtrl.text =
          agroRaw['weed_indigenous_method']?.toString() ?? '';
      if (_usesIndigenousWeeding == null &&
          _weedIndigenousCtrl.text.isNotEmpty) {
        _usesIndigenousWeeding = true;
      }
      loadSet('weed_labour', _weedLabour);
      _weedLabourOtherCtrl.text =
          agroRaw['weed_labour_other']?.toString() ?? '';
      loadSet('weed_constraints', _weedConstraints);
      _weedConstraintsOtherCtrl.text =
          agroRaw['weed_constraints_other']?.toString() ?? '';
      loadSet('soil_problems', _soilProblems);
      _soilProblemsOtherCtrl.text =
          agroRaw['soil_problems_other']?.toString() ?? '';
      loadSet('nutrient_inputs', _nutrientInputs);
      _nutrientInputsOtherCtrl.text =
          agroRaw['nutrient_inputs_other']?.toString() ?? '';
      loadSet('nutrient_basis', _nutrientBasis);
      _nutrientBasisOtherCtrl.text =
          agroRaw['nutrient_basis_other']?.toString() ?? '';
      _soilTestedEver = agroRaw['soil_tested_ever'] as bool?;
      _soilTestedWhen = agroRaw['soil_tested_when'] as String?;
      _shcAware = agroRaw['shc_aware'] as bool?;
      _hasSoilHealthCard = agroRaw['has_soil_health_card'] as bool?;
      _shcUsed = agroRaw['shc_used'] as bool?;
      loadSet('nutrient_practices', _nutrientPractices);
      _nutrientPracticesOtherCtrl.text =
          agroRaw['nutrient_practices_other']?.toString() ?? '';
      loadSet('nutrient_constraints', _nutrientConstraints);
      _nutrientConstraintsOtherCtrl.text =
          agroRaw['nutrient_constraints_other']?.toString() ?? '';
      loadSet('general_cropping_systems', _generalCroppingSystems);
      _generalCroppingSystemsOtherCtrl.text =
          agroRaw['general_cropping_systems_other']?.toString() ?? '';
      _followsCropRotation = agroRaw['follows_crop_rotation'] as bool?;
      _rotationSequences.clear();
      if (agroRaw['rotation_sequences'] is List) {
        _rotationSequences.addAll(
          (agroRaw['rotation_sequences'] as List).map((e) => e.toString()),
        );
      }
      loadSet('harvest_methods', _harvestMethods);
      _harvestMethodsOtherCtrl.text =
          agroRaw['harvest_methods_other']?.toString() ?? '';
      loadSet('harvest_difficulties', _harvestDifficulties);
      _harvestDiffOtherCtrl.text =
          agroRaw['harvest_difficulties_other']?.toString() ?? '';
      _productionGapsSupport.clear();
      if (agroRaw['production_gaps_support'] is List) {
        _productionGapsSupport.addAll(
          (agroRaw['production_gaps_support'] as List).map((e) => e.toString()),
        );
      }
      _productionGapsOtherCtrl.text =
          agroRaw['production_gaps_other']?.toString() ?? '';
    }

    // Provide default initial crop record if empty
    if (_cropRecords.isEmpty) {
      _cropRecords.add(
        CropRecord(
          cropName: '',
          category: 'Agriculture crop',
          seasons: ['Kharif'],
          variety: 'Local',
          areaAcres: null,
          productionYield: null,
          yieldUnit: 'quintal',
          purposes: ['Both consumption and sale'],
        ),
      );
    }
  }

  @override
  void dispose() {
    _farmingExperienceCtrl.dispose();
    _farmingPracticesOtherCtrl.dispose();
    _dominantFarmingSystemOtherCtrl.dispose();
    _d3aReasonOtherCtrl.dispose();
    _seedSourceOtherCtrl.dispose();
    _varietyCharacteristicsOtherCtrl.dispose();
    _reasonsForChangeOtherCtrl.dispose();
    _rotationInputCtrl.dispose();
    _landPrepOtherCtrl.dispose();
    _landPrepDiffOtherCtrl.dispose();
    _sowingOtherCtrl.dispose();
    _seedTreatmentOtherCtrl.dispose();
    _seedTreatmentCropCtrl.dispose();
    _seedTreatmentProductCtrl.dispose();
    _waterMgmtOtherCtrl.dispose();
    _weedNamesCtrl.dispose();
    _weedAffectedCropsCtrl.dispose();
    _weedMgmtOtherCtrl.dispose();
    _weedChemicalCtrl.dispose();
    _weedIndigenousCtrl.dispose();
    _weedLabourOtherCtrl.dispose();
    _weedConstraintsOtherCtrl.dispose();
    _soilProblemsOtherCtrl.dispose();
    _nutrientInputsOtherCtrl.dispose();
    _nutrientBasisOtherCtrl.dispose();
    _nutrientPracticesOtherCtrl.dispose();
    _nutrientConstraintsOtherCtrl.dispose();
    _generalCroppingSystemsOtherCtrl.dispose();
    _harvestMethodsOtherCtrl.dispose();
    _harvestDiffOtherCtrl.dispose();
    _productionGapsOtherCtrl.dispose();

    for (final seasonsMap in _d10MatrixControllers.values) {
      for (final ctrl in seasonsMap.values) {
        ctrl.dispose();
      }
    }
    super.dispose();
  }

  void goToPage(int page) {
    if (page >= 0 && page <= 2) {
      setState(() => _currentPage = page);
    }
  }

  bool _hasOtherOption(Iterable<String> items) =>
      items.any((s) => s.toLowerCase().contains('other'));

  bool _validateOtherChecks(
    List<(bool selected, TextEditingController ctrl, String label)> checks,
  ) {
    for (final (selected, ctrl, label) in checks) {
      if (selected && ctrl.text.trim().isEmpty) {
        _showToast('Please specify $label');
        return false;
      }
    }
    return true;
  }

  bool validateCurrentPage() {
    if (_currentPage == 0) {
      // Experience in farming is mandatory or optional
      if (_farmingExperienceCtrl.text.trim().isEmpty) {
        _showToast('Please enter D1: Experience in farming (number of years)');
        return false;
      }
      if (!_validateOtherChecks([
        (
          _hasOtherOption(_selectedFarmingPractices),
          _farmingPracticesOtherCtrl,
          'D2: Farming practices',
        ),
        (
          (_dominantFarmingSystem ?? '').toLowerCase().contains('other'),
          _dominantFarmingSystemOtherCtrl,
          'D3: Dominant farming system',
        ),
      ])) {
        return false;
      }
      for (final entry in _d3bEnterprises.entries) {
        final record = entry.value;
        final status = record['status']?.toString();
        final hasActiveStatus =
            status != null && status.isNotEmpty && status != 'None';
        if (entry.key.toLowerCase().contains('other') &&
            hasActiveStatus &&
            (record['other_specify']?.toString().trim() ?? '').isEmpty) {
          final label = record['enterprise']?.toString() ?? 'other enterprise';
          _showToast('Please specify $label in D3b');
          return false;
        }
      }
      return true;
    } else if (_currentPage == 1) {
      for (final crop in _cropRecords) {
        if (crop.cropName == 'Others (Specify)') {
          _showToast('Please specify the crop name for "Other (specify)"');
          return false;
        }
      }
      return _validateOtherChecks([
        (
          _hasOtherOption(_selectedSeedSources),
          _seedSourceOtherCtrl,
          'D7: Seed source',
        ),
        (
          _hasOtherOption(_preferredVarietyCharacteristics),
          _varietyCharacteristicsOtherCtrl,
          'D9: Preferred variety characteristics',
        ),
      ]);
    } else if (_currentPage == 2) {
      return _validateOtherChecks([
        (
          _hasOtherOption(_reasonsForChange),
          _reasonsForChangeOtherCtrl,
          'Reason for cropping pattern change',
        ),
        (
          _hasOtherOption(_landPrepMethods),
          _landPrepOtherCtrl,
          'Land preparation method',
        ),
        (
          _hasOtherOption(_landPrepDifficulties),
          _landPrepDiffOtherCtrl,
          'Land preparation difficulty',
        ),
        (_hasOtherOption(_sowingMethods), _sowingOtherCtrl, 'Sowing method'),
        (
          _hasOtherOption(_waterMgmtPractices),
          _waterMgmtOtherCtrl,
          'Water management practice',
        ),
        (
          _hasOtherOption(_weedMgmtMethods),
          _weedMgmtOtherCtrl,
          'Weed management method',
        ),
        (
          _hasOtherOption(_soilProblems),
          _soilProblemsOtherCtrl,
          'Soil problem',
        ),
        (
          _hasOtherOption(_nutrientInputs),
          _nutrientInputsOtherCtrl,
          'Nutrient input',
        ),
        (
          _hasOtherOption(_nutrientBasis),
          _nutrientBasisOtherCtrl,
          'Nutrient application basis',
        ),
        (
          _hasOtherOption(_nutrientPractices),
          _nutrientPracticesOtherCtrl,
          'Nutrient practice',
        ),
        (
          _hasOtherOption(_nutrientConstraints),
          _nutrientConstraintsOtherCtrl,
          'Nutrient constraint',
        ),
        (
          _hasOtherOption(_generalCroppingSystems),
          _generalCroppingSystemsOtherCtrl,
          'Cropping system',
        ),
        (
          _hasOtherOption(_harvestMethods),
          _harvestMethodsOtherCtrl,
          'Harvesting method',
        ),
        (
          _hasOtherOption(_harvestDifficulties),
          _harvestDiffOtherCtrl,
          'Harvesting difficulty',
        ),
        (
          _hasOtherOption(_productionGapsSupport),
          _productionGapsOtherCtrl,
          'Production gap / support',
        ),
      ]);
    }
    return true;
  }

  void _showToast(String msg) {
    Fluttertoast.showToast(
      msg: msg,
      backgroundColor: Colors.red.shade700,
      textColor: Colors.white,
    );
  }

  void saveData() {
    // 1. Pack D10 seasonal matrix
    final d10Data = <String, Map<String, String>>{};
    _d10MatrixControllers.forEach((cat, seasonsMap) {
      d10Data[cat] = {
        'kharif': seasonsMap['kharif']?.text.trim() ?? '',
        'rabi': seasonsMap['rabi']?.text.trim() ?? '',
        'zaid': seasonsMap['zaid']?.text.trim() ?? '',
        'perennial': seasonsMap['perennial']?.text.trim() ?? '',
      };
    });

    // 2. Pack repeatable crop records
    final cropsList = _cropRecords
        .where((c) => c.cropName.trim().isNotEmpty || c.areaAcres != null)
        .map((c) => c.toJson())
        .toList();

    // 3. Complete Section D payload
    final sectionDMap = <String, dynamic>{
      'D1_farming_experience': int.tryParse(_farmingExperienceCtrl.text.trim()),
      'D2_farming_practices': _selectedFarmingPractices.toList(),
      'D2_farming_practices_other': _farmingPracticesOtherCtrl.text.trim(),
      'D3_dominant_farming_system': _dominantFarmingSystem,
      'D3_dominant_farming_system_other': _dominantFarmingSystemOtherCtrl.text
          .trim(),
      'D3a_reasons': _d3aReasons.toList(),
      'D3a_reasons_other': _d3aReasons.contains('Others (Specify)')
          ? _d3aReasonOtherCtrl.text.trim()
          : '',
      'D3b_enterprises': _d3bEnterprises,
      'D4_agricultural_seasons': _d4AgriculturalSeasons,
      'D5_category_selection': {
        'seasonal': _d5SeasonalSelection.map((k, v) => MapEntry(k, v.toList())),
        'has_perennial': _d5HasPerennial,
        'perennial_categories': _d5PerennialCategories.toList(),
        'has_forest_ntfp': _d5HasForestNtfp,
        'forest_categories': _d5ForestCategories.toList(),
      },
      'D4_seed_sources': _selectedSeedSources.toList(),
      'D4_seed_sources_other': _seedSourceOtherCtrl.text.trim(),
      'D5_seed_replacement_frequency': _seedReplacementFrequency,
      'D6_used_improved_varieties': _usedImprovedVarieties == true
          ? 'Yes'
          : (_usedImprovedVarieties == false ? 'No' : null),
      'D6_improved_variety_names': _improvedVarietyNamesCtrl.text.trim(),
      'D7_preferred_variety_characteristics': _preferredVarietyCharacteristics
          .toList(),
      'D7_preferred_variety_characteristics_other':
          _varietyCharacteristicsOtherCtrl.text.trim(),
      'D8_changed_cropping_pattern': _changedCroppingPattern == true
          ? 'Yes'
          : (_changedCroppingPattern == false ? 'No' : null),
      'D9_reasons_for_change': _reasonsForChange.toList(),
      'D9_reasons_for_change_other': _reasonsForChangeOtherCtrl.text.trim(),
      'D10_season_wise_pattern': d10Data,
      'D11_crops_repeatable': cropsList,
      'D11_to_D32_agronomy': {
        'land_prep_methods': _landPrepMethods.toList(),
        'land_prep_other': _landPrepOtherCtrl.text.trim(),
        'land_prep_difficulties': _landPrepDifficulties.toList(),
        'land_prep_difficulties_other': _landPrepDiffOtherCtrl.text.trim(),
        'sowing_methods': _sowingMethods.toList(),
        'sowing_other': _sowingOtherCtrl.text.trim(),
        'follows_recommended_rate_spacing': _followsRecommendedRateSpacing,
        'practices_seed_treatment_choice': _practicesSeedTreatmentChoice,
        'seed_treatment_type': _seedTreatmentType,
        'seed_treatment_other': _seedTreatmentType == 'Others (Specify)'
            ? _seedTreatmentOtherCtrl.text.trim()
            : '',
        'seed_treatment_crop': _seedTreatmentCropCtrl.text.trim(),
        'seed_treatment_product': _seedTreatmentProductCtrl.text.trim(),
        'water_mgmt_practices': _waterMgmtPractices.toList(),
        'water_mgmt_other': _waterMgmtOtherCtrl.text.trim(),
        'recognizes_weeds': _recognizesWeeds,
        'major_weed_types': _majorWeedTypes.toList(),
        'weed_names': _weedNamesCtrl.text.trim(),
        'weed_severity': _weedSeverity,
        'weed_affected_crops': _weedAffectedCropsCtrl.text.trim(),
        'weed_mgmt_methods': _weedMgmtMethods.toList(),
        'weed_mgmt_other': _weedMgmtOtherCtrl.text.trim(),
        'weed_manual_count': _weedManualCount,
        'weed_chemical_names': _weedChemicalCtrl.text.trim(),
        'uses_indigenous_weeding': _usesIndigenousWeeding,
        'weed_indigenous_method': _weedIndigenousCtrl.text.trim(),
        'weed_labour': _weedLabour.toList(),
        'weed_labour_other': _weedLabour.contains('Others (Specify)')
            ? _weedLabourOtherCtrl.text.trim()
            : '',
        'weed_constraints': _weedConstraints.toList(),
        'weed_constraints_other': _weedConstraints.contains('Others (Specify)')
            ? _weedConstraintsOtherCtrl.text.trim()
            : '',
        'soil_problems': _soilProblems.toList(),
        'soil_problems_other': _soilProblemsOtherCtrl.text.trim(),
        'nutrient_inputs': _nutrientInputs.toList(),
        'nutrient_inputs_other': _nutrientInputsOtherCtrl.text.trim(),
        'nutrient_basis': _nutrientBasis.toList(),
        'nutrient_basis_other': _nutrientBasisOtherCtrl.text.trim(),
        'soil_tested_ever': _soilTestedEver,
        'soil_tested_when': _soilTestedWhen,
        'shc_aware': _shcAware,
        'has_soil_health_card': _hasSoilHealthCard,
        'shc_used': _shcUsed,
        'nutrient_practices': _nutrientPractices.toList(),
        'nutrient_practices_other': _nutrientPracticesOtherCtrl.text.trim(),
        'nutrient_constraints': _nutrientConstraints.toList(),
        'nutrient_constraints_other': _nutrientConstraintsOtherCtrl.text.trim(),
        'general_cropping_systems': _generalCroppingSystems.toList(),
        'general_cropping_systems_other': _generalCroppingSystemsOtherCtrl.text
            .trim(),
        'follows_crop_rotation': _followsCropRotation,
        'rotation_sequences': _rotationSequences,
        'harvest_methods': _harvestMethods.toList(),
        'harvest_methods_other': _harvestMethodsOtherCtrl.text.trim(),
        'harvest_difficulties': _harvestDifficulties.toList(),
        'harvest_difficulties_other': _harvestDiffOtherCtrl.text.trim(),
        'production_gaps_support': _productionGapsSupport.toList(),
        'production_gaps_other': _productionGapsOtherCtrl.text.trim(),
      },
    };

    widget.initialAnswers[kSectionDAgricultureKey] = sectionDMap;
    widget.initialAnswers[kSectionDCroppingPatternKey] = d10Data;
    widget.initialAnswers[kSectionDCropsKey] = cropsList;

    // Flatten convenience keys for draft syncing
    sectionDMap.forEach((k, v) {
      widget.initialAnswers[k] = v;
    });

    widget.onDataChanged?.call(widget.initialAnswers);

    // Save crops and cropping_pattern into local database
    _saveToDatabase(d10Data, cropsList);
  }

  Future<void> _saveToDatabase(
    Map<String, Map<String, String>> d10Data,
    List<Map<String, dynamic>> cropsList,
  ) async {
    final isOnline = ConnectivityService.instance.isOnline;
    final user = SupabaseService.instance.currentUser;
    final createdBy = user?.id;

    try {
      // 1. Save Cropping Pattern rows
      for (final cat in d10Data.keys) {
        final seasons = d10Data[cat]!;
        final rowPayload = {
          'id': '${widget.surveyId}_$cat',
          'survey_id': widget.surveyId,
          'household_id': widget.householdId,
          'category': cat,
          'pattern_data_json': jsonEncode(seasons),
          'kharif': seasons['kharif'],
          'rabi': seasons['rabi'],
          'zaid': seasons['zaid'],
          'perennial': seasons['perennial'],
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };

        final patternId = const Uuid().v5(
          Namespace.url.value,
          '${widget.surveyId}_$cat',
        );
        await LocalDatabaseService.instance.upsertCroppingPattern(rowPayload);
        await LocalDatabaseService.instance.enqueueSyncOperation(
          operationId: 'cropping_pattern_${widget.surveyId}_$cat',
          targetTable: 'cropping_pattern',
          operationType: 'upsert',
          surveyId: widget.surveyId,
          householdId: widget.householdId,
          recordId: patternId,
          payloadJson: jsonEncode({
            'id': patternId,
            'survey_id': widget.surveyId,
            'household_id': widget.householdId,
            'category': cat,
            'kharif': seasons['kharif'],
            'rabi': seasons['rabi'],
            'zaid': seasons['zaid'],
            'updated_at': DateTime.now().toIso8601String(),
          }),
        );
      }

      // 2. Save Repeatable Crop Records
      for (int i = 0; i < cropsList.length; i++) {
        final crop = cropsList[i];
        final rank = i + 1;
        final cropId = crop['id']?.toString() ?? const Uuid().v4();

        final localPayload = {
          'id': cropId,
          'survey_id': widget.surveyId,
          'household_id': widget.householdId,
          'category': crop['category']?.toString() ?? 'Agriculture crop',
          'crop_rank': rank,
          'crop_data_json': jsonEncode(crop),
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };

        await LocalDatabaseService.instance.upsertCrop(localPayload);

        final remoteCropPayload = {
          'id': cropId,
          'household_id': widget.householdId,
          'survey_id': widget.surveyId,
          'crop_name': crop['crop_name']?.toString(),
          'category': crop['category']?.toString(),
          'variety': crop['variety']?.toString(),
          'area_acres': crop['area_acres'],
          'yield_kg': crop['production_yield'],
          'season': (crop['seasons'] as List?)?.join(', '),
          if (createdBy != null) 'created_by': createdBy,
          'updated_at': DateTime.now().toIso8601String(),
        };

        if (isOnline) {
          try {
            await SupabaseService.instance.client
                .from('crops')
                .upsert(remoteCropPayload);
          } catch (_) {
            await LocalDatabaseService.instance.enqueueSyncOperation(
              operationId: 'crop_${widget.surveyId}_$cropId',
              targetTable: 'crops',
              operationType: 'upsert',
              surveyId: widget.surveyId,
              householdId: widget.householdId,
              recordId: cropId,
              payloadJson: jsonEncode(remoteCropPayload),
            );
          }
        } else {
          await LocalDatabaseService.instance.enqueueSyncOperation(
            operationId: 'crop_${widget.surveyId}_$cropId',
            targetTable: 'crops',
            operationType: 'upsert',
            surveyId: widget.surveyId,
            householdId: widget.householdId,
            recordId: cropId,
            payloadJson: jsonEncode(remoteCropPayload),
          );
        }
      }
    } catch (e) {
      debugPrint('[Section D] Local save error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.primary.withAlpha(15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withAlpha(40)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.agriculture,
                  color: AppTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Section D',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      'Agricultural Information & Cropping System',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _buildStepNavigation(theme),
        const SizedBox(height: 16),
        if (_currentPage == 0)
          _buildPracticesPage(theme)
        else if (_currentPage == 1)
          _buildCroppingMatrixPage(theme)
        else
          _buildAgronomyPage(theme),
      ],
    );
  }

  // ── Step Navigation ────────────────────────────────────────────────────────
  Widget _buildStepNavigation(ThemeData theme) {
    final steps = [
      {
        'title': '1. System & Seasons (D1–D4)',
        'icon': Icons.agriculture_outlined,
      },
      {'title': '2. Crops & Seeds (D5–D10)', 'icon': Icons.grid_on_outlined},
      {'title': '3. Agronomy (D11–D32)', 'icon': Icons.eco_outlined},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: List.generate(steps.length, (idx) {
          final isSelected = _currentPage == idx;
          final isCompleted = _currentPage > idx;
          final step = steps[idx];

          return Expanded(
            child: InkWell(
              onTap: () {
                if (validateCurrentPage()) {
                  setState(() => _currentPage = idx);
                  widget.onPageChanged?.call(idx);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primary.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_circle
                          : (step['icon'] as IconData),
                      size: 20,
                      color: isSelected
                          ? AppTheme.primary
                          : (isCompleted
                                ? Colors.green.shade700
                                : Colors.grey.shade600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step['title'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? AppTheme.primary
                            : (isCompleted
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── D3b Enterprise Profile Card ───────────────────────────────────────────
  Widget _buildD3bEnterprisesCard(ThemeData theme) {
    int activeCount = 0;
    _d3bEnterprises.forEach((k, v) {
      final s = v['status']?.toString();
      if (s != null && s.isNotEmpty && s != 'None') {
        activeCount++;
      }
    });

    final members = _getHouseholdMembers();

    return _card(
      title: 'D3b. Household Enterprise Profile',
      icon: Icons.business_center_outlined,
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Record operational status and family member involvement across enterprises:',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              if (activeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8F3DC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$activeCount active',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1B4332),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ..._kD3bEnterpriseCategories.map((catMap) {
            final catName = catMap['category'] as String;
            final options = (catMap['options'] as List).cast<String>();
            final isExpanded = _expandedD3bCategories.contains(catName);

            int catActive = 0;
            for (final opt in options) {
              final key = '$catName/$opt';
              final s = _d3bEnterprises[key]?['status']?.toString();
              if (s != null && s.isNotEmpty && s != 'None') {
                catActive++;
              }
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: isExpanded ? Colors.grey.shade50 : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isExpanded
                      ? AppTheme.primary.withAlpha(80)
                      : Colors.grey.shade200,
                ),
              ),
              child: Column(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedD3bCategories.remove(catName);
                        } else {
                          _expandedD3bCategories.add(catName);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_right,
                            color: AppTheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              catName,
                              style: GoogleFonts.manrope(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          if (catActive > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$catActive engaged',
                                style: GoogleFonts.manrope(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF2E7D32),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (isExpanded)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 12,
                        right: 12,
                        bottom: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: options.map((opt) {
                          final key = '$catName/$opt';
                          final record = _d3bEnterprises[key] ?? {};
                          final status = record['status']?.toString();
                          final membersInvolved =
                              (record['members_involved'] as List?)
                                  ?.cast<String>() ??
                              [];
                          final management = record['primary_management']
                              ?.toString();
                          final isPracticing =
                              status == 'Practicing' || status == 'Seasonal';
                          final isOtherOption = opt.toLowerCase().contains(
                            'other',
                          );
                          final hasActiveStatus =
                              status != null &&
                              status.isNotEmpty &&
                              status != 'None';

                          return Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        opt,
                                        style: GoogleFonts.manrope(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    DropdownButton<String>(
                                      value: status,
                                      hint: Text(
                                        'Status',
                                        style: GoogleFonts.manrope(
                                          fontSize: 12,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                      isDense: true,
                                      underline: const SizedBox(),
                                      items: const [
                                        DropdownMenuItem(
                                          value: null,
                                          child: Text(
                                            'None / Not Practiced',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Practicing',
                                          child: Text(
                                            'Currently practising',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.green,
                                            ),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Seasonal',
                                          child: Text(
                                            'Occasionally',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.blue,
                                            ),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Discontinued',
                                          child: Text(
                                            'Discontinued',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.orange,
                                            ),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Planning to start',
                                          child: Text(
                                            'Planning to start',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.purple,
                                            ),
                                          ),
                                        ),
                                      ],
                                      onChanged: widget.isReadOnly
                                          ? null
                                          : (val) {
                                              setState(() {
                                                if (val == null) {
                                                  _d3bEnterprises.remove(key);
                                                } else {
                                                  _d3bEnterprises[key] = {
                                                    ...record,
                                                    'category': catName,
                                                    'enterprise': opt,
                                                    'status': val,
                                                  };
                                                }
                                              });
                                            },
                                    ),
                                  ],
                                ),
                                if (isOtherOption && hasActiveStatus) ...[
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    key: ValueKey('d3b_other_$key'),
                                    initialValue:
                                        record['other_specify']?.toString() ??
                                        '',
                                    readOnly: widget.isReadOnly,
                                    style: GoogleFonts.manrope(
                                      fontSize: 13,
                                      color: const Color(0xFF1E293B),
                                    ),
                                    decoration: _inputDecoration(
                                      theme,
                                      'Please specify...',
                                    ),
                                    onChanged: (val) {
                                      _d3bEnterprises[key] = {
                                        ...record,
                                        'category': catName,
                                        'enterprise': opt,
                                        'status': status,
                                        'other_specify': val,
                                      };
                                    },
                                  ),
                                ],
                                if (isPracticing) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Household members involved:',
                                    style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: members.map((m) {
                                      final id = m['id'] ?? '';
                                      final label = m['label'] ?? id;
                                      final isSel = membersInvolved.contains(
                                        id,
                                      );
                                      return FilterChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          label,
                                          style: GoogleFonts.manrope(
                                            fontSize: 11,
                                            fontWeight: isSel
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                        selected: isSel,
                                        selectedColor: const Color(0xFFD8F3DC),
                                        checkmarkColor: const Color(0xFF1B4332),
                                        onSelected: widget.isReadOnly
                                            ? null
                                            : (sel) {
                                                setState(() {
                                                  final updated =
                                                      List<String>.from(
                                                        membersInvolved,
                                                      );
                                                  if (sel) {
                                                    updated.add(id);
                                                  } else {
                                                    updated.remove(id);
                                                  }
                                                  _d3bEnterprises[key] = {
                                                    ...record,
                                                    'category': catName,
                                                    'enterprise': opt,
                                                    'status': status,
                                                    'members_involved': updated,
                                                  };
                                                });
                                              },
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        'Primary Management: ',
                                        style: GoogleFonts.manrope(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: DropdownButton<String>(
                                          value: management,
                                          isDense: true,
                                          hint: Text(
                                            'Select',
                                            style: GoogleFonts.manrope(
                                              fontSize: 11,
                                            ),
                                          ),
                                          underline: const SizedBox(),
                                          items: const [
                                            DropdownMenuItem(
                                              value: 'Male managed',
                                              child: Text(
                                                'Male managed',
                                                style: TextStyle(fontSize: 11),
                                              ),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Female managed',
                                              child: Text(
                                                'Female managed',
                                                style: TextStyle(fontSize: 11),
                                              ),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Jointly managed',
                                              child: Text(
                                                'Jointly managed',
                                                style: TextStyle(fontSize: 11),
                                              ),
                                            ),
                                          ],
                                          onChanged: widget.isReadOnly
                                              ? null
                                              : (val) {
                                                  setState(() {
                                                    _d3bEnterprises[key] = {
                                                      ...record,
                                                      'category': catName,
                                                      'enterprise': opt,
                                                      'status': status,
                                                      'primary_management': val,
                                                    };
                                                  });
                                                },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PAGE 3: Agronomy, Water, Weed, Soil & Harvesting (D11 – D32)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildAgronomyPage(ThemeData theme) {
    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          title: 'D11–D12b. Land Preparation, Sowing & Seed Treatment',
          icon: Icons.landscape_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _agroMultiChips(
                'D11. How is the field prepared before sowing/planting?',
                [
                  'Manual digging',
                  'Traditional tools',
                  'Animal-drawn plough',
                  'Power tiller',
                  'Tractor',
                  'Zero or minimum tillage',
                  'No land preparation',
                  'Others (Specify)',
                ],
                _landPrepMethods,
                exclusiveOption: 'No land preparation',
              ),
              if (_landPrepMethods.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _landPrepOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other land preparation method',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroMultiChips(
                'D11a. What are the major difficulties in land preparation?',
                [
                  'Steep/sloping terrain',
                  'Small or fragmented plots',
                  'Stones or stumps',
                  'Soil erosion',
                  'Labour shortage',
                  'Machinery not accessible',
                  'High hiring cost',
                  'Wet or waterlogged soil',
                  'Others (Specify)',
                ],
                _landPrepDifficulties,
              ),
              if (_landPrepDifficulties.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _landPrepDiffOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other difficulty',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroMultiChips('D12. How do you sow or plant the crop?', [
                'Broadcasting',
                'Line sowing',
                'Dibbling',
                'Transplanting',
                'Seed drill or planter',
                'Planting material or seedlings',
                'Others (Specify)',
              ], _sowingMethods),
              if (_sowingMethods.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _sowingOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other sowing/planting method',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroChoiceChips(
                'D12a. Do you follow the recommended seed rate, spacing or plant population?',
                ['Yes', 'Partially', 'No', 'Not aware'],
                _followsRecommendedRateSpacing,
                (v) => _followsRecommendedRateSpacing = v,
              ),
              const SizedBox(height: 12),
              _agroChoiceChips(
                'D12b. Do you treat seeds or planting material before sowing/planting?',
                ['Yes', 'No', 'Not aware'],
                _practicesSeedTreatmentChoice,
                (v) => _practicesSeedTreatmentChoice = v,
              ),
              if (_practicesSeedTreatmentChoice == 'Yes') ...[
                const SizedBox(height: 8),
                _agroChoiceChips(
                  'Treatment type:',
                  [
                    'Fungicide',
                    'Insecticide',
                    'Bio-inoculant',
                    'Biofertilizer',
                    'Botanical or traditional treatment',
                    'Hot-water or other physical treatment',
                    'Others (Specify)',
                  ],
                  _seedTreatmentType,
                  (v) => _seedTreatmentType = v,
                ),
                if (_seedTreatmentType == 'Others (Specify)') ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _seedTreatmentOtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other seed treatment type',
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _seedTreatmentCropCtrl,
                        readOnly: widget.isReadOnly,
                        decoration: _inputDecoration(
                          theme,
                          'Crop name (optional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _seedTreatmentProductCtrl,
                        readOnly: widget.isReadOnly,
                        decoration: _inputDecoration(
                          theme,
                          'Product name (optional)',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          title: 'D13–D20. Water & Weed Management',
          icon: Icons.water_drop_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _agroMultiChips(
                'D13. How do you manage water for the crop during different seasons?',
                [
                  'Rainfed only',
                  'Gravity-fed channel or bamboo pipe',
                  'Spring or stream',
                  'Farm pond or jalkund',
                  'Pump lifting',
                  'Drip',
                  'Sprinkler',
                  'Others (Specify)',
                ],
                _waterMgmtPractices,
                exclusiveOption: 'Rainfed only',
              ),
              if (_waterMgmtPractices.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _waterMgmtOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other water management method',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroYesNo(
                'D14. Do you recognize the weeds by group/name?',
                _recognizesWeeds,
                (v) => _recognizesWeeds = v,
              ),
              if (_recognizesWeeds == true) ...[
                const SizedBox(height: 8),
                _agroMultiChips('Weed groups observed:', [
                  'Grasses',
                  'Sedges',
                  'Broad leaves',
                ], _majorWeedTypes),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _weedNamesCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Name few weeds frequently observed at your farm',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroChoiceChips(
                'D15. How severe is the weed infestation?',
                ['Low', 'Moderate', 'Severe'],
                _weedSeverity,
                (v) => _weedSeverity = v,
              ),
              const SizedBox(height: 12),
              _label(
                'D16. Which crops face major weed infestation at your farm?',
                theme,
              ),
              TextFormField(
                controller: _weedAffectedCropsCtrl,
                readOnly: widget.isReadOnly,
                decoration: _inputDecoration(
                  theme,
                  'Enter crops facing major weed infestation',
                ),
              ),
              const SizedBox(height: 12),
              _agroMultiChips(
                'D17. How do you manage weeds in your crop?',
                [
                  'Only Manual',
                  'Tools',
                  'Mulching',
                  'Chemical weedicides',
                  'No control',
                  'Others (Specify)',
                ],
                _weedMgmtMethods,
                exclusiveOption: 'No control',
                onOtherUnselected: _weedMgmtOtherCtrl.clear,
              ),
              if (_hasOtherOption(_weedMgmtMethods)) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _weedMgmtOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other weed management method',
                  ),
                ),
              ],
              if (_weedMgmtMethods.contains('Only Manual')) ...[
                const SizedBox(height: 8),
                _agroChoiceChips(
                  'D17a. Manual weeding frequency:',
                  ['Once', 'Twice', 'Thrice'],
                  _weedManualCount,
                  (v) => _weedManualCount = v,
                ),
              ],
              if (_weedMgmtMethods.contains('Chemical weedicides')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _weedChemicalCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify chemical weedicide name(s)',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _agroYesNo(
                'D18. Any indigenous method used for weeding?',
                _usesIndigenousWeeding,
                (v) => _usesIndigenousWeeding = v,
              ),
              if (_usesIndigenousWeeding == true) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _weedIndigenousCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify indigenous weeding method',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _agroMultiChips('D19. Who does manual weeding?', [
                'Men from family',
                'Women from family',
                'Both',
                'Community',
                'Hired labour',
                'Others (Specify)',
              ], _weedLabour),
              if (_weedLabour.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _weedLabourOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify who does manual weeding',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _agroMultiChips(
                'D20. What are the major constraints in weed management?',
                [
                  'Labour shortage',
                  'High labour cost',
                  'Lack of tools',
                  'Difficult terrain',
                  'Lack of knowledge',
                  'Others (Specify)',
                ],
                _weedConstraints,
              ),
              if (_weedConstraints.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _weedConstraintsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other weed management constraint',
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          title: 'D21–D25. Soil Health & Nutrient Management',
          icon: Icons.layers_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _agroMultiChips(
                'D21. Major soil problem felt by you at your farm:',
                [
                  'Acidity',
                  'Erosion',
                  'Low fertility',
                  'Poor Drainage',
                  'Moisture shortage',
                  'Landslide',
                  'Compaction',
                  'None',
                  'Others (Specify)',
                ],
                _soilProblems,
                exclusiveOption: 'None',
              ),
              if (_soilProblems.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _soilProblemsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other soil problem',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroMultiChips(
                'D22. What types of manures and fertilizers do you use for crop cultivation?',
                [
                  'FYM',
                  'Compost',
                  'Vermicompost',
                  'Green manure',
                  'Biofertilizers',
                  'Chemical fertilizers',
                  'Combination',
                  'None',
                  'Others (Specify)',
                ],
                _nutrientInputs,
                exclusiveOption: 'None',
              ),
              if (_nutrientInputs.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nutrientInputsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other manure / fertilizer',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroMultiChips(
                'D23. How do you decide the type and quantity of manure or fertilizer to apply? ',
                [
                  'Soil testing',
                  'Soil Health Card',
                  'Agriculture or KVK recommendation',
                  'Input dealer advice',
                  'Previous experience',
                  'Others (Specify)',
                ],
                _nutrientBasis,
              ),
              if (_nutrientBasis.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nutrientBasisOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(theme, 'Specify other basis'),
                ),
              ],
              const SizedBox(height: 10),
              _agroYesNo(
                'Have you ever tested the soil of your farm?',
                _soilTestedEver,
                (v) => _soilTestedEver = v,
              ),
              if (_soilTestedEver == true) ...[
                const SizedBox(height: 8),
                _agroChoiceChips(
                  'When was soil tested?',
                  [
                    'Within last year',
                    '1–3 years ago',
                    'More than 3 years ago',
                  ],
                  _soilTestedWhen,
                  (v) => _soilTestedWhen = v,
                ),
              ],
              const SizedBox(height: 10),
              _agroYesNo(
                'Are you aware of the Soil Health Card?',
                _shcAware,
                (v) => _shcAware = v,
              ),
              const SizedBox(height: 10),
              _agroYesNo(
                'Do you possess a Soil Health Card (SHC)?',
                _hasSoilHealthCard,
                (v) => _hasSoilHealthCard = v,
              ),
              if (_hasSoilHealthCard == true) ...[
                const SizedBox(height: 8),
                _agroYesNo(
                  'Has SHC been used to guide fertilizer application?',
                  _shcUsed,
                  (v) => _shcUsed = v,
                ),
              ],
              const SizedBox(height: 10),
              _agroMultiChips(
                'D24. Major nutrient management practices followed in your fields:',
                [
                  'Crop residue incorporation',
                  'Crop rotation with legumes',
                  'Organic manure application',
                  'Balanced fertilizer application',
                  'Split application',
                  'Green manuring',
                  'Others (Specify)',
                ],
                _nutrientPractices,
              ),
              if (_nutrientPractices.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nutrientPracticesOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other nutrient practice',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _agroMultiChips(
                'D25. Major constraints in nutrient management:',
                [
                  'High cost',
                  'Non-availability of fertilizers or manures',
                  'Lack of soil testing facilities',
                  'Lack of technical knowledge',
                  'Difficult transportation',
                  'Poor soil fertility',
                  'Others (Specify)',
                ],
                _nutrientConstraints,
              ),
              if (_nutrientConstraints.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nutrientConstraintsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other nutrient constraint',
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          title: 'D26–D32. Cropping System, Rotation & Harvesting',
          icon: Icons.agriculture_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _agroMultiChips(
                'D26. What cropping system do you generally follow in your fields?',
                [
                  'Sole cropping',
                  'Mixed cropping',
                  'Intercropping',
                  'Sequential cropping',
                  'Relay cropping',
                  'Multiple cropping',
                  'Others (Specify)',
                ],
                _generalCroppingSystems,
              ),
              if (_generalCroppingSystems.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _generalCroppingSystemsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other cropping system',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroYesNo(
                'D27. Have you changed your cropping pattern during the last five years?',
                _changedCroppingPattern,
                (v) => _changedCroppingPattern = v,
              ),
              if (_changedCroppingPattern == true) ...[
                const SizedBox(height: 10),
                _label(
                  'D28. Reasons for change in cropping pattern (Tap in priority order, max 5):',
                  theme,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kD9ChangeReasons.map((reason) {
                    final rankIdx = _reasonsForChange.indexOf(reason);
                    final sel = rankIdx >= 0;
                    return FilterChip(
                      label: Text(
                        sel ? '#${rankIdx + 1} $reason' : reason,
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                          color: sel
                              ? const Color(0xFF1B4332)
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      selected: sel,
                      selectedColor: const Color(0xFFD8F3DC),
                      backgroundColor: Colors.white,
                      checkmarkColor: const Color(0xFF1B4332),
                      side: BorderSide(
                        color: sel
                            ? const Color(0xFF2D6A4F)
                            : Colors.grey.shade300,
                        width: sel ? 1.5 : 1.0,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onSelected: widget.isReadOnly
                          ? null
                          : (val) {
                              setState(() {
                                if (val) {
                                  if (!_reasonsForChange.contains(reason) &&
                                      _reasonsForChange.length < 5) {
                                    _reasonsForChange.add(reason);
                                  }
                                } else {
                                  _reasonsForChange.remove(reason);
                                }
                              });
                            },
                    );
                  }).toList(),
                ),
                if (_reasonsForChange.contains('Others (Specify)')) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _reasonsForChangeOtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other reason for change',
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              _agroYesNo(
                'D29. Do you practise crop rotation in your fields?',
                _followsCropRotation,
                (v) => _followsCropRotation = v,
              ),
              if (_followsCropRotation == true) ...[
                const SizedBox(height: 10),
                Text(
                  'D29a. Crop Rotation Sequences (e.g. Maize → Pulse → Millet)',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                if (!widget.isReadOnly)
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _rotationInputCtrl,
                          decoration: _inputDecoration(
                            theme,
                            'e.g. Maize → Pulse → Millet',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          final seq = _rotationInputCtrl.text.trim();
                          if (seq.isNotEmpty) {
                            setState(() {
                              _rotationSequences.add(seq);
                              _rotationInputCtrl.clear();
                            });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                if (_rotationSequences.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: List.generate(_rotationSequences.length, (i) {
                      return Chip(
                        label: Text(
                          '${i + 1}. ${_rotationSequences[i]}',
                          style: GoogleFonts.manrope(fontSize: 11.5),
                        ),
                        onDeleted: widget.isReadOnly
                            ? null
                            : () => setState(
                                () => _rotationSequences.removeAt(i),
                              ),
                      );
                    }),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              _agroMultiChips('D30. How do you harvest the crop?', [
                'Manual harvesting',
                'Traditional tools',
                'Mechanical harvesting',
                'Staggered or repeated picking',
                'Others (Specify)',
              ], _harvestMethods),
              if (_harvestMethods.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _harvestMethodsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other harvesting method',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroMultiChips(
                'D31. Major harvesting and immediate post-harvest difficulties:',
                [
                  'Labour shortage',
                  'Lack of tools or machinery',
                  'Difficult terrain or access',
                  'Weather during harvest',
                  'Lack of drying floor or facility',
                  'Storage shortage',
                  'Transport difficulty',
                  'High post-harvest losses',
                  'Others (Specify)',
                ],
                _harvestDifficulties,
              ),
              if (_harvestDifficulties.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _harvestDiffOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other post-harvest difficulty',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _agroRankedChips(
                'D32. Major gaps in crop production & management requiring support (Tap in priority order, max 3):',
                [
                  'Land preparation/tools',
                  'Quality seed or planting material',
                  'Sowing and planting methods',
                  'Irrigation and water management',
                  'Nutrient management',
                  'Weed management',
                  'Pest and disease management',
                  'Harvesting',
                  'Drying and storage',
                  'Others (Specify)',
                ],
                _productionGapsSupport,
                maxSelections: 3,
              ),
              if (_productionGapsSupport.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _productionGapsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other production gap',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _agroRankedChips(
    String label,
    List<String> options,
    List<String> target, {
    int maxSelections = 3,
  }) {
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
            final idx = target.indexOf(opt);
            final sel = idx >= 0;
            return FilterChip(
              label: Text(
                sel ? '#${idx + 1} $opt' : opt,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                  color: sel
                      ? const Color(0xFF1B4332)
                      : const Color(0xFF1E293B),
                ),
              ),
              selected: sel,
              selectedColor: const Color(0xFFD8F3DC),
              backgroundColor: Colors.white,
              checkmarkColor: const Color(0xFF1B4332),
              side: BorderSide(
                color: sel ? const Color(0xFF2D6A4F) : Colors.grey.shade300,
                width: sel ? 1.5 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onSelected: widget.isReadOnly
                  ? null
                  : (v) => setState(() {
                      if (v) {
                        if (!target.contains(opt) &&
                            target.length < maxSelections) {
                          target.add(opt);
                        }
                      } else {
                        target.remove(opt);
                      }
                    }),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _agroMultiChips(
    String label,
    List<String> options,
    Set<String> target, {
    String? exclusiveOption,
    VoidCallback? onOtherUnselected,
  }) {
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
            final sel = target.contains(opt);
            return FilterChip(
              label: Text(
                opt,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                  color: sel
                      ? const Color(0xFF1B4332)
                      : const Color(0xFF1E293B),
                ),
              ),
              selected: sel,
              selectedColor: const Color(0xFFD8F3DC),
              backgroundColor: Colors.white,
              checkmarkColor: const Color(0xFF1B4332),
              side: BorderSide(
                color: sel ? const Color(0xFF2D6A4F) : Colors.grey.shade300,
                width: sel ? 1.5 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onSelected: widget.isReadOnly
                  ? null
                  : (v) => setState(() {
                      if (v) {
                        if (exclusiveOption != null) {
                          if (opt == exclusiveOption) {
                            target.clear();
                            onOtherUnselected?.call();
                          } else {
                            target.remove(exclusiveOption);
                          }
                        }
                        target.add(opt);
                      } else {
                        target.remove(opt);
                        if (opt.toLowerCase().contains('other')) {
                          target.removeWhere(
                            (s) => s.toLowerCase().contains('other'),
                          );
                          onOtherUnselected?.call();
                        }
                      }
                    }),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _agroChoiceChips(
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
            final sel = selected == opt;
            return ChoiceChip(
              label: Text(
                opt,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                  color: sel
                      ? const Color(0xFF1B4332)
                      : const Color(0xFF1E293B),
                ),
              ),
              selected: sel,
              selectedColor: const Color(0xFFD8F3DC),
              backgroundColor: Colors.white,
              side: BorderSide(
                color: sel ? const Color(0xFF2D6A4F) : Colors.grey.shade300,
                width: sel ? 1.5 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onSelected: widget.isReadOnly
                  ? null
                  : (v) => setState(() => onChanged(v ? opt : null)),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _agroYesNo(String label, bool? value, void Function(bool) onChanged) {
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
              label: Text(
                'Yes',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: value == true ? FontWeight.w700 : FontWeight.w600,
                  color: value == true
                      ? const Color(0xFF1B4332)
                      : const Color(0xFF1E293B),
                ),
              ),
              selected: value == true,
              selectedColor: const Color(0xFFD8F3DC),
              backgroundColor: Colors.white,
              side: BorderSide(
                color: value == true
                    ? const Color(0xFF2D6A4F)
                    : Colors.grey.shade300,
                width: value == true ? 1.5 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onSelected: widget.isReadOnly
                  ? null
                  : (_) {
                      if (value == true) return;
                      setState(() => onChanged(true));
                    },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(
                'No',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: value == false
                      ? FontWeight.w700
                      : FontWeight.w600,
                  color: value == false
                      ? const Color(0xFF1B4332)
                      : const Color(0xFF1E293B),
                ),
              ),
              selected: value == false,
              selectedColor: const Color(0xFFD8F3DC),
              backgroundColor: Colors.white,
              side: BorderSide(
                color: value == false
                    ? const Color(0xFF2D6A4F)
                    : Colors.grey.shade300,
                width: value == false ? 1.5 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onSelected: widget.isReadOnly
                  ? null
                  : (_) {
                      if (value == false) return;
                      setState(() => onChanged(false));
                    },
            ),
          ],
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PAGE 1: Practices & Seeds (D1 – D9)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPracticesPage(ThemeData theme) {
    return Column(
      key: const ValueKey(0),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // D1. Experience in farming
        _card(
          title: 'D1. Farming Experience *',
          icon: Icons.history,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Experience in farming (Number of years) *', theme),
              TextFormField(
                controller: _farmingExperienceCtrl,
                readOnly: widget.isReadOnly,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration(theme, 'e.g. 15 years'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D2. Type of farming / cropping practices followed
        _card(
          title: 'D2. Cropping & Farming Practices',
          icon: Icons.grass,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'Type of farming / cropping practices followed (Select all that apply)',
                theme,
              ),
              const SizedBox(height: 6),
              Column(
                children: _kD2FarmingPractices.map((practice) {
                  final sel = _selectedFarmingPractices.contains(practice);
                  final desc = _kD2FarmingPracticeDescriptions[practice] ?? '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: widget.isReadOnly
                          ? null
                          : () {
                              FocusScope.of(context).unfocus();
                              setState(() {
                                if (sel) {
                                  _selectedFarmingPractices.remove(practice);
                                } else {
                                  _selectedFarmingPractices.add(practice);
                                }
                              });
                            },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: sel ? const Color(0xFFD8F3DC) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: sel
                                ? const Color(0xFF2D6A4F)
                                : Colors.grey.shade300,
                            width: sel ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                sel
                                    ? Icons.check_box_rounded
                                    : Icons.check_box_outline_blank_rounded,
                                size: 20,
                                color: sel
                                    ? const Color(0xFF1B4332)
                                    : Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    practice,
                                    style: GoogleFonts.manrope(
                                      fontSize: 13.5,
                                      fontWeight: sel
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: sel
                                          ? const Color(0xFF1B4332)
                                          : const Color(0xFF1E293B),
                                    ),
                                  ),
                                  if (desc.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      desc,
                                      style: GoogleFonts.manrope(
                                        fontSize: 11.5,
                                        color: Colors.grey.shade600,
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
                  );
                }).toList(),
              ),
              if (_selectedFarmingPractices.any(
                (p) => p.startsWith('Other'),
              )) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _farmingPracticesOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other farming practice',
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D3. Dominant Farming System
        _card(
          title: 'D3. Dominant Farming System',
          icon: Icons.hub_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'Dominant farming system of your household (Single-select)',
                theme,
              ),
              ..._kD3DominantFarmingSystems.map((sys) {
                final isSel = _dominantFarmingSystem == sys;
                return InkWell(
                  onTap: widget.isReadOnly
                      ? null
                      : () => setState(() => _dominantFarmingSystem = sys),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          isSel
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: isSel
                              ? AppTheme.primary
                              : Colors.grey.shade500,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            sys,
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: isSel
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSel ? AppTheme.primary : _neutralDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (_dominantFarmingSystem == 'Others (Specify)') ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _dominantFarmingSystemOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify dominant farming system',
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'D3(a). Why is this the dominant system? (Multi-select)',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _neutralDark,
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children:
                    [
                      'Main source of household income',
                      'Main source of household food',
                      'Largest share of household labour',
                      'Traditional/principal farming activity',
                      'Combination of the above',
                      'Others (Specify)',
                    ].map((reason) {
                      final sel = _d3aReasons.contains(reason);
                      return FilterChip(
                        label: Text(
                          reason,
                          style: GoogleFonts.manrope(
                            fontSize: 12.5,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                            color: sel ? AppTheme.primary : _neutralDark,
                          ),
                        ),
                        selected: sel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (v) => setState(() {
                                if (v) {
                                  _d3aReasons.add(reason);
                                } else {
                                  _d3aReasons.remove(reason);
                                }
                              }),
                      );
                    }).toList(),
              ),
              if (_d3aReasons.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _d3aReasonOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(theme, 'Specify other reason'),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D3b. Household Enterprise Profile
        _buildD3bEnterprisesCard(theme),

        const SizedBox(height: 14),

        // D4. Agricultural Seasons (Single-select)
        _card(
          title: 'D4. Agricultural Seasons',
          icon: Icons.calendar_month_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'Which agricultural seasons are followed by your household? (Single-select)',
                theme,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children:
                    [
                      'Kharif',
                      'Rabi',
                      'Zaid',
                      'Kharif-Rabi',
                      'Kharif-Fallow',
                      'Fallow-Rabi',
                      'Rabi-Zaid',
                      'Zaid-Kharif',
                      'All the three',
                    ].map((s) {
                      final sel = _d4AgriculturalSeasons == s;
                      return ChoiceChip(
                        label: Text(
                          s,
                          style: GoogleFonts.manrope(fontSize: 11.5),
                        ),
                        selected: sel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (v) => setState(
                                () => _d4AgriculturalSeasons = v ? s : null,
                              ),
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PAGE 2: Cropping Matrix (D5), Crop Inventory (D6) & Seed Management (D7–D10)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildCroppingMatrixPage(ThemeData theme) {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // D5. Crop Category Identification (A. Seasonal, B. Perennial, C. Forest/NTFP)
        _card(
          title: 'D5. Crop Category Identification',
          icon: Icons.table_chart_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select all crop categories applicable to the household. Only selected categories will open in D6.',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'A. Seasonal crops (Select separately for each season)',
                style: GoogleFonts.manrope(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              'Category',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          for (final s in const ['Kharif', 'Rabi', 'Zaid'])
                            Expanded(
                              flex: 2,
                              child: Center(
                                child: Text(
                                  s,
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ..._kD5SeasonalCategories.map((cat) {
                      final selectedSeasons =
                          _d5SeasonalSelection[cat] ?? <String>{};
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                cat,
                                style: GoogleFonts.manrope(fontSize: 12.5),
                              ),
                            ),
                            for (final s in const ['Kharif', 'Rabi', 'Zaid'])
                              Expanded(
                                flex: 2,
                                child: Center(
                                  child: Checkbox(
                                    value: selectedSeasons.contains(s),
                                    activeColor: AppTheme.primary,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    onChanged: widget.isReadOnly
                                        ? null
                                        : (val) {
                                            setState(() {
                                              final set = _d5SeasonalSelection
                                                  .putIfAbsent(
                                                    cat,
                                                    () => <String>{},
                                                  );
                                              if (val == true) {
                                                set.add(s);
                                              } else {
                                                set.remove(s);
                                                if (set.isEmpty) {
                                                  _d5SeasonalSelection.remove(
                                                    cat,
                                                  );
                                                }
                                              }
                                            });
                                          },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _agroYesNo(
                'B. Perennial crops / orchards — Does the household maintain any?',
                _d5HasPerennial,
                (v) => _d5HasPerennial = v,
              ),
              if (_d5HasPerennial == true) ...[
                const SizedBox(height: 8),
                _agroMultiChips(
                  'Select perennial / orchard categories:',
                  _kD5PerennialCategories,
                  _d5PerennialCategories,
                ),
              ],
              const SizedBox(height: 14),
              _agroYesNo(
                'C. Forest-based trees / NTFP — Does the household grow, manage or collect these resources?',
                _d5HasForestNtfp,
                (v) => _d5HasForestNtfp = v,
              ),
              if (_d5HasForestNtfp == true) ...[
                const SizedBox(height: 8),
                _agroMultiChips(
                  'Select forest-based / NTFP categories:',
                  _kD5ForestCategories,
                  _d5ForestCategories,
                ),
              ],
              if (_d10MatrixControllers.values.any(
                (m) => m.values.any((c) => c.text.trim().isNotEmpty),
              )) ...[
                const SizedBox(height: 12),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Legacy Season-Wise Crop Matrix (Draft Notes)',
                    style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  children: _kD10Categories.map((cat) {
                    final seasons = _d10MatrixControllers[cat]!;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat,
                            style: GoogleFonts.manrope(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: seasons['kharif'],
                                  readOnly: widget.isReadOnly,
                                  decoration: _inputDecoration(theme, 'Kharif'),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TextFormField(
                                  controller: seasons['rabi'],
                                  readOnly: widget.isReadOnly,
                                  decoration: _inputDecoration(theme, 'Rabi'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D6. Detailed Crop Inventory (Driven by D5 Selections)
        _card(
          title: 'D6. Detailed Crop Inventory',
          icon: Icons.format_list_bulleted_add,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Detailed inventory based on D5 selections:',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.info_outline,
                      size: 20,
                      color: AppTheme.primary,
                    ),
                    tooltip: 'Crop Category Guide',
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('D6. Crop & Category Guide'),
                          content: SizedBox(
                            width: double.maxFinite,
                            child: SingleChildScrollView(
                              child: Text(
                                'A. Seasonal crops – season-wise category selection\n'
                                '1. Cereals – Rice, Maize, Wheat, Barley, Oats.\n'
                                '2. Millets – Finger millet, Foxtail millet, Barnyard millet, Little millet, Kodo millet, Proso millet, Pearl millet, Sorghum.\n'
                                '3. Pulses – Green gram, Black gram, Cowpea, Chickpea, Pigeon pea, Rajma, Field pea, Soybean.\n'
                                '4. Oilseeds – Mustard, Rapeseed, Sesame, Groundnut, Sunflower, Linseed.\n'
                                '5. Vegetables – Potato, Tomato, Brinjal, Cabbage, Cauliflower, Beans, Chilli, Cucurbits, Leafy vegetables.\n'
                                '6. Fruits (seasonal) – Banana, Papaya, Pineapple, Watermelon, Muskmelon.\n'
                                '7. Spices and condiments – Ginger, Turmeric, Chilli, Garlic, Onion.\n'
                                '8. Flowers and ornamentals – Marigold, Rose, Chrysanthemum, Orchid.\n'
                                '9. Medicinal and aromatic plants – Lemongrass, Citronella and other cultivated medicinal herbs.\n'
                                '10. Fibre and commercial crops – Jute, Cotton, Sugarcane and other commercial crops.\n'
                                '11. Other seasonal crops – Other crops not covered above (specify).\n\n'
                                'B. Perennial crops / orchards / plantation crops\n'
                                '1. Citrus fruit orchards – Orange, Mandarin, Lemon, Lime.\n'
                                '2. Temperate fruit orchards – Apple, Pear, Peach, Plum, Kiwi.\n'
                                '3. Tropical and subtropical fruit orchards – Mango, Jackfruit, Guava, Avocado, Litchi, Banana, Papaya.\n'
                                '4. Plantation crops – Tea, Coffee, Rubber, Arecanut, Coconut.\n'
                                '5. Perennial spices – Large cardamom, Small cardamom, Black pepper, Vanilla.\n'
                                '6. Other perennial crops – Specify.\n\n'
                                'C. Forest-based trees and NTFP resources\n'
                                '1. Bamboo – locally available bamboo species.\n'
                                '2. Cane and rattan.\n'
                                '3. Timber and multipurpose trees.\n'
                                '4. Medicinal and aromatic forest plants.\n'
                                '5. Wild edible plants and fruits.\n'
                                '6. Forest products – resin, gums, fibres, leaves and other NTFPs.\n'
                                '7. Other forest-based resources – Specify.',
                                style: GoogleFonts.manrope(
                                  fontSize: 12.5,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Got it'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ..._buildD6Modules(theme),
              const SizedBox(height: 12),
              _buildD6SummaryCards(theme),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D7. Major Source of seeds used
        _card(
          title: 'D7. Seed Sources',
          icon: Icons.grain,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'What are the major sources of seeds used? (Select all that apply)',
                theme,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kD4SeedSources.map((source) {
                  final sel = _selectedSeedSources.contains(source);
                  return FilterChip(
                    label: Text(
                      source,
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                        color: sel
                            ? const Color(0xFF1B4332)
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    selected: sel,
                    selectedColor: const Color(0xFFD8F3DC),
                    backgroundColor: Colors.white,
                    checkmarkColor: const Color(0xFF1B4332),
                    side: BorderSide(
                      color: sel
                          ? const Color(0xFF2D6A4F)
                          : Colors.grey.shade300,
                      width: sel ? 1.5 : 1.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onSelected: widget.isReadOnly
                        ? null
                        : (val) {
                            setState(() {
                              if (val) {
                                _selectedSeedSources.add(source);
                              } else {
                                _selectedSeedSources.remove(source);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              if (_selectedSeedSources.contains('Others (Specify)')) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _seedSourceOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other seed source',
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D8. Frequency of seed replacement
        _card(
          title: 'D8. Seed Replacement Frequency',
          icon: Icons.published_with_changes,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'How frequently do you replace your seeds with new seeds? (Single-select)',
                theme,
              ),
              ..._kD5SeedReplacementFrequencies.map((freq) {
                final isSel = _seedReplacementFrequency == freq;
                return InkWell(
                  onTap: widget.isReadOnly
                      ? null
                      : () => setState(() => _seedReplacementFrequency = freq),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          isSel
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: isSel
                              ? AppTheme.primary
                              : Colors.grey.shade500,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            freq,
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: isSel
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSel ? AppTheme.primary : _neutralDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D9. Improved Varieties Used Earlier
        _card(
          title: 'D9. Improved Varieties',
          icon: Icons.verified_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'Have you used improved varieties of crops earlier?',
                theme,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildYesNoButton(
                      label: 'Yes',
                      icon: Icons.check_circle_rounded,
                      isSelected: _usedImprovedVarieties == true,
                      selectedColor: AppTheme.primary,
                      selectedBg: AppTheme.primary,
                      onTap: () {
                        if (_usedImprovedVarieties == true) return;
                        setState(() => _usedImprovedVarieties = true);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildYesNoButton(
                      label: 'No',
                      icon: Icons.cancel_rounded,
                      isSelected: _usedImprovedVarieties == false,
                      selectedColor: const Color(0xFF475569),
                      selectedBg: const Color(0xFF475569),
                      onTap: () {
                        if (_usedImprovedVarieties == false) return;
                        setState(() => _usedImprovedVarieties = false);
                      },
                    ),
                  ),
                ],
              ),
              if (_usedImprovedVarieties == true) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _improvedVarietyNamesCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Crop and improved variety names (optional)',
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // D10. Preferred Characteristics
        _card(
          title: 'D10. Variety Preferences',
          icon: Icons.tune,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                'What characteristics do you prefer while selecting crop varieties? (Select all that apply)',
                theme,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kD7VarietyCharacteristics.map((trait) {
                  final sel = _preferredVarietyCharacteristics.contains(trait);
                  return FilterChip(
                    label: Text(
                      trait,
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                        color: sel
                            ? const Color(0xFF1B4332)
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    selected: sel,
                    selectedColor: const Color(0xFFD8F3DC),
                    backgroundColor: Colors.white,
                    checkmarkColor: const Color(0xFF1B4332),
                    side: BorderSide(
                      color: sel
                          ? const Color(0xFF2D6A4F)
                          : Colors.grey.shade300,
                      width: sel ? 1.5 : 1.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onSelected: widget.isReadOnly
                        ? null
                        : (val) {
                            setState(() {
                              if (val) {
                                _preferredVarietyCharacteristics.add(trait);
                              } else {
                                _preferredVarietyCharacteristics.remove(trait);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              if (_preferredVarietyCharacteristics.contains(
                'Others (Specify)',
              )) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _varietyCharacteristicsOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other preferred trait',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  bool _isPerennialRecord(CropRecord c) =>
      c.category == 'Perennial fruit orchard' ||
      c.category == 'Fruit' ||
      c.category == 'Plantation crop' ||
      _kD5PerennialCategories.contains(c.category);

  bool _isForestRecord(CropRecord c) =>
      c.category.toLowerCase().contains('forest') ||
      c.category.toLowerCase().contains('ntfp');

  List<Widget> _buildD6Modules(ThemeData theme) {
    final seasonalIndices = <int>[];
    final perennialIndices = <int>[];
    final forestIndices = <int>[];

    for (int i = 0; i < _cropRecords.length; i++) {
      final c = _cropRecords[i];
      if (_isForestRecord(c)) {
        forestIndices.add(i);
      } else if (_isPerennialRecord(c)) {
        perennialIndices.add(i);
      } else {
        seasonalIndices.add(i);
      }
    }

    final showSeasonal =
        _d5SeasonalSelection.isNotEmpty ||
        seasonalIndices.any((i) => _cropRecords[i].cropName.isNotEmpty) ||
        (_d5HasPerennial != true && _d5HasForestNtfp != true);
    final showPerennial =
        _d5HasPerennial == true || perennialIndices.isNotEmpty;
    final showForest = _d5HasForestNtfp == true || forestIndices.isNotEmpty;

    Widget addButton(String label, CropRecord Function() createRecord) {
      if (widget.isReadOnly) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 12),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => setState(() => _cropRecords.add(createRecord())),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: Text(
              label,
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    final widgets = <Widget>[];

    if (showSeasonal) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'A. Seasonal crop details',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
        ),
      );
      if (_d5SeasonalSelection.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _d5SeasonalSelection.entries.map((e) {
                return Chip(
                  backgroundColor: const Color(0xFFD8F3DC),
                  label: Text(
                    '${e.key} (${e.value.join(', ')})',
                    style: GoogleFonts.manrope(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1B4332),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      }
      for (final idx in seasonalIndices) {
        widgets.add(_buildCropCard(idx, _cropRecords[idx], theme));
      }
      widgets.add(
        addButton('+ Add another crop', () {
          final seasons = _d5SeasonalSelection.values
              .expand((s) => s)
              .toSet()
              .toList();
          return CropRecord(
            cropName: '',
            category: 'Agriculture crop',
            seasons: seasons.isNotEmpty ? seasons : ['Kharif'],
            variety: 'Local',
            purposes: ['Both consumption and sale'],
          );
        }),
      );
    }

    if (showPerennial) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            'B. Perennial crops / orchards / plantation inventory',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.orange.shade800,
            ),
          ),
        ),
      );
      if (_d5PerennialCategories.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _d5PerennialCategories.map((c) {
                return Chip(
                  backgroundColor: Colors.orange.shade50,
                  label: Text(
                    c,
                    style: GoogleFonts.manrope(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      }
      for (final idx in perennialIndices) {
        widgets.add(_buildCropCard(idx, _cropRecords[idx], theme));
      }
      widgets.add(
        addButton('+ Add another perennial crop', () {
          return CropRecord(
            cropName: '',
            category: _d5PerennialCategories.isNotEmpty
                ? _d5PerennialCategories.first
                : 'Perennial fruit orchard',
            seasons: ['Perennial / Year-round'],
            variety: 'Local',
            purposes: ['Both consumption and sale'],
          );
        }),
      );
    }

    if (showForest) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            'C. Forest-based trees and NTFP inventory',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.brown.shade700,
            ),
          ),
        ),
      );
      if (_d5ForestCategories.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _d5ForestCategories.map((c) {
                return Chip(
                  backgroundColor: Colors.brown.shade50,
                  label: Text(
                    c,
                    style: GoogleFonts.manrope(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      }
      for (final idx in forestIndices) {
        widgets.add(_buildCropCard(idx, _cropRecords[idx], theme));
      }
      widgets.add(
        addButton('+ Add another forest resource', () {
          return CropRecord(
            cropName: '',
            category: 'NTFP',
            seasons: ['Perennial / Year-round'],
            variety: 'Local',
            purposes: ['Household consumption'],
          );
        }),
      );
    }

    return widgets;
  }

  Widget _buildD6SummaryCards(ThemeData theme) {
    final seasonal = _cropRecords
        .where(
          (c) =>
              c.category != 'Perennial fruit orchard' &&
              c.category != 'Fruit' &&
              c.category != 'Plantation crop' &&
              !c.category.toLowerCase().contains('forest') &&
              !c.category.toLowerCase().contains('ntfp'),
        )
        .toList();
    final perennial = _cropRecords
        .where(
          (c) =>
              c.category == 'Perennial fruit orchard' ||
              c.category == 'Fruit' ||
              c.category == 'Plantation crop',
        )
        .toList();
    final forest = _cropRecords
        .where(
          (c) =>
              c.category.toLowerCase().contains('forest') ||
              c.category.toLowerCase().contains('ntfp'),
        )
        .toList();

    Widget miniCard(String title, int count, double area, Color color) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withAlpha(20),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withAlpha(70)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$count crop(s)',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${area.toStringAsFixed(2)} ac',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    double sumArea(List<CropRecord> list) =>
        list.fold(0.0, (s, c) => s + (c.areaAcres ?? 0.0));

    String formatSeasonalLine(CropRecord c) {
      final name = c.cropName.isNotEmpty ? c.cropName : 'Unnamed';
      if (c.croppingPattern != 'Sole cropping' &&
          c.companionCropsList.isNotEmpty) {
        final ratio = (c.rowRatio != null && c.rowRatio!.isNotEmpty)
            ? ' (${c.rowRatio})'
            : '';
        return '$name + ${c.companionCropsList.join(' + ')}$ratio';
      }
      return name;
    }

    List<CropRecord> bySeason(String season) => seasonal.where((c) {
      if (c.cropName.isEmpty) return false;
      if (season == 'Summer/Zaid') {
        return c.seasons.contains('Zaid') || c.seasons.contains('Summer/Zaid');
      }
      return c.seasons.contains(season);
    }).toList();

    final hasSeasonal = seasonal.any((c) => c.cropName.isNotEmpty);
    final hasPerennial = perennial.any((c) => c.cropName.isNotEmpty);
    final hasForest = forest.any((c) => c.cropName.isNotEmpty);

    Widget bulletItem(String text) {
      return Padding(
        padding: const EdgeInsets.only(left: 6, top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '•  ',
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _neutralDark,
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.manrope(fontSize: 13, color: _neutralDark),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            miniCard(
              'Seasonal',
              seasonal.length,
              sumArea(seasonal),
              const Color(0xFF2D6A4F),
            ),
            const SizedBox(width: 8),
            miniCard(
              'Perennial',
              perennial.length,
              sumArea(perennial),
              Colors.orange.shade800,
            ),
            const SizedBox(width: 8),
            miniCard(
              'Forest / NTFP',
              forest.length,
              sumArea(forest),
              Colors.brown.shade700,
            ),
          ],
        ),
        if (_cropRecords.any((c) => c.cropName.isNotEmpty)) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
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
                    Expanded(
                      child: Text(
                        'Household crop inventory summary',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _neutralDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD8F3DC),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Auto-generated',
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1B4332),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (hasSeasonal) ...[
                  Text(
                    '1. Seasonal crops',
                    style: GoogleFonts.manrope(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _neutralDark,
                    ),
                  ),
                  for (final s in const ['Kharif', 'Rabi', 'Summer/Zaid'])
                    if (bySeason(s).isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        s,
                        style: GoogleFonts.manrope(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bySeason(s).map(formatSeasonalLine).join(', '),
                        style: GoogleFonts.manrope(
                          fontSize: 13.5,
                          color: _neutralDark,
                        ),
                      ),
                    ],
                  if (hasPerennial || hasForest)
                    Divider(height: 24, color: Colors.grey.shade200),
                ],
                if (hasPerennial) ...[
                  Text(
                    '2. Perennial crops',
                    style: GoogleFonts.manrope(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _neutralDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...perennial.where((c) => c.cropName.isNotEmpty).map((c) {
                    final trees = c.totalTrees != null
                        ? ' – ${c.totalTrees} trees${c.bearingTrees != null ? ' (${c.bearingTrees} bearing)' : ''}'
                        : (c.areaAcres != null
                              ? ' – ${c.areaAcres!.toStringAsFixed(2)} ${c.areaUnit}'
                              : '');
                    return bulletItem('${c.cropName}$trees');
                  }),
                  if (hasForest)
                    Divider(height: 24, color: Colors.grey.shade200),
                ],
                if (hasForest) ...[
                  Text(
                    '3. Forest-based trees / NTFP',
                    style: GoogleFonts.manrope(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _neutralDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...forest.where((c) => c.cropName.isNotEmpty).map((c) {
                    final status =
                        (c.forestStatus != null && c.forestStatus!.isNotEmpty)
                        ? ' – ${c.forestStatus}'
                        : '';
                    return bulletItem('${c.cropName}$status');
                  }),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── Crop Record Item Card ──────────────────────────────────────────────────
  Widget _buildCropCard(int index, CropRecord crop, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Crop # and delete button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Crop #${index + 1}',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    crop.cropName.isNotEmpty
                        ? crop.cropName
                        : 'New Crop Record',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _neutralDark,
                    ),
                  ),
                ],
              ),
              if (!widget.isReadOnly && _cropRecords.length > 1)
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    color: Colors.red.shade600,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _cropRecords.removeAt(index);
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Category metadata
          Builder(
            builder: (context) {
              final isPerennial = _isPerennialRecord(crop);
              final categoryOptions = isPerennial
                  ? (_d5PerennialCategories.isNotEmpty
                        ? _d5PerennialCategories.toList()
                        : List<String>.from(_kD5PerennialCategories))
                  : _kCropCategories;
              if (!categoryOptions.contains(crop.category) &&
                  crop.category.isNotEmpty) {
                categoryOptions.insert(0, crop.category);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Crop Category', theme),
                  if (isPerennial)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Display only categories selected in D5.',
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: categoryOptions.contains(crop.category)
                        ? crop.category
                        : categoryOptions.first,
                    decoration: _inputDecoration(theme, 'Select Category'),
                    items: categoryOptions
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              c,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(fontSize: 13),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: widget.isReadOnly
                        ? null
                        : (val) => setState(
                            () => crop.category = val ?? crop.category,
                          ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 10),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Season(s) grown in:', theme),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _kSeasons.map((s) {
                  final isSel = crop.seasons.contains(s);
                  return FilterChip(
                    label: Text(
                      s,
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                        color: isSel
                            ? const Color(0xFF1B4332)
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    selected: isSel,
                    selectedColor: const Color(0xFFD8F3DC),
                    backgroundColor: Colors.white,
                    checkmarkColor: const Color(0xFF1B4332),
                    side: BorderSide(
                      color: isSel
                          ? const Color(0xFF2D6A4F)
                          : Colors.grey.shade300,
                      width: isSel ? 1.5 : 1.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onSelected: widget.isReadOnly
                        ? null
                        : (val) {
                            setState(() {
                              if (val) {
                                crop.seasons.add(s);
                              } else if (crop.seasons.length > 1) {
                                crop.seasons.remove(s);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 1. Crop Name (Crop master dropdown + text entry)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('1. Crop Name *', theme),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _kD6CropMasterOptions.contains(crop.cropName)
                    ? crop.cropName
                    : (crop.cropName.isNotEmpty ? 'Others (Specify)' : null),
                decoration: _inputDecoration(theme, 'Select crop from master'),
                items: _kD6CropMasterOptions
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(
                          c,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: widget.isReadOnly
                    ? null
                    : (val) {
                        setState(() {
                          if (val == 'Others (Specify)') {
                            if (_kD6CropMasterOptions.contains(crop.cropName)) {
                              crop.cropName = '';
                            }
                          } else {
                            crop.cropName = val ?? '';
                          }
                        });
                      },
              ),
              if (!_kD6CropMasterOptions.contains(crop.cropName) ||
                  crop.cropName == 'Others (Specify)') ...[
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: crop.cropName == 'Others (Specify)'
                      ? ''
                      : crop.cropName,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Enter crop name (e.g. Rice / Paddy)',
                  ),
                  onChanged: (val) =>
                      setState(() => crop.cropName = val.trim()),
                ),
              ],
            ],
          ),

          const SizedBox(height: 12),

          // 2. Local Name & 3. Variety / cultivar used
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(
                      _isPerennialRecord(crop)
                          ? '2. Local name / Variety'
                          : '2. Local Name',
                      theme,
                    ),
                    TextFormField(
                      initialValue: crop.localName ?? '',
                      readOnly: widget.isReadOnly,
                      decoration: _inputDecoration(
                        theme,
                        'Local / dialect name',
                      ),
                      onChanged: (val) => crop.localName = val.trim(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('3. Variety / Cultivar Used', theme),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _kVarieties.contains(crop.variety)
                          ? crop.variety
                          : _kVarieties.first,
                      decoration: _inputDecoration(theme, 'Select Variety'),
                      items: _kVarieties
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(
                                v,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(fontSize: 13),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: widget.isReadOnly
                          ? null
                          : (val) => setState(
                              () => crop.variety = val ?? crop.variety,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (crop.variety == 'Others (Specify)') ...[
            const SizedBox(height: 8),
            TextFormField(
              initialValue: crop.varietyOther ?? '',
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(
                theme,
                'Specify variety / cultivar name',
              ),
              onChanged: (val) => crop.varietyOther = val.trim(),
            ),
          ],

          const SizedBox(height: 12),

          // 4. Cropping Pattern & 5. Companion Crops (Conditional)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('4. Cropping Pattern', theme),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue:
                    const [
                      'Sole cropping',
                      'Mixed cropping',
                      'Intercropping',
                    ].contains(crop.croppingPattern)
                    ? crop.croppingPattern
                    : 'Sole cropping',
                decoration: _inputDecoration(theme, 'Cropping Pattern'),
                items: const [
                  DropdownMenuItem(
                    value: 'Sole cropping',
                    child: Text('Sole cropping'),
                  ),
                  DropdownMenuItem(
                    value: 'Mixed cropping',
                    child: Text('Mixed cropping'),
                  ),
                  DropdownMenuItem(
                    value: 'Intercropping',
                    child: Text('Intercropping'),
                  ),
                ],
                onChanged: widget.isReadOnly
                    ? null
                    : (val) => setState(
                        () => crop.croppingPattern = val ?? 'Sole cropping',
                      ),
              ),
            ],
          ),
          if (crop.croppingPattern != 'Sole cropping') ...[
            const SizedBox(height: 10),
            _label(
              '5. With which other crops is it grown? (All 5 D5 categories allowed)',
              theme,
            ),
            if (crop.companionCropsList.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(crop.companionCropsList.length, (cIdx) {
                  return Chip(
                    label: Text(
                      crop.companionCropsList[cIdx],
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onDeleted: widget.isReadOnly
                        ? null
                        : () => setState(() {
                            crop.companionCropsList.removeAt(cIdx);
                            crop.companionCrops = crop.companionCropsList.join(
                              ', ',
                            );
                          }),
                  );
                }),
              ),
              const SizedBox(height: 6),
            ],
            if (!widget.isReadOnly)
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: null,
                      decoration: _inputDecoration(
                        theme,
                        'Pick companion crop to add',
                      ),
                      items: _kD6CropMasterOptions
                          .where((c) => c != 'Others (Specify)')
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                c,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(fontSize: 12.5),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null &&
                            !crop.companionCropsList.contains(val)) {
                          setState(() {
                            crop.companionCropsList.add(val);
                            crop.companionCrops = crop.companionCropsList.join(
                              ', ',
                            );
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ctrl = TextEditingController();
                      final custom = await showDialog<String>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Add Companion Crop'),
                          content: TextField(
                            controller: ctrl,
                            decoration: const InputDecoration(
                              hintText: 'Enter crop name (any D5 category)',
                            ),
                            autofocus: true,
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, ctrl.text.trim()),
                              child: const Text('Add'),
                            ),
                          ],
                        ),
                      );
                      ctrl.dispose();
                      if (custom != null &&
                          custom.isNotEmpty &&
                          !crop.companionCropsList.contains(custom)) {
                        setState(() {
                          crop.companionCropsList.add(custom);
                          crop.companionCrops = crop.companionCropsList.join(
                            ', ',
                          );
                        });
                      }
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Custom'),
                  ),
                ],
              ),
          ],
          if (crop.croppingPattern == 'Intercropping') ...[
            const SizedBox(height: 8),
            TextFormField(
              initialValue: crop.rowRatio,
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(
                theme,
                'Row arrangement / crop ratio (optional, e.g. 2:1 or 4:2)',
              ),
              onChanged: (val) => crop.rowRatio = val.trim(),
            ),
          ],
          if (crop.croppingPattern == 'Multi-tier cropping') ...[
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Canopy Layer (Multi-tier)', theme),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: crop.canopyLayer,
                  decoration: _inputDecoration(theme, 'Select Layer'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Upper canopy',
                      child: Text('Upper canopy'),
                    ),
                    DropdownMenuItem(
                      value: 'Middle tier',
                      child: Text('Middle tier'),
                    ),
                    DropdownMenuItem(
                      value: 'Lower / Ground cover',
                      child: Text('Lower / Ground cover'),
                    ),
                    DropdownMenuItem(
                      value: 'Single tier',
                      child: Text('Single tier'),
                    ),
                  ],
                  onChanged: widget.isReadOnly
                      ? null
                      : (val) => setState(() => crop.canopyLayer = val),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          // 6. Area cultivated (Numeric + unit)
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(
                      _isPerennialRecord(crop)
                          ? '6. Area maintained'
                          : '6. Area Cultivated',
                      theme,
                    ),
                    TextFormField(
                      initialValue: crop.areaAcres?.toString(),
                      readOnly: widget.isReadOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      decoration: _inputDecoration(theme, 'e.g. 1.5'),
                      onChanged: (val) =>
                          crop.areaAcres = double.tryParse(val.trim()),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Unit', theme),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _kAreaUnits.contains(crop.areaUnit)
                          ? crop.areaUnit
                          : _kAreaUnits.first,
                      decoration: _inputDecoration(theme, 'Unit'),
                      items: _kAreaUnits
                          .map(
                            (u) => DropdownMenuItem(
                              value: u,
                              child: Text(
                                u,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(fontSize: 13),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: widget.isReadOnly
                          ? null
                          : (val) => setState(
                              () => crop.areaUnit = val ?? crop.areaUnit,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 7. Production / Yield (Numeric + unit)
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('7. Production / Yield', theme),
                    TextFormField(
                      initialValue: crop.productionYield?.toString(),
                      readOnly: widget.isReadOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      decoration: _inputDecoration(theme, 'e.g. 25'),
                      onChanged: (val) =>
                          crop.productionYield = double.tryParse(val.trim()),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Unit', theme),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _kYieldUnits.contains(crop.yieldUnit)
                          ? crop.yieldUnit
                          : _kYieldUnits.first,
                      decoration: _inputDecoration(theme, 'Unit'),
                      items: _kYieldUnits
                          .map(
                            (u) => DropdownMenuItem(
                              value: u,
                              child: Text(
                                u,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(fontSize: 13),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: widget.isReadOnly
                          ? null
                          : (val) => setState(
                              () => crop.yieldUnit = val ?? crop.yieldUnit,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Consumed vs Sold
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Quantity Consumed (${crop.yieldUnit})', theme),
                    TextFormField(
                      initialValue: crop.quantityConsumed?.toString(),
                      readOnly: widget.isReadOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      decoration: _inputDecoration(theme, 'e.g. 10'),
                      onChanged: (val) =>
                          crop.quantityConsumed = double.tryParse(val.trim()),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Quantity Sold (${crop.yieldUnit})', theme),
                    TextFormField(
                      initialValue: crop.quantitySold?.toString(),
                      readOnly: widget.isReadOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      decoration: _inputDecoration(theme, 'e.g. 15'),
                      onChanged: (val) => setState(
                        () => crop.quantitySold = double.tryParse(val.trim()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Average Selling Price (Conditional on Sold > 0)
          if ((crop.quantitySold ?? 0) > 0) ...[
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(
                  'Average Selling Price (₹ per ${crop.yieldUnit}) *',
                  theme,
                ),
                TextFormField(
                  initialValue: crop.averageSellingPrice?.toString(),
                  readOnly: widget.isReadOnly,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  decoration: _inputDecoration(theme, 'e.g. 2200'),
                  onChanged: (val) =>
                      crop.averageSellingPrice = double.tryParse(val.trim()),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          // 8. Purpose of Cultivation
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(
                '8. Purpose of Cultivation (Select all that apply):',
                theme,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _kCultivationPurposes.map((p) {
                  final isSel = crop.purposes.contains(p);
                  return FilterChip(
                    label: Text(
                      p,
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                        color: isSel
                            ? const Color(0xFF1B4332)
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    selected: isSel,
                    selectedColor: const Color(0xFFD8F3DC),
                    backgroundColor: Colors.white,
                    checkmarkColor: const Color(0xFF1B4332),
                    side: BorderSide(
                      color: isSel
                          ? const Color(0xFF2D6A4F)
                          : Colors.grey.shade300,
                      width: isSel ? 1.5 : 1.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onSelected: widget.isReadOnly
                        ? null
                        : (val) {
                            setState(() {
                              if (val) {
                                crop.purposes.add(p);
                              } else if (crop.purposes.length > 1) {
                                crop.purposes.remove(p);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              if (crop.purposes.any(
                (p) => p.trim() == 'Other' || p.startsWith('Other'),
              )) ...[
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: crop.purposeOther,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(theme, 'Specify other purpose'),
                  onChanged: (val) => crop.purposeOther = val.trim(),
                ),
              ],
            ],
          ),

          // ── D6: Perennial crop inventory ───────────────────────────────
          if (_isPerennialRecord(crop)) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FDF9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFB7E4C7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'D6. Perennial crop inventory',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1B4332),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Display only categories selected in D5.',
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Total number of trees', theme),
                            TextFormField(
                              initialValue: crop.totalTrees?.toString(),
                              readOnly: widget.isReadOnly,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _inputDecoration(theme, 'Total'),
                              onChanged: (val) {
                                final total = int.tryParse(val.trim());
                                setState(() {
                                  crop.totalTrees = total;
                                  if (total != null &&
                                      crop.bearingTrees != null) {
                                    crop.nonBearingTrees =
                                        (total - crop.bearingTrees!).clamp(
                                          0,
                                          total,
                                        );
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Bearing / fruiting trees', theme),
                            TextFormField(
                              initialValue: crop.bearingTrees?.toString(),
                              readOnly: widget.isReadOnly,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _inputDecoration(theme, 'Bearing'),
                              onChanged: (val) {
                                final bearing = int.tryParse(val.trim());
                                setState(() {
                                  crop.bearingTrees = bearing;
                                  if (crop.totalTrees != null &&
                                      bearing != null) {
                                    crop.nonBearingTrees =
                                        (crop.totalTrees! - bearing).clamp(
                                          0,
                                          crop.totalTrees!,
                                        );
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Non-bearing / non-fruiting trees', theme),
                            TextFormField(
                              key: ValueKey(
                                'non_bearing_${crop.id}_${crop.totalTrees}_${crop.bearingTrees}',
                              ),
                              initialValue: crop.nonBearingTrees?.toString(),
                              readOnly: widget.isReadOnly,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _inputDecoration(
                                theme,
                                'Non-bearing',
                              ),
                              onChanged: (val) => crop.nonBearingTrees =
                                  int.tryParse(val.trim()),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tree Age-Wise Distribution (Number of trees):',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF2D6A4F),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: crop.treesUnder3Yr?.toString(),
                          readOnly: widget.isReadOnly,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(theme, '<3 yr'),
                          onChanged: (v) =>
                              crop.treesUnder3Yr = int.tryParse(v.trim()),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextFormField(
                          initialValue: crop.trees3to5Yr?.toString(),
                          readOnly: widget.isReadOnly,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(theme, '3–5 yr'),
                          onChanged: (v) =>
                              crop.trees3to5Yr = int.tryParse(v.trim()),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextFormField(
                          initialValue: crop.trees6to10Yr?.toString(),
                          readOnly: widget.isReadOnly,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(theme, '6–10 yr'),
                          onChanged: (v) =>
                              crop.trees6to10Yr = int.tryParse(v.trim()),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextFormField(
                          initialValue: crop.trees11to20Yr?.toString(),
                          readOnly: widget.isReadOnly,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(theme, '11–20 yr'),
                          onChanged: (v) =>
                              crop.trees11to20Yr = int.tryParse(v.trim()),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextFormField(
                          initialValue: crop.treesAbove20Yr?.toString(),
                          readOnly: widget.isReadOnly,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(theme, '>20 yr'),
                          onChanged: (v) =>
                              crop.treesAbove20Yr = int.tryParse(v.trim()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue:
                              const [
                                'Good',
                                'Moderate',
                                'Poor',
                              ].contains(crop.orchardCondition)
                              ? crop.orchardCondition
                              : (crop.orchardCondition == 'Average'
                                    ? 'Moderate'
                                    : (crop.orchardCondition == 'Poor / Senile'
                                          ? 'Poor'
                                          : null)),
                          decoration: _inputDecoration(
                            theme,
                            'Orchard Condition',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Good',
                              child: Text('Good'),
                            ),
                            DropdownMenuItem(
                              value: 'Moderate',
                              child: Text('Moderate'),
                            ),
                            DropdownMenuItem(
                              value: 'Poor',
                              child: Text('Poor'),
                            ),
                          ],
                          onChanged: widget.isReadOnly
                              ? null
                              : (v) =>
                                    setState(() => crop.orchardCondition = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            Checkbox(
                              value: crop.rejuvenationNeeded ?? false,
                              onChanged: widget.isReadOnly
                                  ? null
                                  : (v) => setState(
                                      () => crop.rejuvenationNeeded = v,
                                    ),
                            ),
                            Expanded(
                              child: Text(
                                'Rejuvenation needed?',
                                style: GoogleFonts.manrope(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // ── D6: Forest / NTFP Details ──────────────────────────────────
          if (crop.category == 'NTFP' ||
              crop.category == 'Medicinal and aromatic plant') ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Forest & NTFP Details (D6)',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF166534),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue:
                              const [
                                'Naturally occurring and collected',
                                'Naturally occurring and managed',
                                'Planted / cultivated by household',
                                'Collected from community forest',
                                'Other source',
                              ].contains(crop.forestStatus)
                              ? crop.forestStatus
                              : null,
                          decoration: _inputDecoration(
                            theme,
                            'Source / status',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Naturally occurring and collected',
                              child: Text(
                                'Naturally occurring and collected',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Naturally occurring and managed',
                              child: Text(
                                'Naturally occurring and managed',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Planted / cultivated by household',
                              child: Text(
                                'Planted / cultivated by household',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Collected from community forest',
                              child: Text(
                                'Collected from community forest',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'Other source',
                              child: Text('Other source'),
                            ),
                          ],
                          onChanged: widget.isReadOnly
                              ? null
                              : (v) => setState(() => crop.forestStatus = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue:
                              const [
                                'Seasonal',
                                'Monthly',
                                'Occasional',
                                'Annual',
                              ].contains(crop.collectionFrequency)
                              ? crop.collectionFrequency
                              : null,
                          decoration: _inputDecoration(
                            theme,
                            'Frequency of collection',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Seasonal',
                              child: Text('Seasonal'),
                            ),
                            DropdownMenuItem(
                              value: 'Monthly',
                              child: Text('Monthly'),
                            ),
                            DropdownMenuItem(
                              value: 'Occasional',
                              child: Text('Occasional'),
                            ),
                            DropdownMenuItem(
                              value: 'Annual',
                              child: Text('Annual'),
                            ),
                          ],
                          onChanged: widget.isReadOnly
                              ? null
                              : (v) => setState(
                                  () => crop.collectionFrequency = v,
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Reusable Helpers ───────────────────────────────────────────────────────
  Widget _card({
    required String title,
    required IconData icon,
    required ThemeData theme,
    required Widget child,
  }) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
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
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _label(String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.manrope(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _neutralDark,
        ),
      ),
    );
  }

  Widget _buildYesNoButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color selectedColor,
    required Color selectedBg,
    required VoidCallback onTap,
  }) {
    final effectiveBg = isSelected ? selectedColor : Colors.white;
    final effectiveFg = isSelected ? Colors.white : const Color(0xFF1E293B);
    final effectiveBorder = isSelected ? selectedColor : Colors.grey.shade300;
    final effectiveIconColor = isSelected ? Colors.white : Colors.grey.shade700;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.isReadOnly ? null : onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: effectiveBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: effectiveBorder,
              width: isSelected ? 1.8 : 1.2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: selectedColor.withValues(alpha: 0.32),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: effectiveIconColor),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: effectiveFg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(ThemeData theme, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.manrope(fontSize: 13, color: Colors.grey.shade400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );
  }
}
