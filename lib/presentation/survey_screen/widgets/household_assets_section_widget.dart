import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/indian_currency_formatter.dart';
import '../../../services/local_database_service.dart';
import '../../../theme/app_theme.dart';

const Color _neutralDark = Color(0xFF1E293B);

// ─────────────────────────────────────────────────────────────────────────────
// Response Keys used in survey responses map
// ─────────────────────────────────────────────────────────────────────────────
const String kSectionCLandWaterKey = 'C-LAND-WATER';
const String kSectionCAssetsKey = 'C-ASSETS';

// ─────────────────────────────────────────────────────────────────────────────
// Asset Item Model
// ─────────────────────────────────────────────────────────────────────────────
class AssetItem {
  String id;
  String name;
  String category; // 'Agricultural' or 'Household'
  bool isCustom;
  String
  status; // 'Owned', 'Hired / Rented', 'Both owned and hired', 'Not available'
  int? quantityOwned;
  int? quantityHired;
  double? hiringCharge;
  String hiringRateUnit; // 'Per hour', 'Per day'
  String hiringSource;
  String hiringSourceOther;

  AssetItem({
    required this.id,
    required this.name,
    required this.category,
    this.isCustom = false,
    this.status = 'Not available',
    this.quantityOwned,
    this.quantityHired,
    this.hiringCharge,
    this.hiringRateUnit = 'Per day',
    this.hiringSource = 'Private agency or individual',
    this.hiringSourceOther = '',
  });

