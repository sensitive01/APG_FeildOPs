import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/utils/indian_currency_formatter.dart';
import '../../../theme/app_theme.dart';

/// Storage key for Section J in surveys.responses
const String kHouseholdIncomeKey = 'J-HOUSEHOLD-INCOME';

class _IncomeCategoryDef {
  final String key;
  final String title;
  final IconData icon;
  final List<String> subcategories;

  const _IncomeCategoryDef({
    required this.key,
    required this.title,
    required this.icon,
    required this.subcategories,
  });
}

const List<_IncomeCategoryDef> _kIncomeCategories = [
  _IncomeCategoryDef(
    key: 'agriculture_crops',
    title: 'Agriculture crops',
    icon: Icons.grass,
    subcategories: [
      'Cereals',
      'Millets',
      'Pulses',
      'Oilseeds',
      'Commercial crops',
    ],
  ),
  _IncomeCategoryDef(
    key: 'horticulture',
    title: 'Horticulture',
    icon: Icons.park,
    subcategories: ['Fruits', 'Vegetables', 'Spices', 'Plantation crops'],
  ),
  _IncomeCategoryDef(
    key: 'livestock',
    title: 'Livestock',
    icon: Icons.pets,
    subcategories: ['Dairy / Milk', 'Meat', 'Poultry / Eggs'],
  ),
  _IncomeCategoryDef(
    key: 'fisheries',
    title: 'Fisheries',
    icon: Icons.set_meal,
    subcategories: [
      'Pond fish farming',
      'Trout farming',
      'River / stream fishing',
      'Fingerling production',
    ],
  ),
  _IncomeCategoryDef(
    key: 'agroforestry_ntfp',
    title: 'Agroforestry & NTFP',
    icon: Icons.forest,
    subcategories: [
      'Bamboo',
      'Cane & rattan',
      'Fuelwood / firewood',
      'Forest produce / NTFP',
    ],
  ),
  _IncomeCategoryDef(
    key: 'maps',
    title: 'MAPs-Cultivation collection',
    icon: Icons.spa,
    subcategories: [
      'Cultivated medicinal herbs',
      'Wild collected MAPs',
      'Aromatic plants',
    ],
  ),
  _IncomeCategoryDef(
    key: 'subsidiary',
    title: 'Subsidiary activities',
    icon: Icons.emoji_nature,
    subcategories: [
      'Beekeeping / Honey',
      'Mushroom cultivation',
      'Plant nursery',
      'Other Enterprises',
    ],
  ),
  _IncomeCategoryDef(
    key: 'food_processing',
    title: 'Food processing / value addition',
    icon: Icons.kitchen,
    subcategories: [
      'Grain milling / flour',
      'Drying / dehydrated foods',
      'Pickles & preserves',
      'Traditional food / beverage',
    ],
  ),
  _IncomeCategoryDef(
    key: 'wage_labour',
    title: 'Daily Wage labour',
    icon: Icons.handyman,
    subcategories: [
      'Agricultural wage labour',
      'Non-farm daily wage labour',
      'VB–G RAM G (MGNREGA) employment',
    ],
  ),
  _IncomeCategoryDef(
    key: 'salary',
    title: 'Government/Private Salary',
    icon: Icons.work,
    subcategories: [
      'Government service',
      'Private company salary',
      'Contractual staff / honorarium',
    ],
  ),
  _IncomeCategoryDef(
    key: 'business_other',
    title: 'Self-employed Business',
    icon: Icons.storefront,
    subcategories: [
      'shop',
      'Carpentry',
      'Handicraft/Weaving',
      'Tourism/homestay',
      'Pension',
      'Rent from leased-out land',
      'Others',
    ],
  ),
];

const List<String> _kAllMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _kIncomeFrequencies = [
  'Daily',
  'Weekly',
  'Monthly',
  'Seasonal',
  'Annual',
  'Irregular',
];

const List<String> _kCopingActivities = [
  'Wage labour',
  'VB–G RAM G employment',
  'Migration',
  'Borrowing',
  'Livestock sale',
  'Crop sale',
  'NTFP collection',
  'Business',
  'Remittance',
  'Government assistance',
  'Others (Specify)',
];

