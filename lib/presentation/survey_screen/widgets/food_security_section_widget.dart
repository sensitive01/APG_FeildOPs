import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

/// Storage key for Section T in surveys.responses
const String kFoodSecurityKey = 'T-FOOD-SECURITY';

class _FoodCategoryDef {
  final String key;
  final String label;
  final String examples;

  const _FoodCategoryDef({
    required this.key,
    required this.label,
    required this.examples,
  });
}

const List<_FoodCategoryDef> _kFoodCategories = [
  _FoodCategoryDef(key: 'cereals', label: 'Cereals (Rice, Maize, Millets, etc.)', examples: ''),
  _FoodCategoryDef(key: 'pulses', label: 'Pulses (Beans, Peas, Lentils, etc.)', examples: ''),
  _FoodCategoryDef(key: 'oilseeds', label: 'Oilseeds/edible oils', examples: ''),
  _FoodCategoryDef(key: 'vegetables', label: 'Vegetables', examples: ''),
  _FoodCategoryDef(key: 'fruits', label: 'Fruits', examples: ''),
  _FoodCategoryDef(key: 'meat', label: 'Meat', examples: ''),
  _FoodCategoryDef(key: 'fish', label: 'Fish', examples: ''),
  _FoodCategoryDef(key: 'dairy', label: 'Milk and dairy products', examples: ''),
  _FoodCategoryDef(key: 'eggs', label: 'Eggs', examples: ''),
];

const List<String> _kAcquisitionSources = [
  'Mainly own production',
  'Partly own production and partly purchased',
  'Mainly purchased',
  'Obtained from forest/natural resources',
  'Received through PDS/other sources',
  'Not available/insufficient',
];

String _normalizeAcquisitionSource(String raw) {
  switch (raw.trim()) {
    case 'Partly own production & partly purchased':
      return 'Partly own production and partly purchased';
    case 'Obtained from forest / natural resources':
      return 'Obtained from forest/natural resources';
    case 'Received through PDS / other sources':
      return 'Received through PDS/other sources';
    case 'Not available / insufficient':
      return 'Not available/insufficient';
    default:
      return raw.trim();
  }
}

const List<String> _kConsumptionFrequencies = [
  'Daily',
  '4–6 days/week',
  '1–3 days/week',
  'Rarely',
  'Never',
];

const List<String> _kKitchenGardenCrops = [
  'Vegetables',
  'Fruits',
  'Spices / Herbs',
  'Others (Specify)',
];

const List<String> _kKitchenGardenConstraints = [
  'Lack of water',
  'Lack of space',
  'Lack of knowledge',
  'Time constraints',
  'Lack of inputs',
  'Others (Specify)',
];

class FoodSecuritySectionWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final bool isReadOnly;

  const FoodSecuritySectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
  });

  @override
  State<FoodSecuritySectionWidget> createState() =>
      _FoodSecuritySectionWidgetState();
}

class _FoodSecuritySectionWidgetState extends State<FoodSecuritySectionWidget> {
  bool? _yearRoundFoodSufficiency;
  String _insufficiencySeason = '';
  String? _mealsPerDay;
  final Map<String, List<String>> _acquisitionMatrix = {};
  String? _vegetableFrequency;
  String? _fruitFrequency;
  bool? _hasKitchenGarden;
  final Set<String> _kitchenGardenCrops = {};
  String _kitchenGardenCropOther = '';
  bool? _usesOrganicItkInGarden;
  String _organicItkPractice = '';
  final Set<String> _gardenConstraints = {};
  String _gardenConstraintOther = '';

  final _insufficiencySeasonCtrl = TextEditingController();
  final _kitchenGardenCropOtherCtrl = TextEditingController();
  final _organicItkPracticeCtrl = TextEditingController();
  final _gardenConstraintOtherCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void didUpdateWidget(FoodSecuritySectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer) {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _insufficiencySeasonCtrl.dispose();
    _kitchenGardenCropOtherCtrl.dispose();
    _organicItkPracticeCtrl.dispose();
    _gardenConstraintOtherCtrl.dispose();
    super.dispose();
  }