  bool get isOwned => status == 'Owned' || status == 'Both owned and hired';
  bool get isHired =>
      status == 'Hired / Rented' || status == 'Both owned and hired';
  bool get isNotAvailable => status == 'Not available';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'isCustom': isCustom,
    'status': status,
    'quantityOwned': quantityOwned,
    'quantityHired': quantityHired,
    'hiringCharge': hiringCharge,
    'hiringRateUnit': hiringRateUnit,
    'hiringSource': hiringSource,
    'hiringSourceOther': hiringSourceOther,
  };

  factory AssetItem.fromJson(Map<String, dynamic> json) => AssetItem(
    id: json['id'] as String? ?? const Uuid().v4(),
    name: json['name'] as String? ?? '',
    category: json['category'] as String? ?? 'Agricultural',
    isCustom: json['isCustom'] as bool? ?? false,
    status: json['status'] as String? ?? 'Not available',
    quantityOwned: json['quantityOwned'] as int?,
    quantityHired: json['quantityHired'] as int?,
    hiringCharge: (json['hiringCharge'] != null)
        ? double.tryParse(json['hiringCharge'].toString())
        : null,
    hiringRateUnit: json['hiringRateUnit'] as String? ?? 'Per day',
    hiringSource:
        json['hiringSource'] as String? ?? 'Private agency or individual',
    hiringSourceOther: json['hiringSourceOther'] as String? ?? '',
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Default List Constants
// ─────────────────────────────────────────────────────────────────────────────
final List<Map<String, String>> _kDefaultAssets = [
  {'name': 'Tractor with implements', 'category': 'Agricultural'},
  {'name': 'Power tiller', 'category': 'Agricultural'},
  {'name': 'Power weeder', 'category': 'Agricultural'},
  {'name': 'Sprayer / Power sprayer', 'category': 'Agricultural'},
  {'name': 'Reaper / Harvester', 'category': 'Agricultural'},
  {'name': 'Rice / Dal mill', 'category': 'Agricultural'},
  {'name': 'Pump set / Water pump', 'category': 'Agricultural'},
  {'name': 'Chaff cutter / Feed grinder', 'category': 'Agricultural'},
  {'name': 'Mobile phone / Smartphone', 'category': 'Household'},
  {'name': 'Television', 'category': 'Household'},
  {'name': 'Refrigerator / Washing machine', 'category': 'Household'},
  {'name': 'Computer / Laptop', 'category': 'Household'},
  {'name': 'Two-wheeler', 'category': 'Household'},
  {'name': 'Car / Pickup vehicle', 'category': 'Household'},
  {'name': 'Generator / Solar power system', 'category': 'Household'},
  {'name': 'Other household assets', 'category': 'Household'},
];

const List<String> _kFallowReasons = [
  'Water shortage',
  'Labour shortage',
  'Difficult terrain',
  'Wildlife damage',
  'Landslide or erosion',
  'Soil degradation',
  'Low profitability',
  'Distance from house',
  'Lack of capital',
  'Lack of seed/input',
  'Migration',
  'Land dispute/documentation',
  'Others (Specify)',
];

const List<String> _kTerrainTypes = [
  'Plain / valley',
  'Foothill / sloping / Undulating',
  'Terrace',
  'Wetland',
  'Upland / Jhum Area',
  'Homestead',
  'Other',
];

const List<String> _kIrrigationSources = [
  'Rainfed',
  'Bamboo-piped gravity-fed',
  'Spring and small stream',
  'Jalkund or farm pond',
  'Tube well / borewell',
  'Others (Specify)',
];

const List<String> _kWaterAvailabilityOptions = ['Year-round', 'Seasonal'];

const List<String> _kWaterConstraints = [
  'Low discharge or Runoff Loss',
  'Seasonal drying',
  'Source is distant',
  'Others (Specify)',
];

const List<String> _kHiringSourcesAsset = [
  'Government institution',
  'Custom Hiring Centre',
  'FPO or Cooperative',
  'Private agency or individual',
  'Neighbour or farmer',
  'Others (Specify)',
];

// ─────────────────────────────────────────────────────────────────────────────
// Main Section C Widget
// ─────────────────────────────────────────────────────────────────────────────
class HouseholdAssetsSectionWidget extends StatefulWidget {
  final String householdId;
  final String? surveyId;
  final Map<String, dynamic> initialAnswers;
  final bool isReadOnly;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;
  final ValueChanged<int>? onPageChanged;
  final int initialPage;

  const HouseholdAssetsSectionWidget({
    super.key,
    required this.householdId,
    this.surveyId,
    required this.initialAnswers,
    this.isReadOnly = false,
    this.onDataChanged,
    this.onPageChanged,
    this.initialPage = 0,
  });

  @override
  State<HouseholdAssetsSectionWidget> createState() =>
      HouseholdAssetsSectionWidgetState();
}

class HouseholdAssetsSectionWidgetState
    extends State<HouseholdAssetsSectionWidget> {
  int _currentPage = 0;

  int get currentPage => _currentPage;

  // ── Page 1: Land Controllers & State ──────────────────────────────────────
  bool? _hasLand; // C1: Yes / No
  final _totalLandOwnedCtrl = TextEditingController(); // C2
  final _cultivatedLandCtrl = TextEditingController(); // C3
  final _fallowLandCtrl = TextEditingController(); // C4
  final Set<String> _selectedFallowReasons = {}; // C5
  final _fallowReasonOtherCtrl = TextEditingController();
  final _leasedOutAreaCtrl = TextEditingController(); // C6 area
  final _leasedOutReceiptCtrl = TextEditingController(); // C6 receipt ₹

  // C6b: Land tenure origin
  bool _tenurePurchase = false;
  final _tenurePurchaseAreaCtrl = TextEditingController();
  bool _tenureInherited = false;
  final _tenureInheritedAreaCtrl = TextEditingController();
  bool _tenureCustomary = false;
  final _tenureCustomaryAreaCtrl = TextEditingController();

  final _leasedInAreaCtrl = TextEditingController(); // C7 area
  final _leasedInPaymentCtrl = TextEditingController(); // C7 payment ₹

  // C10: Terrain-wise areas
  final Map<String, TextEditingController> _terrainControllers = {};
  final _terrainOtherNameCtrl = TextEditingController();
  final _terrainOtherAreaCtrl = TextEditingController();

  // ── Page 2: Water Controllers & State ─────────────────────────────────────
  final Set<String> _selectedIrrigationSources = {}; // C11
  final _irrigationOtherCtrl = TextEditingController();
  String? _waterAvailability; // C12
  final Set<String> _selectedWaterConstraints = {}; // C13
  final _waterConstraintOtherCtrl = TextEditingController();

  // ── Page 3: Assets State ──────────────────────────────────────────────────
  final List<AssetItem> _assets = [];

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, 2);
    _initTerrainControllers();
    _loadInitialData();
  }

  void _initTerrainControllers() {
    for (final t in _kTerrainTypes) {
      if (t != 'Other') {
        _terrainControllers[t] = TextEditingController();
      }
    }
  }

  void _loadInitialData() {
    // 1. Load Land & Water from initialAnswers['C-LAND-WATER'] or individual keys
    final landWaterData =
        widget.initialAnswers[kSectionCLandWaterKey] as Map<String, dynamic>? ??
        {};

    final c1Val =
        landWaterData['C1_land_availability'] ??
        widget.initialAnswers['C1_land_availability'];
    if (c1Val != null) {
      _hasLand = c1Val == true || c1Val == 'Yes' || c1Val == 'true';
    }

    _totalLandOwnedCtrl.text =
        (landWaterData['C2_total_land_owned'] ??
                widget.initialAnswers['C2_total_land_owned'] ??
                '')
            .toString();
    _cultivatedLandCtrl.text =
        (landWaterData['C3_cultivated_land'] ??
                widget.initialAnswers['C3_cultivated_land'] ??
                '')
            .toString();
    _fallowLandCtrl.text =
        (landWaterData['C4_fallow_land'] ??
                widget.initialAnswers['C4_fallow_land'] ??
                '')
            .toString();

    final fallowReasons =
        (landWaterData['C5_fallow_reasons'] ??
        widget.initialAnswers['C5_fallow_reasons']);
    if (fallowReasons is List) {
      _selectedFallowReasons.addAll(
        fallowReasons.map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _fallowReasonOtherCtrl.text =
        (landWaterData['C5_fallow_other'] ??
                widget.initialAnswers['C5_fallow_other'] ??
                '')
            .toString();

    _leasedOutAreaCtrl.text =
        (landWaterData['C6_leased_out_area'] ??
                widget.initialAnswers['C6_leased_out_area'] ??
                '')
            .toString();
    _leasedOutReceiptCtrl.text = formatIndianCommas(
      (landWaterData['C6_leased_out_receipt'] ??
              widget.initialAnswers['C6_leased_out_receipt'] ??
              '')
          .toString(),
    );

    final tenureData =
        landWaterData['C6_tenure_origin'] as Map<String, dynamic>?;
    if (tenureData != null) {
      _tenurePurchase = tenureData['purchase'] == true;
      _tenurePurchaseAreaCtrl.text = (tenureData['purchase_area'] ?? '')
          .toString();
      _tenureInherited = tenureData['inherited'] == true;
      _tenureInheritedAreaCtrl.text = (tenureData['inherited_area'] ?? '')
          .toString();
      _tenureCustomary = tenureData['customary'] == true;
      _tenureCustomaryAreaCtrl.text = (tenureData['customary_area'] ?? '')
          .toString();
    }

    _leasedInAreaCtrl.text =
        (landWaterData['C7_leased_in_area'] ??
                widget.initialAnswers['C7_leased_in_area'] ??
                '')
            .toString();
    _leasedInPaymentCtrl.text = formatIndianCommas(
      (landWaterData['C7_leased_in_payment'] ??
              widget.initialAnswers['C7_leased_in_payment'] ??
              '')
          .toString(),
    );

    final terrainData =
        landWaterData['C10_terrain_breakdown'] as Map<String, dynamic>?;
    if (terrainData != null) {
      terrainData.forEach((k, v) {
        if (_terrainControllers.containsKey(k)) {
          _terrainControllers[k]!.text = v.toString();
        } else if (k == 'Other') {
          _terrainOtherAreaCtrl.text = v.toString();
        }
      });
      _terrainOtherNameCtrl.text = (terrainData['Other_specify'] ?? '')
          .toString();
    }

    // Water data
    final irriSources =
        (landWaterData['C11_irrigation_sources'] ??
        widget.initialAnswers['C11_irrigation_sources']);
    if (irriSources is List) {
      _selectedIrrigationSources.addAll(irriSources.map((e) => e.toString()));
    }
    _irrigationOtherCtrl.text =
        (landWaterData['C11_irrigation_other'] ??
                widget.initialAnswers['C11_irrigation_other'] ??
                '')
            .toString();

    _waterAvailability =
        (landWaterData['C12_water_availability'] ??
                widget.initialAnswers['C12_water_availability'])
            ?.toString();

    final waterConstraints =
        (landWaterData['C13_water_constraints'] ??
        widget.initialAnswers['C13_water_constraints']);
    if (waterConstraints is List) {
      _selectedWaterConstraints.addAll(
        waterConstraints.map((e) => e.toString()),
      );
    }
    _waterConstraintOtherCtrl.text =
        (landWaterData['C13_water_constraint_other'] ??
                widget.initialAnswers['C13_water_constraint_other'] ??
                '')
            .toString();

    // 2. Load Assets
    final rawAssets = widget.initialAnswers[kSectionCAssetsKey];
    if (rawAssets is List && rawAssets.isNotEmpty) {
      for (final a in rawAssets) {
        if (a is Map<String, dynamic>) {
          _assets.add(AssetItem.fromJson(a));
        }
      }
    } else {
      // Default initial assets
      for (final def in _kDefaultAssets) {
        _assets.add(
          AssetItem(
            id: const Uuid().v4(),
            name: def['name']!,
            category: def['category']!,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _totalLandOwnedCtrl.dispose();
    _cultivatedLandCtrl.dispose();
    _fallowLandCtrl.dispose();
    _fallowReasonOtherCtrl.dispose();
    _leasedOutAreaCtrl.dispose();
    _leasedOutReceiptCtrl.dispose();
    _tenurePurchaseAreaCtrl.dispose();
    _tenureInheritedAreaCtrl.dispose();
    _tenureCustomaryAreaCtrl.dispose();
    _leasedInAreaCtrl.dispose();
    _leasedInPaymentCtrl.dispose();
    for (final c in _terrainControllers.values) {
      c.dispose();
    }
    _terrainOtherNameCtrl.dispose();
    _terrainOtherAreaCtrl.dispose();
    _irrigationOtherCtrl.dispose();
    _waterConstraintOtherCtrl.dispose();
    super.dispose();
  }

  void goToPage(int page) {
    if (page >= 0 && page <= 2) {
      setState(() => _currentPage = page);
    }
  }

  bool validateCurrentPage() {
    if (_currentPage == 0) {
      if (_hasLand == null) {
        _showToast('Please specify C1: Land Availability');
        return false;
      }
      if (_selectedFallowReasons.contains('Others (Specify)') &&
          _fallowReasonOtherCtrl.text.trim().isEmpty) {
        _showToast('Please specify C5: Fallow land reason');
        return false;
      }
    } else if (_currentPage == 1) {
      if (_selectedIrrigationSources.contains('Others (Specify)') &&
          _irrigationOtherCtrl.text.trim().isEmpty) {
        _showToast('Please specify C9: Irrigation source');
        return false;
      }
      if (_selectedWaterConstraints.contains('Others (Specify)') &&
          _waterConstraintOtherCtrl.text.trim().isEmpty) {
        _showToast('Please specify C11: Water constraint');
        return false;
      }
    } else if (_currentPage == 2) {
      for (final asset in _assets) {
        if (asset.isHired &&
            asset.hiringSource == 'Others (Specify)' &&
            asset.hiringSourceOther.trim().isEmpty) {
          _showToast('Please specify hiring source for ${asset.name}');
          return false;
        }
      }
    }
    return true;
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
    );
  }

  void saveData() {
    // 1. Pack Land & Water JSON
    final terrainMap = <String, dynamic>{};
    _terrainControllers.forEach((k, v) {
      if (v.text.trim().isNotEmpty) {
        terrainMap[k] = double.tryParse(v.text.trim()) ?? v.text.trim();
      }
    });
    if (_terrainOtherAreaCtrl.text.trim().isNotEmpty) {
      terrainMap['Other'] =
          double.tryParse(_terrainOtherAreaCtrl.text.trim()) ??
          _terrainOtherAreaCtrl.text.trim();
      terrainMap['Other_specify'] = _terrainOtherNameCtrl.text.trim();
    }

    final landWaterMap = <String, dynamic>{
      'C1_land_availability': _hasLand == true ? 'Yes' : 'No',
      'C2_total_land_owned': double.tryParse(_totalLandOwnedCtrl.text.trim()),
      'C3_cultivated_land': double.tryParse(_cultivatedLandCtrl.text.trim()),
      'C4_fallow_land': double.tryParse(_fallowLandCtrl.text.trim()),
      'C5_fallow_reasons':
          ((double.tryParse(_fallowLandCtrl.text.trim()) ?? 0) > 0)
          ? _selectedFallowReasons.toList()
          : <String>[],
      'C5_fallow_other':
          ((double.tryParse(_fallowLandCtrl.text.trim()) ?? 0) > 0)
          ? _fallowReasonOtherCtrl.text.trim()
          : '',
      'C6_leased_out_area': double.tryParse(_leasedOutAreaCtrl.text.trim()),
      'C6_leased_out_receipt': double.tryParse(
        _leasedOutReceiptCtrl.text.replaceAll(',', '').trim(),
      ),
      'C6_tenure_origin': {
        'purchase': _tenurePurchase,
        'purchase_area': double.tryParse(_tenurePurchaseAreaCtrl.text.trim()),
        'inherited': _tenureInherited,
        'inherited_area': double.tryParse(_tenureInheritedAreaCtrl.text.trim()),
        'customary': _tenureCustomary,
        'customary_area': double.tryParse(_tenureCustomaryAreaCtrl.text.trim()),
      },
      'C7_leased_in_area': double.tryParse(_leasedInAreaCtrl.text.trim()),
      'C7_leased_in_payment': double.tryParse(
        _leasedInPaymentCtrl.text.replaceAll(',', '').trim(),
      ),
      'C10_terrain_breakdown': terrainMap,
      'C11_irrigation_sources': _selectedIrrigationSources.toList(),
      'C11_irrigation_other': _irrigationOtherCtrl.text.trim(),
      'C12_water_availability': _waterAvailability,
      'C13_water_constraints': _selectedWaterConstraints.toList(),
      'C13_water_constraint_other': _waterConstraintOtherCtrl.text.trim(),
    };

    // 2. Pack Assets
    final assetsJsonList = _assets.map((a) => a.toJson()).toList();

    // 3. Update initialAnswers and notify
    widget.initialAnswers[kSectionCLandWaterKey] = landWaterMap;
    widget.initialAnswers[kSectionCAssetsKey] = assetsJsonList;

    // Also populate top-level convenience keys
    landWaterMap.forEach((k, v) {
      widget.initialAnswers[k] = v;
    });

    widget.onDataChanged?.call(widget.initialAnswers);

    // 4. Persist to SQLite local_household_assets
    _persistLocalData();
  }

  Future<void> _persistLocalData() async {
    final surveyId = widget.surveyId;
    if (surveyId == null || surveyId.isEmpty) return;

    try {
      if (LocalDatabaseService.instance.isAvailable) {
        for (final asset in _assets) {
          if (!asset.isNotAvailable) {
            final row = {
              'id': asset.id,
              'survey_id': surveyId,
              'household_id': widget.householdId,
              'asset_type': asset.name,
              'asset_data_json': jsonEncode(asset.toJson()),
            };
            await LocalDatabaseService.instance.upsertHouseholdAsset(row);
            await LocalDatabaseService.instance.enqueueSyncOperation(
              operationId: 'household_asset_${surveyId}_${asset.id}',
              targetTable: 'household_assets',
              operationType: 'upsert',
              surveyId: surveyId,
              householdId: widget.householdId,
              recordId: asset.id,
              payloadJson: jsonEncode({
                'id': asset.id,
                'survey_id': surveyId,
                'household_id': widget.householdId,
                'asset_type': asset.name,
                'asset_name': asset.name,
                'asset_data': asset.toJson(),
                'updated_at': DateTime.now().toIso8601String(),
              }),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[SectionC] Failed to persist local assets: $e');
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
                  Icons.terrain,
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
                      'Section C',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      'Household Assets (Land, Water, Machinery)',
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
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _buildCurrentPage(theme),
        ),
      ],
    );
  }

  // ── Step Progress Indicator ────────────────────────────────────────────────
  Widget _buildStepNavigation(ThemeData theme) {
    final steps = [
      {'title': '1. Land', 'icon': Icons.landscape_outlined},
      {'title': '2. Water', 'icon': Icons.water_drop_outlined},
      {'title': '3. Assets', 'icon': Icons.construction_outlined},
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

  Widget _buildCurrentPage(ThemeData theme) {
    switch (_currentPage) {
      case 0:
        return _buildLandPage(theme);
      case 1:
        return _buildWaterPage(theme);
      case 2:
        return _buildAssetsPage(theme);
      default:
        return const SizedBox.shrink();
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PAGE 1: Land Details (C1 – C8)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildLandPage(ThemeData theme) {
    final ownedAcres = double.tryParse(_totalLandOwnedCtrl.text.trim()) ?? 0.0;
    final leasedInAcres = double.tryParse(_leasedInAreaCtrl.text.trim()) ?? 0.0;
    final leasedOutAcres =
        double.tryParse(_leasedOutAreaCtrl.text.trim()) ?? 0.0;
    final operatedAcres = (ownedAcres + leasedInAcres - leasedOutAcres).clamp(
      0.0,
      999999.0,
    );

    return Column(
      key: const ValueKey(0),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          title: 'C1. Land Availability *',
          icon: Icons.landscape,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Does your household own, cultivate, or possess any agricultural or homestead land?',
                style: GoogleFonts.manrope(fontSize: 14, color: _neutralDark),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildYesNoButton(
                      label: 'Yes',
                      icon: Icons.check_circle_rounded,
                      isSelected: _hasLand == true,
                      selectedColor: AppTheme.primary,
                      selectedBg: AppTheme.primary,
                      onTap: () => setState(() => _hasLand = true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildYesNoButton(
                      label: 'No',
                      icon: Icons.cancel_rounded,
                      isSelected: _hasLand == false,
                      selectedColor: const Color(0xFF475569),
                      selectedBg: const Color(0xFF475569),
                      onTap: () => setState(() => _hasLand = false),
                    ),
                  ),
                ],
              ),
              if (_hasLand == false) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.amber.shade800,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No owned land reported. Questions C2 to C6 are skipped. Please fill C7 (Leased-in land) and C8 (Terrain-wise Area) if applicable.',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            color: Colors.amber.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        if (_hasLand == true) ...[
          const SizedBox(height: 14),
          _card(
            title: 'Land Holding & Use (C2 – C5)',
            icon: Icons.pie_chart_outline,
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(
                  'C2. Total land owned / possessed by household (acres) *',
                  theme,
                ),
                TextFormField(
                  controller: _totalLandOwnedCtrl,
                  readOnly: widget.isReadOnly,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _inputDecoration(theme, 'e.g. 2.5'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),

                _label(
                  'C3. Total land currently cultivated / under use (acres) *',
                  theme,
                ),
                TextFormField(
                  controller: _cultivatedLandCtrl,
                  readOnly: widget.isReadOnly,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _inputDecoration(theme, 'e.g. 2.0'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),

                _label('C4. Total fallow / uncultivated land (acres) *', theme),
                TextFormField(
                  controller: _fallowLandCtrl,
                  readOnly: widget.isReadOnly,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _inputDecoration(
                    theme,
                    'e.g. 0.5 (or 0 if none)',
                  ),
                  onChanged: (val) {
                    final acres = double.tryParse(val.trim()) ?? 0;
                    if (acres <= 0) {
                      _selectedFallowReasons.clear();
                      _fallowReasonOtherCtrl.clear();
                    }
                    setState(() {});
                  },
                ),
                if ((double.tryParse(_fallowLandCtrl.text.trim()) ?? 0) >
                    0) ...[
                  const SizedBox(height: 14),
                  _label(
                    'C5. Reason for fallow / uncultivated land (Select all that apply) *',
                    theme,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _kFallowReasons.map((reason) {
                      final sel = _selectedFallowReasons.contains(reason);
                      return FilterChip(
                        label: Text(
                          reason,
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                            color: sel ? Colors.white : const Color(0xFF1E293B),
                          ),
                        ),
                        labelStyle: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                          color: sel ? Colors.white : const Color(0xFF1E293B),
                        ),
                        selected: sel,
                        selectedColor: AppTheme.primary,
                        backgroundColor: const Color(0xFFF1F5F9),
                        checkmarkColor: Colors.white,
                        side: BorderSide(
                          color: sel
                              ? AppTheme.primary
                              : const Color(0xFFCBD5E1),
                          width: sel ? 1.5 : 1.0,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  if (val) {
                                    _selectedFallowReasons.add(reason);
                                  } else {
                                    _selectedFallowReasons.remove(reason);
                                  }
                                });
                              },
                      );
                    }).toList(),
                  ),
                  if (_selectedFallowReasons.contains('Others (Specify)')) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _fallowReasonOtherCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: _inputDecoration(
                        theme,
                        'Specify reason for fallow land',
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],

        if (_hasLand != null) ...[
          const SizedBox(height: 14),
          _card(
            title: _hasLand == true
                ? 'Lease & Tenure Origin (C6 – C7)'
                : 'Leased-In Land (C7)',
            icon: Icons.real_estate_agent_outlined,
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_hasLand == true) ...[
                  _subHeader('C6. Leased-out land (if any)'),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Area (acres)', theme),
                            TextFormField(
                              controller: _leasedOutAreaCtrl,
                              readOnly: widget.isReadOnly,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: _inputDecoration(theme, 'Acres'),
                              onChanged: (_) => setState(() {}),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Annual Receipt (₹)', theme),
                            TextFormField(
                              controller: _leasedOutReceiptCtrl,
                              readOnly: widget.isReadOnly,
                              keyboardType: TextInputType.number,
                              inputFormatters: [IndianCommaInputFormatter()],
                              decoration: _inputDecoration(theme, '₹ / year'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),

                  _subHeader('C6b. Land Tenure Origin (Select all that apply)'),
                  const SizedBox(height: 8),
                  _tenureRow(
                    'Purchased',
                    _tenurePurchase,
                    _tenurePurchaseAreaCtrl,
                    (v) {
                      setState(() => _tenurePurchase = v);
                    },
                    theme,
                  ),
                  const SizedBox(height: 8),
                  _tenureRow(
                    'Inherited',
                    _tenureInherited,
                    _tenureInheritedAreaCtrl,
                    (v) {
                      setState(() => _tenureInherited = v);
                    },
                    theme,
                  ),
                  const SizedBox(height: 8),
                  _tenureRow(
                    'Customary / Community tenure',
                    _tenureCustomary,
                    _tenureCustomaryAreaCtrl,
                    (v) {
                      setState(() => _tenureCustomary = v);
                    },
                    theme,
                  ),
                  const Divider(height: 28),
                ],

                _subHeader('C7. Leased-in land (if any)'),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Area (acres)', theme),
                          TextFormField(
                            controller: _leasedInAreaCtrl,
                            readOnly: widget.isReadOnly,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _inputDecoration(theme, 'Acres'),
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Annual Payment (₹)', theme),
                          TextFormField(
                            controller: _leasedInPaymentCtrl,
                            readOnly: widget.isReadOnly,
                            keyboardType: TextInputType.number,
                            inputFormatters: [IndianCommaInputFormatter()],
                            decoration: _inputDecoration(theme, '₹ / year'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          _card(
            title: 'C8. Land Type / Terrain-wise Area',
            icon: Icons.terrain_outlined,
            theme: theme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter the area (acres) corresponding to each terrain type. Total operated area: ${operatedAcres.toStringAsFixed(2)} acres.',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 12),
                ..._kTerrainTypes.where((t) => t != 'Other').map((terrain) {
                  final ctrl = _terrainControllers[terrain]!;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            terrain,
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _neutralDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: ctrl,
                            readOnly: widget.isReadOnly,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _inputDecoration(theme, '0.0 acres'),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _terrainOtherNameCtrl,
                        readOnly: widget.isReadOnly,
                        decoration: _inputDecoration(
                          theme,
                          'Other terrain (specify)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _terrainOtherAreaCtrl,
                        readOnly: widget.isReadOnly,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: _inputDecoration(theme, '0.0 acres'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _tenureRow(
    String label,
    bool isYes,
    TextEditingController areaCtrl,
    ValueChanged<bool> onChanged,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isYes
            ? AppTheme.primary.withValues(alpha: 0.04)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isYes
              ? AppTheme.primary.withValues(alpha: 0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: isYes ? FontWeight.w700 : FontWeight.w500,
                color: isYes ? AppTheme.primary : _neutralDark,
              ),
            ),
          ),
          Switch(
            value: isYes,
            activeThumbColor: AppTheme.primary,
            onChanged: widget.isReadOnly ? null : onChanged,
          ),
          if (isYes) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 90,
              child: TextFormField(
                controller: areaCtrl,
                readOnly: widget.isReadOnly,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _inputDecoration(theme, 'Acres'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PAGE 2: Water & Irrigation (C9 – C11)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildWaterPage(ThemeData theme) {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          title: 'C9. Source of Irrigation *',
          icon: Icons.water_drop_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select all sources of irrigation available to your household farm parcels:',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kIrrigationSources.map((source) {
                  final sel = _selectedIrrigationSources.contains(source);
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
                                _selectedIrrigationSources.add(source);
                              } else {
                                _selectedIrrigationSources.remove(source);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              if (_selectedIrrigationSources.contains('Others (Specify)')) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _irrigationOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other irrigation source',
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),
        _card(
          title: 'C10. Frequency of Water Availability *',
          icon: Icons.access_time_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How reliably is water available throughout the year?',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 12),
              ..._kWaterAvailabilityOptions.map((opt) {
                final isSel = _waterAvailability == opt;
                return InkWell(
                  onTap: widget.isReadOnly
                      ? null
                      : () => setState(() => _waterAvailability = opt),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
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
                            opt,
                            style: GoogleFonts.manrope(
                              fontSize: 14,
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
        _card(
          title: 'C11. Main Water-related Constraints',
          icon: Icons.warning_amber_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select any critical water-related constraints faced by the household:',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kWaterConstraints.map((constraint) {
                  final sel = _selectedWaterConstraints.contains(constraint);
                  return FilterChip(
                    label: Text(
                      constraint,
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
                                _selectedWaterConstraints.add(constraint);
                              } else {
                                _selectedWaterConstraints.remove(constraint);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              if (_selectedWaterConstraints.contains('Others (Specify)')) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _waterConstraintOtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(
                    theme,
                    'Specify other water constraint',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PAGE 3: Agricultural Tools and Household Assets (C14)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildAssetsPage(ThemeData theme) {
    final agriAssets = _assets
        .where((a) => a.category == 'Agricultural')
        .toList();
    final houseAssets = _assets
        .where((a) => a.category == 'Household')
        .toList();

    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          title: 'C12. Agricultural Tools & Household Assets',
          icon: Icons.construction_outlined,
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Which of the following agricultural tools, machinery and household assets are available with your household?',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: const Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 16),
              _subHeader('Agricultural Tools & Machinery'),
              const SizedBox(height: 8),
              ...agriAssets.map((asset) => _buildAssetTile(asset, theme)),
              const Divider(height: 28),
              _subHeader('Household Assets'),
              const SizedBox(height: 8),
              ...houseAssets.map((asset) => _buildAssetTile(asset, theme)),
              const SizedBox(height: 16),
              if (!widget.isReadOnly)
                OutlinedButton.icon(
                  onPressed: _showAddAssetDialog,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(
                    'Add Custom Tool / Asset',
                    style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAssetTile(AssetItem asset, ThemeData theme) {
    final isExpanded = !asset.isNotAvailable;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isExpanded ? Colors.white : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isExpanded
              ? AppTheme.primary.withValues(alpha: 0.35)
              : Colors.grey.shade300,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    asset.name,
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isExpanded ? AppTheme.primary : _neutralDark,
                    ),
                  ),
                ),
                if (asset.isCustom && !widget.isReadOnly)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Colors.red,
                    ),
                    onPressed: () => setState(() => _assets.remove(asset)),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // Household assets use Available / Not available; Agricultural tools use 4-way status
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children:
                  (asset.category == 'Household'
                          ? ['Available', 'Not available']
                          : [
                              'Owned',
                              'Hired / Rented',
                              'Both owned and hired',
                              'Not available',
                            ])
                      .map((opt) {
                        final isSel =
                            asset.status == opt ||
                            (asset.category == 'Household' &&
                                opt == 'Available' &&
                                asset.status == 'Owned');
                        return ChoiceChip(
                          label: Text(
                            opt,
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: isSel
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSel ? AppTheme.primary : _neutralDark,
                            ),
                          ),
                          selected: isSel,
                          selectedColor: AppTheme.primaryContainer,
                          backgroundColor: Colors.grey.shade100,
                          side: BorderSide(
                            color: isSel
                                ? AppTheme.primary
                                : Colors.grey.shade400,
                            width: isSel ? 1.4 : 1.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          onSelected: widget.isReadOnly
                              ? null
                              : (val) {
                                  if (val) {
                                    setState(() => asset.status = opt);
                                  }
                                },
                        );
                      })
                      .toList(),
            ),

            if (asset.isOwned) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Quantity Owned (Units) *', theme),
                        TextFormField(
                          initialValue: asset.quantityOwned?.toString(),
                          readOnly: widget.isReadOnly,
                          style: GoogleFonts.manrope(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: _neutralDark,
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _inputDecoration(theme, 'e.g. 1'),
                          onChanged: (val) =>
                              asset.quantityOwned = int.tryParse(val),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],

            if (asset.isHired) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _subHeader('Hiring / Rental Details'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Quantity Hired', theme),
                              TextFormField(
                                initialValue: asset.quantityHired?.toString(),
                                readOnly: widget.isReadOnly,
                                style: GoogleFonts.manrope(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: _neutralDark,
                                ),
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: _inputDecoration(theme, 'Count'),
                                onChanged: (val) =>
                                    asset.quantityHired = int.tryParse(val),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Hiring Charge (₹)', theme),
                              TextFormField(
                                initialValue: asset.hiringCharge?.toString(),
                                readOnly: widget.isReadOnly,
                                style: GoogleFonts.manrope(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: _neutralDark,
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _inputDecoration(theme, '₹ Rate'),
                                onChanged: (val) =>
                                    asset.hiringCharge = double.tryParse(val),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _label('Rate Unit', theme),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: asset.hiringRateUnit,
                      dropdownColor: Colors.white,
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _neutralDark,
                      ),
                      decoration: _inputDecoration(theme, 'Unit'),
                      items: ['Per hour', 'Per day'].map((u) {
                        return DropdownMenuItem(
                          value: u,
                          child: Text(
                            u,
                            style: GoogleFonts.manrope(
                              fontSize: 13.5,
                              color: _neutralDark,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: widget.isReadOnly
                          ? null
                          : (val) => setState(
                              () => asset.hiringRateUnit = val!,
                            ),
                    ),
                    const SizedBox(height: 8),
                    _label('Source of Hiring', theme),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue:
                          _kHiringSourcesAsset.contains(asset.hiringSource)
                          ? asset.hiringSource
                          : 'Others (Specify)',
                      dropdownColor: Colors.white,
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _neutralDark,
                      ),
                      decoration: _inputDecoration(theme, 'Source'),
                      items: _kHiringSourcesAsset.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(
                            s,
                            style: GoogleFonts.manrope(
                              fontSize: 13.5,
                              color: _neutralDark,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: widget.isReadOnly
                          ? null
                          : (val) => setState(
                              () => asset.hiringSource = val!,
                            ),
                    ),
                    if (asset.hiringSource == 'Others (Specify)') ...[
                      const SizedBox(height: 8),
                      TextFormField(
                        initialValue: asset.hiringSourceOther,
                        readOnly: widget.isReadOnly,
                        style: GoogleFonts.manrope(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: _neutralDark,
                        ),
                        decoration: _inputDecoration(
                          theme,
                          'Specify hiring source',
                        ),
                        onChanged: (val) => asset.hiringSourceOther = val,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddAssetDialog() {
    final nameCtrl = TextEditingController();
    String category = 'Agricultural';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(
            'Add Custom Tool / Asset',
            style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: _inputDecoration(
                  Theme.of(context),
                  'Asset Name (e.g. Combine)',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: category,
                decoration: _inputDecoration(Theme.of(context), 'Category'),
                items: ['Agricultural', 'Household'].map((c) {
                  return DropdownMenuItem(
                    value: c,
                    child: Text(c, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (val) => setDlgState(() => category = val!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isNotEmpty) {
                  setState(() {
                    _assets.add(
                      AssetItem(
                        id: const Uuid().v4(),
                        name: name,
                        category: category,
                        isCustom: true,
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // UI Helpers
  // ─────────────────────────────────────────────────────────────────────────
  Widget _card({
    required String title,
    required IconData icon,
    required ThemeData theme,
    required Widget child,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _neutralDark,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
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

  Widget _subHeader(String text) {
    return Text(
      text,
      style: GoogleFonts.manrope(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppTheme.primary,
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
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
      hintStyle: GoogleFonts.manrope(fontSize: 13, color: Colors.grey.shade600),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      filled: true,
      fillColor: Colors.grey.shade50,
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
        borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );
  }
}