const List<String> _kIncomeControllers = [
  'Male household member',
  'Female household member',
  'Joint decision by male and female members',
  'Individual earning member',
  'Managed collectively as household income',
  'Others (Specify)',
];

const List<String> _kIncomeTrends = [
  'Increased substantially',
  'Increased slightly',
  'Same',
  'Decreased slightly',
  'Decreased substantially',
  'Don’t know',
];

const List<String> _kIncomeChangeReasons = [
  'Crop price',
  'Yield',
  'New enterprise',
  'Job / employment',
  'Migration / remittance',
  'Climate / disaster',
  'Market access',
  'Government support',
  'Health / family event',
  'Input cost',
  'Others (Specify)',
];

class HouseholdIncomeSectionWidget extends StatefulWidget {
  final dynamic answer;
  final Map<String, dynamic> allAnswers;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final bool isReadOnly;

  const HouseholdIncomeSectionWidget({
    super.key,
    required this.answer,
    required this.allAnswers,
    required this.onAnswer,
    this.isReadOnly = false,
  });

  @override
  State<HouseholdIncomeSectionWidget> createState() =>
      _HouseholdIncomeSectionWidgetState();
}

class _HouseholdIncomeSectionWidgetState
    extends State<HouseholdIncomeSectionWidget> {
  // Category key -> Data map
  final Map<String, Map<String, dynamic>> _categoryData = {};
  final Set<String> _expandedCategories = {};

  final Set<String> _peakMonths = {};
  final Set<String> _shortageMonths = {};
  final Set<String> _copingActivities = {};
  String? _incomeController;
  String? _incomeTrend;
  String? _incomeChangeReason;

  final TextEditingController _j6OtherCtrl = TextEditingController();
  final TextEditingController _j7OtherCtrl = TextEditingController();
  final TextEditingController _reasonOtherCtrl = TextEditingController();

  final Map<String, TextEditingController> _amountControllers = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void didUpdateWidget(HouseholdIncomeSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer) {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    for (final c in _amountControllers.values) {
      c.dispose();
    }
    _j6OtherCtrl.dispose();
    _j7OtherCtrl.dispose();
    _reasonOtherCtrl.dispose();
    super.dispose();
  }

  void _loadInitialData() {
    Map<String, dynamic> raw = {};
    if (widget.answer is Map) {
      raw = Map<String, dynamic>.from(widget.answer as Map);
    } else if (widget.answer is String &&
        (widget.answer as String).isNotEmpty) {
      try {
        final decoded = jsonDecode(widget.answer as String);
        if (decoded is Map) raw = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    final catMap = raw['categories'];
    if (catMap is Map) {
      catMap.forEach((k, v) {
        if (v is Map) {
          _categoryData[k.toString()] = Map<String, dynamic>.from(v);
        }
      });
    }

    _peakMonths.clear();
    if (raw['peak_months'] is List) {
      _peakMonths.addAll((raw['peak_months'] as List).map((e) => e.toString()));
    }

    _shortageMonths.clear();
    if (raw['shortage_months'] is List) {
      _shortageMonths.addAll(
        (raw['shortage_months'] as List).map((e) => e.toString()),
      );
    }

    _copingActivities.clear();
    if (raw['coping_activities'] is List) {
      _copingActivities.addAll(
        (raw['coping_activities'] as List).map((e) => e.toString()),
      );
      if (_copingActivities.any((s) => s.toLowerCase().contains('other'))) {
        _copingActivities.removeWhere((s) => s.toLowerCase().contains('other'));
        _copingActivities.add('Others (Specify)');
      }
    }

    _incomeController = raw['income_controller'] as String?;
    _incomeTrend = raw['income_trend'] as String?;
    _incomeChangeReason = raw['income_change_reason'] as String?;
    _j6OtherCtrl.text = raw['coping_other']?.toString() ?? '';
    _j7OtherCtrl.text = raw['income_controller_other']?.toString() ?? '';
    _reasonOtherCtrl.text = raw['income_change_reason_other']?.toString() ?? '';

    // Pre-populate controllers
    for (final def in _kIncomeCategories) {
      final existingAmt = formatIndianCommas(
        _categoryData[def.key]?['amount']?.toString() ?? '',
      );
      if (!_amountControllers.containsKey(def.key)) {
        _amountControllers[def.key] = TextEditingController(text: existingAmt);
      } else {
        if (_amountControllers[def.key]!.text != existingAmt) {
          _amountControllers[def.key]!.text = existingAmt;
        }
      }
    }
  }

  List<Map<String, String>> _getHouseholdMembers() {
    final raw =
        widget.allAnswers['B8_members'] ??
        widget.allAnswers['household_members'] ??
        widget.allAnswers['b1_members'];
    if (raw is List && raw.isNotEmpty) {
      final list = <Map<String, String>>[];
      for (final item in raw) {
        if (item is Map) {
          final id = item['member_id']?.toString() ?? '';
          final name = item['member_name']?.toString().trim() ?? '';
          final rel = item['relation_to_head']?.toString().trim() ?? '';
          final relSuffix = rel.isNotEmpty ? ' ($rel)' : '';
          final label = name.isNotEmpty
              ? '$id – $name$relSuffix'
              : 'Member $id$relSuffix';
          list.add({'id': id, 'name': name, 'label': label});
        }
      }
      if (list.isNotEmpty) {
        list.add({
          'id': 'all',
          'name': 'Shared',
          'label': 'Collective household activity',
        });
        return list;
      }
    }
    return [
      {'id': '01', 'name': 'Head', 'label': 'Member 01 – Household Head'},
      {'id': '02', 'name': 'Spouse', 'label': 'Member 02 – Spouse'},
      {
        'id': '03',
        'name': 'Son/Daughter',
        'label': 'Member 03 – Son / Daughter',
      },
      {'id': 'all', 'name': 'Shared', 'label': 'Collective household activity'},
    ];
  }

  int _calculateTotalIncome() {
    int total = 0;
    for (final entry in _categoryData.values) {
      final amtStr = entry['amount']?.toString() ?? '0';
      final clean = amtStr.replaceAll(',', '').trim();
      total += int.tryParse(clean) ?? 0;
    }
    return total;
  }

  Set<String> _getAllContributingMembers() {
    final Set<String> members = {};
    for (final entry in _categoryData.values) {
      final mList = entry['members'];
      if (mList is List) {
        members.addAll(mList.map((e) => e.toString()));
      }
    }
    return members;
  }

  List<Map<String, dynamic>> _getTopIncomeSources() {
    final List<Map<String, dynamic>> ranked = [];
    for (final cat in _kIncomeCategories) {
      final entry = _categoryData[cat.key];
      if (entry == null) continue;
      final amtStr = entry['amount']?.toString() ?? '0';
      final amt = int.tryParse(amtStr.replaceAll(',', '').trim()) ?? 0;
      if (amt > 0) {
        ranked.add({'key': cat.key, 'title': cat.title, 'amount': amt});
      }
    }
    ranked.sort((a, b) => (b['amount'] as int).compareTo(a['amount'] as int));
    return ranked;
  }

  void _notifyChange() {
    if (widget.isReadOnly) return;
    final total = _calculateTotalIncome();
    final topSources = _getTopIncomeSources();
    final payload = {
      'categories': _categoryData,
      'total_annual_income': total,
      'contributing_earners_count': _getAllContributingMembers().length,
      'main_income_source': topSources.isNotEmpty
          ? topSources[0]['title']
          : null,
      'second_income_source': topSources.length > 1
          ? topSources[1]['title']
          : null,
      'peak_months': _peakMonths.toList(),
      'shortage_months': _shortageMonths.toList(),
      'coping_activities': _copingActivities.toList(),
      'coping_other':
          _copingActivities.any((s) => s.toLowerCase().contains('other'))
          ? _j6OtherCtrl.text.trim()
          : '',
      'income_controller': _incomeController,
      'income_controller_other': _incomeController == 'Others (Specify)'
          ? _j7OtherCtrl.text.trim()
          : '',
      'income_trend': _incomeTrend,
      'income_change_reason': _incomeChangeReason,
      'income_change_reason_other': _incomeChangeReason == 'Others (Specify)'
          ? _reasonOtherCtrl.text.trim()
          : '',
    };
    widget.onAnswer(payload);
  }

  String _formatCurrency(int amount) {
    final s = amount.toString();
    if (s.length <= 3) return s;
    String result = s.substring(s.length - 3);
    int remaining = s.length - 3;
    while (remaining > 0) {
      if (remaining <= 2) {
        result = '${s.substring(0, remaining)},$result';
        break;
      } else {
        result = '${s.substring(remaining - 2, remaining)},$result';
        remaining -= 2;
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalIncome = _calculateTotalIncome();
    final membersList = _getHouseholdMembers();
    final totalEarners = _getAllContributingMembers().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header Card ──────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withAlpha(60)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.account_balance_wallet,
                color: AppTheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'J1. Income Sources of the Household',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select all applicable subcategories. Expand each category to enter annual income, contributing members, and frequency.',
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

        // ── 11 Income Categories ──────────────────────────────────────────
        ..._kIncomeCategories.map(
          (def) => _buildCategoryCard(def, membersList),
        ),

        const SizedBox(height: 16),

        // ── Total Income Summary Card ─────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: totalIncome > 0
                  ? AppTheme.primary
                  : theme.colorScheme.outlineVariant,
              width: totalIncome > 0 ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(10),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Annual Household Income',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$totalEarners earner${totalEarners == 1 ? '' : 's'} identified',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '₹ ${_formatCurrency(totalIncome)}',
                style: GoogleFonts.manrope(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: totalIncome > 0
                      ? AppTheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Automatically calculated from all completed income sources above.',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (_getTopIncomeSources().isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final top = _getTopIncomeSources();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Main Income Source: ${top[0]['title']} (₹ ${_formatCurrency(top[0]['amount'] as int)})',
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        if (top.length > 1) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Second Major Source: ${top[1]['title']} (₹ ${_formatCurrency(top[1]['amount'] as int)})',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),

        // ── Seasonal & Decision-Making Follow-ups ─────────────────────────
        _buildSeasonalAndDecisionQuestions(),
      ],
    );
  }

  Widget _buildCategoryCard(
    _IncomeCategoryDef def,
    List<Map<String, String>> membersList,
  ) {
    final theme = Theme.of(context);
    final data = _categoryData[def.key] ?? {};
    final isExpanded = _expandedCategories.contains(def.key);
    final selectedSubs = (data['subcategories'] as List?)?.cast<String>() ?? [];
    final hasSelection = selectedSubs.isNotEmpty;
    final controller = _amountControllers[def.key]!;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: hasSelection
              ? AppTheme.primary.withAlpha(120)
              : theme.colorScheme.outlineVariant,
          width: hasSelection ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          // Header / Tile
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedCategories.remove(def.key);
                } else {
                  _expandedCategories.add(def.key);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(
                    def.icon,
                    color: hasSelection
                        ? AppTheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      def.title,
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: hasSelection
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (hasSelection)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${selectedSubs.length} selected',
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),

          // Expanded Content
          if (isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select applicable subcategories:',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: def.subcategories.map((sub) {
                      final isSelected = selectedSubs.contains(sub);
                      return FilterChip(
                        label: Text(sub),
                        selected: isSelected,
                        labelStyle: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: isSelected
                              ? AppTheme.primary
                              : theme.colorScheme.onSurface,
                        ),
                        selectedColor: AppTheme.primaryContainer,
                        checkmarkColor: AppTheme.primary,
                        backgroundColor: theme.colorScheme.surface,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  final current = List<String>.from(
                                    selectedSubs,
                                  );
                                  if (val) {
                                    current.add(sub);
                                  } else {
                                    current.remove(sub);
                                  }
                                  final curMap = Map<String, dynamic>.from(
                                    _categoryData[def.key] ?? {},
                                  );
                                  curMap['subcategories'] = current;
                                  _categoryData[def.key] = curMap;
                                  _notifyChange();
                                });
                              },
                      );
                    }).toList(),
                  ),

                  if (hasSelection) ...[
                    const SizedBox(height: 16),
                    // Annual Income Field
                    Text(
                      'Annual income from this source (₹)',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: controller,
                      enabled: !widget.isReadOnly,
                      keyboardType: TextInputType.number,
                      inputFormatters: [IndianCommaInputFormatter()],
                      decoration: InputDecoration(
                        prefixIcon: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Text(
                            '₹',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        hintText: 'Enter annual amount in ₹',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: (val) {
                        final curMap = Map<String, dynamic>.from(
                          _categoryData[def.key] ?? {},
                        );
                        curMap['amount'] = stripIndianCommas(val);
                        _categoryData[def.key] = curMap;
                        _notifyChange();
                      },
                    ),

                    const SizedBox(height: 16),
                    // Contributing Members
                    Text(
                      'J2. Which household member(s) contribute to this income source?',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: membersList.map((m) {
                        final id = m['id']!;
                        final label = m['label']!;
                        final curMembers =
                            (data['members'] as List?)?.cast<String>() ?? [];
                        final isSelected = curMembers.contains(id);

                        return FilterChip(
                          label: Text(label),
                          selected: isSelected,
                          labelStyle: GoogleFonts.manrope(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? AppTheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                          selectedColor: AppTheme.primaryContainer,
                          checkmarkColor: AppTheme.primary,
                          onSelected: widget.isReadOnly
                              ? null
                              : (val) {
                                  setState(() {
                                    final updated = List<String>.from(
                                      curMembers,
                                    );
                                    if (val) {
                                      updated.add(id);
                                    } else {
                                      updated.remove(id);
                                    }
                                    final curMap = Map<String, dynamic>.from(
                                      _categoryData[def.key] ?? {},
                                    );
                                    curMap['members'] = updated;
                                    _categoryData[def.key] = curMap;
                                    _notifyChange();
                                  });
                                },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),
                    // Income Frequency
                    Text(
                      'J3. How frequently is income received from this source?',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _kIncomeFrequencies.map((freq) {
                        final rawFreqs = data['frequencies'];
                        final List<String> curFreqs = rawFreqs is List
                            ? rawFreqs.map((e) => e.toString()).toList()
                            : ((data['frequency'] is String &&
                                      (data['frequency'] as String).isNotEmpty)
                                  ? [data['frequency'] as String]
                                  : <String>[]);
                        final isSelected = curFreqs.contains(freq);

                        return FilterChip(
                          label: Text(freq),
                          selected: isSelected,
                          labelStyle: GoogleFonts.manrope(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? AppTheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                          selectedColor: AppTheme.primaryContainer,
                          checkmarkColor: AppTheme.primary,
                          onSelected: widget.isReadOnly
                              ? null
                              : (val) {
                                  setState(() {
                                    final updated = List<String>.from(curFreqs);
                                    if (val) {
                                      if (!updated.contains(freq)) {
                                        updated.add(freq);
                                      }
                                    } else {
                                      updated.remove(freq);
                                    }
                                    final curMap = Map<String, dynamic>.from(
                                      _categoryData[def.key] ?? {},
                                    );
                                    curMap['frequencies'] = updated;
                                    curMap['frequency'] = updated.isNotEmpty
                                        ? updated.join(', ')
                                        : '';
                                    _categoryData[def.key] = curMap;
                                    _notifyChange();
                                  });
                                },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSeasonalAndDecisionQuestions() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // J4 Peak Months
          Text(
            'J4. Months of peak household income',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Select all applicable months of higher cash inflow.',
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _kAllMonths.map((m) {
              final isSel = _peakMonths.contains(m);
              return FilterChip(
                label: Text(m),
                selected: isSel,
                selectedColor: AppTheme.primaryContainer,
                checkmarkColor: AppTheme.primary,
                onSelected: widget.isReadOnly
                    ? null
                    : (val) {
                        setState(() {
                          if (val) {
                            _peakMonths.add(m);
                          } else {
                            _peakMonths.remove(m);
                          }
                          _notifyChange();
                        });
                      },
              );
            }).toList(),
          ),

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),

          // J5 Shortage Months
          Text(
            'J5. Months of household income shortage / stress',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Select all applicable months with acute shortage of cash/income.',
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _kAllMonths.map((m) {
              final isSel = _shortageMonths.contains(m);
              return FilterChip(
                label: Text(m),
                selected: isSel,
                selectedColor: Colors.amber.shade100,
                checkmarkColor: Colors.amber.shade900,
                onSelected: widget.isReadOnly
                    ? null
                    : (val) {
                        setState(() {
                          if (val) {
                            _shortageMonths.add(m);
                          } else {
                            _shortageMonths.remove(m);
                          }
                          _notifyChange();
                        });
                      },
              );
            }).toList(),
          ),

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),

          // J6 Coping Activities
          Text(
            'J6. Main coping activities during low-income months',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Select up to 3 options (${_copingActivities.length}/3 selected).',
            style: GoogleFonts.manrope(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _copingActivities.length > 3
                  ? Colors.red
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _kCopingActivities.map((act) {
              final isSel = _copingActivities.contains(act);
              return FilterChip(
                label: Text(act),
                selected: isSel,
                selectedColor: AppTheme.primaryContainer,
                checkmarkColor: AppTheme.primary,
                onSelected: widget.isReadOnly
                    ? null
                    : (val) {
                        if (val && _copingActivities.length >= 3) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'You can select up to 3 coping activities.',
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                          return;
                        }
                        setState(() {
                          if (val) {
                            _copingActivities.add(act);
                          } else {
                            _copingActivities.remove(act);
                            if (act.toLowerCase().contains('other')) {
                              _copingActivities.removeWhere(
                                (s) => s.toLowerCase().contains('other'),
                              );
                              _j6OtherCtrl.clear();
                            }
                          }
                          _notifyChange();
                        });
                      },
              );
            }).toList(),
          ),
          if (_copingActivities.any(
            (s) => s.toLowerCase().contains('other'),
          )) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _j6OtherCtrl,
              readOnly: widget.isReadOnly,
              decoration: InputDecoration(
                hintText: 'Specify other coping activity',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _notifyChange(),
            ),
          ],

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),

          // J7 Income Controller
          Text(
            'J7. Control and Decision-Making over Household Income',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Who mainly controls or decides how household income is used?',
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          ..._kIncomeControllers.map((ctl) {
            final isSel = _incomeController == ctl;
            return InkWell(
              onTap: widget.isReadOnly
                  ? null
                  : () {
                      setState(() {
                        _incomeController = ctl;
                        _notifyChange();
                      });
                    },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      isSel
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: isSel ? AppTheme.primary : Colors.grey.shade500,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ctl,
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                          color: isSel
                              ? AppTheme.primary
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (_incomeController == 'Others (Specify)') ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _j7OtherCtrl,
              readOnly: widget.isReadOnly,
              decoration: InputDecoration(
                hintText: 'Specify other income controller',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _notifyChange(),
            ),
          ],

          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),

          // Income Trend over last 3 years
          Text(
            'Income Trend over the Last 3 Years',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _kIncomeTrends.map((tr) {
              final isSel = _incomeTrend == tr;
              return ChoiceChip(
                label: Text(tr),
                selected: isSel,
                selectedColor: AppTheme.primaryContainer,
                onSelected: widget.isReadOnly
                    ? null
                    : (val) {
                        setState(() {
                          _incomeTrend = val ? tr : null;
                          _notifyChange();
                        });
                      },
              );
            }).toList(),
          ),

          const SizedBox(height: 16),
          // Reason for change
          Text(
            'Main Reason for Income Change',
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
            children: _kIncomeChangeReasons.map((rsn) {
              final isSel = _incomeChangeReason == rsn;
              return ChoiceChip(
                label: Text(rsn),
                selected: isSel,
                selectedColor: AppTheme.primaryContainer,
                onSelected: widget.isReadOnly
                    ? null
                    : (val) {
                        setState(() {
                          _incomeChangeReason = val ? rsn : null;
                          _notifyChange();
                        });
                      },
              );
            }).toList(),
          ),
          if (_incomeChangeReason == 'Others (Specify)') ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _reasonOtherCtrl,
              readOnly: widget.isReadOnly,
              decoration: InputDecoration(
                hintText: 'Specify other reason',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _notifyChange(),
            ),
          ],
        ],
      ),
    );
  }
}