  void _loadInitialData() {
    Map<String, dynamic> raw = {};
    if (widget.answer is Map) {
      raw = Map<String, dynamic>.from(widget.answer as Map);
    } else if (widget.answer is String && (widget.answer as String).isNotEmpty) {
      try {
        final decoded = jsonDecode(widget.answer as String);
        if (decoded is Map) raw = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    _yearRoundFoodSufficiency = raw['year_round_sufficiency'] as bool?;
    _insufficiencySeason = (raw['insufficiency_season'] as String?) ?? '';
    if (_insufficiencySeasonCtrl.text != _insufficiencySeason) {
      _insufficiencySeasonCtrl.text = _insufficiencySeason;
    }
    _mealsPerDay = raw['meals_per_day'] as String?;

    final parsedMatrix = <String, List<String>>{};
    final matrixRaw = raw['acquisition_matrix'];
    if (matrixRaw is Map) {
      matrixRaw.forEach((k, v) {
        if (v is List) {
          final items = v
              .map((e) => _normalizeAcquisitionSource(e.toString()))
              .where((s) => s.isNotEmpty)
              .toSet()
              .toList();
          if (items.isNotEmpty) {
            parsedMatrix[k.toString()] = items;
          }
        } else if (v != null && v.toString().trim().isNotEmpty) {
          parsedMatrix[k.toString()] = [
            _normalizeAcquisitionSource(v.toString()),
          ];
        }
      });
    }
    _acquisitionMatrix
      ..clear()
      ..addAll(parsedMatrix);

    _vegetableFrequency = raw['vegetable_frequency'] as String?;
    _fruitFrequency = raw['fruit_frequency'] as String?;
    _hasKitchenGarden = raw['has_kitchen_garden'] as bool?;

    _kitchenGardenCrops.clear();
    if (raw['kitchen_garden_crops'] is List) {
      for (final item in (raw['kitchen_garden_crops'] as List)) {
        final s = item.toString();
        if (s == 'Both vegetables & fruits') {
          _kitchenGardenCrops.addAll(const ['Vegetables', 'Fruits']);
        } else if (s.toLowerCase().startsWith('other')) {
          _kitchenGardenCrops.add('Others (Specify)');
        } else {
          _kitchenGardenCrops.add(s);
        }
      }
    }
    _kitchenGardenCropOther =
        (raw['kitchen_garden_crop_other'] as String?) ?? '';
    if (_kitchenGardenCropOtherCtrl.text != _kitchenGardenCropOther) {
      _kitchenGardenCropOtherCtrl.text = _kitchenGardenCropOther;
    }

    _usesOrganicItkInGarden = raw['uses_organic_itk'] as bool?;
    _organicItkPractice = (raw['organic_itk_practice'] as String?) ?? '';
    if (_organicItkPracticeCtrl.text != _organicItkPractice) {
      _organicItkPracticeCtrl.text = _organicItkPractice;
    }

    _gardenConstraints.clear();
    if (raw['garden_constraints'] is List) {
      _gardenConstraints.addAll(
        (raw['garden_constraints'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _gardenConstraintOther =
        (raw['garden_constraint_other'] as String?) ?? '';
    if (_gardenConstraintOtherCtrl.text != _gardenConstraintOther) {
      _gardenConstraintOtherCtrl.text = _gardenConstraintOther;
    }
  }

  void _notifyChange() {
    if (widget.isReadOnly) return;
    final payload = {
      'year_round_sufficiency': _yearRoundFoodSufficiency,
      'insufficiency_season':
          _yearRoundFoodSufficiency == false ? _insufficiencySeason : '',
      'meals_per_day': _mealsPerDay,
      'acquisition_matrix': _acquisitionMatrix.map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      ),
      'vegetable_frequency': _vegetableFrequency,
      'fruit_frequency': _fruitFrequency,
      'has_kitchen_garden': _hasKitchenGarden,
      'kitchen_garden_crops': _kitchenGardenCrops.toList(),
      'kitchen_garden_crop_other':
          _kitchenGardenCrops.contains('Others (Specify)')
              ? _kitchenGardenCropOther
              : '',
      'uses_organic_itk': _usesOrganicItkInGarden,
      'organic_itk_practice':
          _usesOrganicItkInGarden == true ? _organicItkPractice : '',
      'garden_constraints': _gardenConstraints.toList(),
      'garden_constraint_other':
          _gardenConstraints.contains('Others (Specify)')
              ? _gardenConstraintOther
              : '',
    };
    widget.onAnswer(payload);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withAlpha(60)),
          ),
          child: Row(
            children: [
              const Icon(Icons.restaurant, color: AppTheme.primary, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'T. Food Security and Nutrition',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Household food sufficiency, 9-category acquisition sources, and kitchen nutrition garden.',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // T1 & T2 Sufficiency & Meals
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'T1. Do you have enough food for your household throughout the year?',
                  style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Yes'),
                      selected: _yearRoundFoodSufficiency == true,
                      selectedColor: AppTheme.primaryContainer,
                      onSelected: widget.isReadOnly
                          ? null
                          : (val) {
                              setState(() {
                                _yearRoundFoodSufficiency = true;
                                _insufficiencySeason = '';
                                _insufficiencySeasonCtrl.clear();
                                _notifyChange();
                              });
                            },
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text('No'),
                      selected: _yearRoundFoodSufficiency == false,
                      selectedColor: AppTheme.primaryContainer,
                      onSelected: widget.isReadOnly
                          ? null
                          : (val) {
                              setState(() {
                                _yearRoundFoodSufficiency = false;
                                _notifyChange();
                              });
                            },
                    ),
                  ],
                ),
                if (_yearRoundFoodSufficiency == false) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _insufficiencySeasonCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(
                      labelText:
                          'Which months / season is food insufficient? (optional)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) {
                      _insufficiencySeason = v;
                      _notifyChange();
                    },
                  ),
                ],

                const SizedBox(height: 16),
                Text(
                  'T2. How many meals does your family take per day?',
                  style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: ['One', 'Two', 'Three'].map((m) {
                    final isSel = _mealsPerDay == m;
                    return ChoiceChip(
                      label: Text(m),
                      selected: isSel,
                      selectedColor: AppTheme.primaryContainer,
                      onSelected: widget.isReadOnly
                          ? null
                          : (val) {
                              setState(() {
                                _mealsPerDay = val ? m : null;
                                _notifyChange();
                              });
                            },
                    );
                  }).toList(),
                ),
              ],
            ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // T3 9-Category Acquisition Matrix
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'T3. How does your household meet food requirements for the following categories?',
                    style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select the primary source of acquisition for each food category.',
                    style: GoogleFonts.manrope(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  _buildT3MatrixTable(theme),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // T4 Vegetable Consumption Frequency
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'T4. Do you consume vegetables daily?',
                    style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _kConsumptionFrequencies.map((f) {
                      final isSel = _vegetableFrequency == f;
                      return ChoiceChip(
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(f),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  _vegetableFrequency = val ? f : null;
                                  _notifyChange();
                                });
                              },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // T5 Fruit Consumption Frequency
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'T5. Do you consume fruits regularly?',
                    style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _kConsumptionFrequencies.map((f) {
                      final isSel = _fruitFrequency == f;
                      return ChoiceChip(
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(f),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  _fruitFrequency = val ? f : null;
                                  _notifyChange();
                                });
                              },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // T6–T9 Kitchen Garden
        Card(
          margin: EdgeInsets.zero,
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
                  'T6. Do you have a kitchen / nutrition garden at home?',
                  style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Yes'),
                      selected: _hasKitchenGarden == true,
                      selectedColor: AppTheme.primaryContainer,
                      onSelected: widget.isReadOnly
                          ? null
                          : (val) {
                              setState(() {
                                _hasKitchenGarden = true;
                                _notifyChange();
                              });
                            },
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text('No'),
                      selected: _hasKitchenGarden == false,
                      selectedColor: AppTheme.primaryContainer,
                      onSelected: widget.isReadOnly
                          ? null
                          : (val) {
                              setState(() {
                                _hasKitchenGarden = false;
                                _notifyChange();
                              });
                            },
                    ),
                  ],
                ),

                if (_hasKitchenGarden == true) ...[
                  const SizedBox(height: 16),
                  Text(
                    'T7. What crops do you grow in your kitchen garden?',
                    style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _kKitchenGardenCrops.map((c) {
                      final isSel = _kitchenGardenCrops.contains(c);
                      return FilterChip(
                        label: Text(c),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  if (val) {
                                    _kitchenGardenCrops.add(c);
                                  } else {
                                    _kitchenGardenCrops.remove(c);
                                    if (c == 'Others (Specify)') {
                                      _kitchenGardenCropOther = '';
                                      _kitchenGardenCropOtherCtrl.clear();
                                    }
                                  }
                                  _notifyChange();
                                });
                              },
                      );
                    }).toList(),
                  ),
                  if (_kitchenGardenCrops.contains('Others (Specify)')) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _kitchenGardenCropOtherCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(
                        labelText: 'Specify other crop(s)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) {
                        _kitchenGardenCropOther = v;
                        _notifyChange();
                      },
                    ),
                  ],

                  const SizedBox(height: 16),
                  Text(
                    'T8. Do you use organic / traditional (ITK) practices in your kitchen garden?',
                    style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Yes'),
                        selected: _usesOrganicItkInGarden == true,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  _usesOrganicItkInGarden = true;
                                  _notifyChange();
                                });
                              },
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text('No'),
                        selected: _usesOrganicItkInGarden == false,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  _usesOrganicItkInGarden = false;
                                  _organicItkPractice = '';
                                  _organicItkPracticeCtrl.clear();
                                  _notifyChange();
                                });
                              },
                      ),
                    ],
                  ),
                  if (_usesOrganicItkInGarden == true) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _organicItkPracticeCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(
                        labelText: 'Specify organic / ITK practice (optional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) {
                        _organicItkPractice = v;
                        _notifyChange();
                      },
                    ),
                  ],

                  const SizedBox(height: 16),
                  Text(
                    'T9. Main constraints in maintaining your kitchen garden',
                    style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _kKitchenGardenConstraints.map((con) {
                      final isSel = _gardenConstraints.contains(con);
                      return FilterChip(
                        label: Text(con),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  if (val) {
                                    _gardenConstraints.add(con);
                                  } else {
                                    _gardenConstraints.remove(con);
                                    if (con == 'Others (Specify)') {
                                      _gardenConstraintOther = '';
                                      _gardenConstraintOtherCtrl.clear();
                                    }
                                  }
                                  _notifyChange();
                                });
                              },
                      );
                    }).toList(),
                  ),
                  if (_gardenConstraints.contains('Others (Specify)')) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _gardenConstraintOtherCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(
                        labelText: 'Specify other constraint',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) {
                        _gardenConstraintOther = v;
                        _notifyChange();
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildT3MatrixTable(ThemeData theme) {
    final columnWidths = <int, TableColumnWidth>{
      0: const FixedColumnWidth(42),
      1: const FixedColumnWidth(148),
      for (int i = 0; i < _kAcquisitionSources.length; i++)
        i + 2: const FixedColumnWidth(112),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Scroll horizontally to view all 6 columns →',
          style: GoogleFonts.manrope(
            fontSize: 11,
            fontStyle: FontStyle.italic,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                columnWidths: columnWidths,
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: theme.colorScheme.outlineVariant.withAlpha(140),
                  ),
                  verticalInside: BorderSide(
                    color: theme.colorScheme.outlineVariant.withAlpha(100),
                  ),
                ),
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: AppTheme.primaryContainer.withAlpha(90),
                    ),
                    children: [
                      _matrixHeaderCell('Sl.\nNo.', align: TextAlign.center),
                      _matrixHeaderCell('Food category'),
                      ..._kAcquisitionSources.map(
                        (s) => _matrixHeaderCell(s, align: TextAlign.center),
                      ),
                    ],
                  ),
                  ...List.generate(_kFoodCategories.length, (idx) {
                    final cat = _kFoodCategories[idx];
                    final selectedList = _acquisitionMatrix[cat.key] ?? const [];
                    final isEven = idx.isEven;
                    return TableRow(
                      decoration: BoxDecoration(
                        color: isEven
                            ? theme.colorScheme.surface
                            : theme.colorScheme.surfaceContainerHighest
                                  .withAlpha(55),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          child: Text(
                            '${idx + 1}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          child: Text(
                            cat.label,
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        ..._kAcquisitionSources.map((source) {
                          final isSelected = selectedList.contains(source);
                          return InkWell(
                            onTap: widget.isReadOnly
                                ? null
                                : () {
                                    setState(() {
                                      final updated = List<String>.from(
                                        selectedList,
                                      );
                                      if (isSelected) {
                                        updated.remove(source);
                                      } else {
                                        if (source ==
                                            'Not applicable / Not consumed') {
                                          updated
                                            ..clear()
                                            ..add(source);
                                        } else {
                                          updated.remove(
                                            'Not applicable / Not consumed',
                                          );
                                          if (!updated.contains(source)) {
                                            updated.add(source);
                                          }
                                        }
                                      }
                                      if (updated.isEmpty) {
                                        _acquisitionMatrix.remove(cat.key);
                                      } else {
                                        _acquisitionMatrix[cat.key] = updated;
                                      }
                                      _notifyChange();
                                    });
                                  },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primary
                                          : theme.colorScheme.outline.withAlpha(
                                              150,
                                            ),
                                      width: isSelected ? 1.5 : 1.2,
                                    ),
                                  ),
                                  child: isSelected
                                      ? const Icon(
                                          Icons.check,
                                          size: 14,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _matrixHeaderCell(String text, {TextAlign align = TextAlign.left}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Text(
        text,
        textAlign: align,
        style: GoogleFonts.manrope(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}
