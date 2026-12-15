import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import './gender_work_distribution_section_widget.dart';
import './gender_decision_making_section_widget.dart';

/// Storage keys for Section Q in surveys.responses
const String kGenderParticipationKey = 'Q-GENDER-PARTICIPATION';
const String kGenderWomenYouthKey = 'Q3-WOMEN-YOUTH';

const List<String> _kWomenActivities = [
  'Nursery / seed production',
  'Horticulture',
  'Livestock rearing',
  'Poultry',
  'Fishery',
  'Food processing / value addition',
  'Mushroom cultivation',
  'Beekeeping',
  'Handicrafts / weaving',
  'Drone/GIS Services',
  'Agro-tourism/Homestay',
  'Digital agriculture',
  'Others (Specify)',
];

const List<String> _kWomenSupport = [
  'Training / skill development',
  'Financial support / credit',
  'Equipment / machinery',
  'Raw materials',
  'Processing facilities',
  'Packaging / branding',
  'Market linkage',
  'Digital skills',
  'Mentoring / business guidance',
  'Others (Specify)',
];

const List<String> _kWomenBarriers = [
  'Lack of capital',
  'Lack of training / skills',
  'Time constraints',
  'Household responsibilities',
  'Limited mobility',
  'Lack of equipment',
  'Limited market access',
  'Digital access gap',
  'Social / family constraints',
  'Lack of land / assets',
  'Others (Specify)',
];

const List<String> _kYouthActivities = [
  'Nursery / seed production',
  'Horticulture',
  'Livestock / poultry',
  'Fishery',
  'Food processing',
  'Mushroom cultivation',
  'Beekeeping',
  'Digital agriculture',
  'Drone / GIS services',
  'Farm machinery / custom hiring',
  'E-commerce',
  'Agro-tourism',
  'Agri-business',
  'Others (Specify)',
];

const List<String> _kYouthSupport = [
  'Skill training',
  'Startup / enterprise finance',
  'Machinery / equipment',
  'Digital technology',
  'Business planning',
  'Mentoring',
  'Market linkage',
  'Processing facilities',
  'Credit / subsidy guidance',
  'Others (Specify)',
];

const List<String> _kYouthBarriers = [
  'Lack of capital',
  'Lack of technical  skills',
  'Limited market opportunities',
  'Low profitability',
  'Lack of land / assets',
  'Lack of equipment',
  'Poor digital connectivity',
  'Lack of mentoring',
  'Limited credit access',
  'Preference for non-farm employment',
  'Others (Specify)',
];

const List<String> _kMobilityLevels = [
  'Yes – independently',
  'Yes – with permission / accompaniment',
  'No',
];

const List<String> _kProductiveResources = [
  'Agricultural land',
  'Livestock',
  'Farm machinery',
  'Bank account',
  'Credit',
  'Agricultural income',
  'Enterprise assets',
];

class GenderParticipationSectionWidget extends StatefulWidget {
  final Map<String, dynamic> allAnswers;
  final void Function(String key, dynamic value) onSaveKey;
  final bool isReadOnly;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  const GenderParticipationSectionWidget({
    super.key,
    required this.allAnswers,
    required this.onSaveKey,
    this.isReadOnly = false,
    this.initialPage = 0,
    this.onPageChanged,
  });

  @override
  State<GenderParticipationSectionWidget> createState() =>
      GenderParticipationSectionWidgetState();
}

class GenderParticipationSectionWidgetState
    extends State<GenderParticipationSectionWidget> {
  int _activeTab =
      0; // 0: Q1 Work, 1: Q2 Decision & Mobility, 2: Q3 Women & Youth

  int get currentPage => _activeTab;

  void goToPage(int page) {
    setState(() => _activeTab = page.clamp(0, 2));
  }

  // Q2 extensions: mobility & resource control
  String? _marketMobility;
  String? _trainingMobility;
  final Set<String> _productiveResources = {};

  // Q3 Women & Youth state
  String? _womenInterested; // Yes / No / Maybe
  String? _womenCurrentlyInvolved; // Q3.3: Yes / No
  final Set<String> _womenActivities = {};
  final Set<String> _womenSupport = {};
  final Set<String> _womenBarriers = {};
  final Set<String> _womenMemberIds = {};

  String? _youthInterested; // Yes / No / Maybe
  String? _youthCurrentlyInvolved; // Q3.7: Yes / No
  final Set<String> _youthActivities = {};
  final Set<String> _youthSupport = {};
  final Set<String> _youthBarriers = {};
  final Set<String> _youthMemberIds = {};

  final TextEditingController _womenActOtherCtrl = TextEditingController();
  final TextEditingController _womenSupOtherCtrl = TextEditingController();
  final TextEditingController _womenBarOtherCtrl = TextEditingController();
  final TextEditingController _youthActOtherCtrl = TextEditingController();
  final TextEditingController _youthSupOtherCtrl = TextEditingController();
  final TextEditingController _youthBarOtherCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialPage.clamp(0, 2);
    _loadQ3Data();
  }

  @override
  void dispose() {
    _womenActOtherCtrl.dispose();
    _womenSupOtherCtrl.dispose();
    _womenBarOtherCtrl.dispose();
    _youthActOtherCtrl.dispose();
    _youthSupOtherCtrl.dispose();
    _youthBarOtherCtrl.dispose();
    super.dispose();
  }

  String? _parseYesNoMaybe(dynamic val) {
    if (val == true) return 'Yes';
    if (val == false) return 'No';
    if (val is String && val.isNotEmpty) return val;
    return null;
  }

  void _loadQ3Data() {
    Map<String, dynamic> raw = {};
    final src =
        widget.allAnswers[kGenderParticipationKey] ??
        widget.allAnswers[kGenderWomenYouthKey];
    if (src is Map) {
      raw = Map<String, dynamic>.from(src);
    } else if (src is String && src.isNotEmpty) {
      try {
        final decoded = jsonDecode(src);
        if (decoded is Map) raw = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    _marketMobility = raw['women_market_mobility'] as String?;
    _trainingMobility = raw['women_training_mobility'] as String?;
    _productiveResources.clear();
    if (raw['productive_resources'] is List) {
      for (final item in raw['productive_resources'] as List) {
        final s = item?.toString() ?? '';
        if (s.isNotEmpty) _productiveResources.add(s);
      }
    } else if (raw['productive_resource_controls'] is Map) {
      (raw['productive_resource_controls'] as Map).forEach((k, _) {
        final s = k.toString();
        if (s.isNotEmpty) _productiveResources.add(s);
      });
    }

    _womenInterested = _parseYesNoMaybe(raw['women_interested']);
    _womenCurrentlyInvolved = _parseYesNoMaybe(raw['women_currently_involved']);
    _loadSet(raw['women_activities'], _womenActivities, _kWomenActivities);
    _loadSet(raw['women_support'], _womenSupport, _kWomenSupport);
    _loadSet(raw['women_barriers'], _womenBarriers, _kWomenBarriers);
    _loadSet(raw['women_member_ids'], _womenMemberIds);
    _womenActOtherCtrl.text = raw['women_activities_other']?.toString() ?? '';
    _womenSupOtherCtrl.text = raw['women_support_other']?.toString() ?? '';
    _womenBarOtherCtrl.text = raw['women_barriers_other']?.toString() ?? '';

    _youthInterested = _parseYesNoMaybe(raw['youth_interested']);
    _youthCurrentlyInvolved = _parseYesNoMaybe(raw['youth_currently_involved']);
    _loadSet(raw['youth_activities'], _youthActivities, _kYouthActivities);
    _loadSet(raw['youth_support'], _youthSupport, _kYouthSupport);
    _loadSet(raw['youth_barriers'], _youthBarriers, _kYouthBarriers);
    _loadSet(raw['youth_member_ids'], _youthMemberIds);
    _youthActOtherCtrl.text = raw['youth_activities_other']?.toString() ?? '';
    _youthSupOtherCtrl.text = raw['youth_support_other']?.toString() ?? '';
    _youthBarOtherCtrl.text = raw['youth_barriers_other']?.toString() ?? '';
  }

  void _loadSet(
    dynamic source,
    Set<String> target, [
    List<String>? validOptions,
  ]) {
    target.clear();
    if (source is List) {
      for (final e in source) {
        final s = e?.toString() ?? '';
        if (s.isNotEmpty &&
            (validOptions == null || validOptions.contains(s))) {
          target.add(s);
        }
      }
    } else if (source is String && source.isNotEmpty) {
      if (validOptions == null || validOptions.contains(source)) {
        target.add(source);
      }
    }
  }

  void _notifyQ3Change() {
    if (widget.isReadOnly) return;
    final payload = {
      'women_market_mobility': _marketMobility,
      'women_training_mobility': _trainingMobility,
      'productive_resources': _productiveResources.toList(),
      'productive_resource_controls': {
        for (final r in _productiveResources) r: 'Access / control',
      },
      'women_not_applicable': !_hasAdultWoman,
      'women_interested': _womenInterested,
      'women_currently_involved': _womenCurrentlyInvolved,
      'women_activities': _womenActivities.toList(),
      if (_womenActivities.contains('Others (Specify)'))
        'women_activities_other': _womenActOtherCtrl.text.trim(),
      'women_support': _womenSupport.toList(),
      if (_womenSupport.contains('Others (Specify)'))
        'women_support_other': _womenSupOtherCtrl.text.trim(),
      'women_barriers': _womenBarriers.toList(),
      if (_womenBarriers.contains('Others (Specify)'))
        'women_barriers_other': _womenBarOtherCtrl.text.trim(),
      'women_member_ids': _womenMemberIds.toList(),
      'youth_not_applicable': !_hasEligibleYouth,
      'youth_interested': _youthInterested,
      'youth_currently_involved': _youthCurrentlyInvolved,
      'youth_activities': _youthActivities.toList(),
      if (_youthActivities.contains('Others (Specify)'))
        'youth_activities_other': _youthActOtherCtrl.text.trim(),
      'youth_support': _youthSupport.toList(),
      if (_youthSupport.contains('Others (Specify)'))
        'youth_support_other': _youthSupOtherCtrl.text.trim(),
      'youth_barriers': _youthBarriers.toList(),
      if (_youthBarriers.contains('Others (Specify)'))
        'youth_barriers_other': _youthBarOtherCtrl.text.trim(),
      'youth_member_ids': _youthMemberIds.toList(),
    };
    widget.onSaveKey(kGenderParticipationKey, payload);
  }

  List<Map<String, String>> _getEligibleMembers({required bool isYouth}) {
    final raw =
        widget.allAnswers['B8_members'] ??
        widget.allAnswers['household_members'] ??
        widget.allAnswers['b1_members'];
    final list = <Map<String, String>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final id = item['member_id']?.toString() ?? '';
          final name = item['member_name']?.toString() ?? '';
          final gender = (item['gender']?.toString() ?? '').toLowerCase();
          final age = int.tryParse(item['age']?.toString() ?? '') ?? 0;

          if (isYouth) {
            if (age >= 15 && age <= 35) {
              list.add({'id': id, 'label': '$id – $name (${age}y)'});
            }
          } else {
            if (gender.contains('female') || gender == 'f' || gender.isEmpty) {
              list.add({'id': id, 'label': '$id – $name'});
            }
          }
        }
      }
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Q Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer.withAlpha(60),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withAlpha(60)),
          ),
          child: Row(
            children: [
              const Icon(Icons.diversity_3, color: AppTheme.primary, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Section Q: Gender, Women & Youth Participation',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Work distribution (Q1), Decision-making & mobility (Q2), Women & Youth livelihoods (Q3).',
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
        const SizedBox(height: 12),

        // 3-Tab Sub-Navigation
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              _buildTabButton(0, 'Q1. Work'),
              const SizedBox(width: 6),
              _buildTabButton(1, 'Q2. Decisions'),
              const SizedBox(width: 6),
              _buildTabButton(2, 'Q3. Women & Youth'),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_activeTab == 0)
          GenderWorkDistributionSectionWidget(
            answer: widget.allAnswers[kGenderWorkDistributionKey],
            onAnswer: widget.isReadOnly
                ? (_) {}
                : (v) => widget.onSaveKey(kGenderWorkDistributionKey, v),
            isReadOnly: widget.isReadOnly,
          )
        else if (_activeTab == 1)
          Column(
            children: [
              GenderDecisionMakingSectionWidget(
                answer: widget.allAnswers['R-GENDER-DECISION-MAKING'],
                onAnswer: widget.isReadOnly
                    ? (_) {}
                    : (v) => widget.onSaveKey('R-GENDER-DECISION-MAKING', v),
                isReadOnly: widget.isReadOnly,
                showLegacySummaryCards: false,
              ),
              const SizedBox(height: 16),
              _buildMobilityAndResourcesCard(),
            ],
          )
        else
          _buildQ3WomenYouthTab(),
      ],
    );
  }

  Widget _buildTabButton(int index, String label) {
    final isSel = _activeTab == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _activeTab = index);
          widget.onPageChanged?.call(index);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: isSel ? AppTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isSel ? Colors.white : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }

  bool get _hasEligibleYouth {
    final raw =
        widget.allAnswers['B8_members'] ??
        widget.allAnswers['household_members'] ??
        widget.allAnswers['b1_members'];
    if (raw is! List || raw.isEmpty) return true;
    for (final item in raw) {
      if (item is Map) {
        final age = int.tryParse(item['age']?.toString() ?? '') ?? 0;
        if (age >= 15 && age <= 35) {
          return true;
        }
      }
    }
    return false;
  }

  bool get _hasAdultWoman {
    final raw =
        widget.allAnswers['B8_members'] ??
        widget.allAnswers['household_members'] ??
        widget.allAnswers['b1_members'];
    if (raw is! List || raw.isEmpty) return true;
    for (final item in raw) {
      if (item is Map) {
        final gender = (item['gender']?.toString() ?? '').toLowerCase();
        final age = int.tryParse(item['age']?.toString() ?? '') ?? 18;
        if ((gender.contains('female') || gender == 'f') && age >= 18) {
          return true;
        }
      }
    }
    return false;
  }

  Widget _buildMobilityAndResourcesCard() {
    if (!_hasAdultWoman) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade300),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Q2.12–Q2.14 Women\'s Mobility & Resource Control: Not applicable (no adult woman recorded in Section B1).',
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      );
    }
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'B. Women\'s access and mobility',
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ask only if an adult woman is present in the household.',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            _buildMobilityRadioBox(
              title: 'Q2.12. Women\'s independent access to markets',
              selectedValue: _marketMobility,
              onChanged: (val) {
                setState(() {
                  _marketMobility = val;
                  _notifyQ3Change();
                });
              },
            ),
            const SizedBox(height: 12),
            _buildMobilityRadioBox(
              title: 'Q2.13. Women\'s independent access to training',
              selectedValue: _trainingMobility,
              onChanged: (val) {
                setState(() {
                  _trainingMobility = val;
                  _notifyQ3Change();
                });
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Additional resource access assessment',
              style: GoogleFonts.manrope(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Q2.14. Do women have access to or control over productive resources?',
              style: GoogleFonts.manrope(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: _kProductiveResources.map((res) {
                    final isSelected = _productiveResources.contains(res);
                    return SizedBox(
                      width: itemWidth,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: widget.isReadOnly
                            ? null
                            : () {
                                setState(() {
                                  if (isSelected) {
                                    _productiveResources.remove(res);
                                  } else {
                                    _productiveResources.add(res);
                                  }
                                  _notifyQ3Change();
                                });
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                size: 20,
                                color: isSelected
                                    ? AppTheme.primary
                                    : Colors.grey.shade400,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  res,
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobilityRadioBox({
    required String title,
    required String? selectedValue,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          ..._kMobilityLevels.map((m) {
            final isSelected = selectedValue == m;
            return InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: widget.isReadOnly ? null : () => onChanged(m),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: isSelected
                          ? AppTheme.primary
                          : Colors.grey.shade400,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        m,
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: Colors.black87,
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
    );
  }

  Widget _buildNotApplicableCard(String text) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _buildQ3WomenYouthTab() {
    final womenMembers = _getEligibleMembers(isYouth: false);
    final youthMembers = _getEligibleMembers(isYouth: true);

    return Column(
      children: [
        if (!_hasAdultWoman)
          _buildNotApplicableCard(
            'Q3(a). Women\'s Participation: Not applicable (no adult woman recorded in Section B1).',
          )
        else
          _buildGroupAspirationCard(
            title: 'Q3(a). Women\'s Livelihood Aspirations & Barriers',
            icon: Icons.woman_outlined,
            interestPrompt:
                'Q3.1. Are women in the household interested in starting or expanding an agricultural/allied enterprise?',
            interested: _womenInterested,
            onInterestedChanged: (val) => _womenInterested = val,
            involvedPrompt:
                'Q3.3. Are women currently involved in any income-generating enterprise?',
            currentlyInvolved: _womenCurrentlyInvolved,
            onInvolvedChanged: (val) => _womenCurrentlyInvolved = val,
            members: womenMembers,
            selectedMembers: _womenMemberIds,
            activityLabel: 'Q3.2. Preferred enterprise activities:',
            activityOptions: _kWomenActivities,
            activities: _womenActivities,
            activityOtherCtrl: _womenActOtherCtrl,
            supportLabel: 'Q3.4. Support required by women (select up to 3):',
            supportOptions: _kWomenSupport,
            support: _womenSupport,
            supportOtherCtrl: _womenSupOtherCtrl,
            barriersLabel:
                'Q3.9. Major barriers limiting women\'s participation (select up to 3):',
            barrierOptions: _kWomenBarriers,
            barriers: _womenBarriers,
            barriersOtherCtrl: _womenBarOtherCtrl,
          ),
        const SizedBox(height: 16),
        if (widget.allAnswers['D3b_enterprises'] is Map &&
            (widget.allAnswers['D3b_enterprises'] as Map).isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer.withAlpha(45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.primary.withAlpha(60)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Linked Household Enterprises (from Section D3b)',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: (widget.allAnswers['D3b_enterprises'] as Map).values
                      .whereType<Map>()
                      .map(
                        (e) => Chip(
                          label: Text(
                            '${e['enterprise'] ?? e['category']} (${e['status'] ?? ''})',
                            style: GoogleFonts.manrope(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (!_hasEligibleYouth)
          _buildNotApplicableCard(
            'Q3(b). Youth Participation: Not applicable (no eligible youth aged 15–35 recorded in Section B1).',
          )
        else
          _buildGroupAspirationCard(
            title: 'Q3(b). Youth (15–35 yrs) Livelihood Aspirations & Barriers',
            icon: Icons.school_outlined,
            interestPrompt:
                'Q3.5. Are youth in the household interested in agriculture/allied enterprises?',
            interested: _youthInterested,
            onInterestedChanged: (val) => _youthInterested = val,
            involvedPrompt:
                'Q3.7. Are youth currently involved in agriculture/allied enterprises?',
            currentlyInvolved: _youthCurrentlyInvolved,
            onInvolvedChanged: (val) => _youthCurrentlyInvolved = val,
            members: youthMembers,
            selectedMembers: _youthMemberIds,
            activityLabel: 'Q3.6. Preferred enterprise activities:',
            activityOptions: _kYouthActivities,
            activities: _youthActivities,
            activityOtherCtrl: _youthActOtherCtrl,
            supportLabel: 'Q3.8. Support required by youth (select up to 3):',
            supportOptions: _kYouthSupport,
            support: _youthSupport,
            supportOtherCtrl: _youthSupOtherCtrl,
            barriersLabel:
                'Q3.10. Major barriers limiting youth participation (select up to 3):',
            barrierOptions: _kYouthBarriers,
            barriers: _youthBarriers,
            barriersOtherCtrl: _youthBarOtherCtrl,
          ),
      ],
    );
  }

  Widget _buildGroupAspirationCard({
    required String title,
    required IconData icon,
    required String interestPrompt,
    required String? interested,
    required void Function(String) onInterestedChanged,
    required String involvedPrompt,
    required String? currentlyInvolved,
    required void Function(String) onInvolvedChanged,
    required List<Map<String, String>> members,
    required Set<String> selectedMembers,
    required String activityLabel,
    required List<String> activityOptions,
    required Set<String> activities,
    required TextEditingController activityOtherCtrl,
    required String supportLabel,
    required List<String> supportOptions,
    required Set<String> support,
    required TextEditingController supportOtherCtrl,
    required String barriersLabel,
    required List<String> barrierOptions,
    required Set<String> barriers,
    required TextEditingController barriersOtherCtrl,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
            Text(
              interestPrompt,
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['Yes', 'No', 'Maybe'].map((opt) {
                return ChoiceChip(
                  label: Text(opt),
                  selected: interested == opt,
                  selectedColor: AppTheme.primaryContainer,
                  onSelected: widget.isReadOnly
                      ? null
                      : (_) => setState(() {
                          onInterestedChanged(opt);
                          _notifyQ3Change();
                        }),
                );
              }).toList(),
            ),
            if (members.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Link participating household members (from Section B1):',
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
                    selected: selectedMembers.contains(id),
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: widget.isReadOnly
                        ? null
                        : (v) => setState(() {
                            if (v) {
                              selectedMembers.add(id);
                            } else {
                              selectedMembers.remove(id);
                            }
                            _notifyQ3Change();
                          }),
                  );
                }).toList(),
              ),
            ],
            if (interested == 'Yes' || interested == 'Maybe') ...[
              const SizedBox(height: 14),
              _buildLimitedMultiChips(
                activityLabel,
                activityOptions,
                activities,
                maxCount: null,
                otherCtrl: activityOtherCtrl,
                otherHint: 'Specify other activity',
              ),
              const SizedBox(height: 14),
              _buildLimitedMultiChips(
                supportLabel,
                supportOptions,
                support,
                maxCount: 3,
                otherCtrl: supportOtherCtrl,
                otherHint: 'Specify other support',
              ),
            ],
            const SizedBox(height: 14),
            Text(
              involvedPrompt,
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['Yes', 'No'].map((opt) {
                return ChoiceChip(
                  label: Text(opt),
                  selected: currentlyInvolved == opt,
                  selectedColor: AppTheme.primaryContainer,
                  onSelected: widget.isReadOnly
                      ? null
                      : (_) => setState(() {
                          onInvolvedChanged(opt);
                          _notifyQ3Change();
                        }),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            _buildLimitedMultiChips(
              barriersLabel,
              barrierOptions,
              barriers,
              maxCount: 3,
              otherCtrl: barriersOtherCtrl,
              otherHint: 'Specify other barrier',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLimitedMultiChips(
    String label,
    List<String> options,
    Set<String> target, {
    int? maxCount,
    TextEditingController? otherCtrl,
    String otherHint = 'Please specify',
  }) {
    final selectedCount = options.where(target.contains).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (maxCount != null)
              Text(
                '$selectedCount/$maxCount',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selectedCount >= maxCount
                      ? AppTheme.primary
                      : Colors.grey.shade600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((opt) {
            final isSel = target.contains(opt);
            return FilterChip(
              label: Text(opt, style: GoogleFonts.manrope(fontSize: 11)),
              selected: isSel,
              selectedColor: AppTheme.primaryContainer,
              onSelected: widget.isReadOnly
                  ? null
                  : (val) {
                      if (val &&
                          maxCount != null &&
                          selectedCount >= maxCount) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'You can select up to $maxCount options.',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                        return;
                      }
                      setState(() {
                        target.removeWhere((item) => !options.contains(item));
                        if (val) {
                          target.add(opt);
                        } else {
                          target.remove(opt);
                        }
                        _notifyQ3Change();
                      });
                    },
            );
          }).toList(),
        ),
        if (otherCtrl != null && target.contains('Others (Specify)')) ...[
          const SizedBox(height: 8),
          TextField(
            controller: otherCtrl,
            readOnly: widget.isReadOnly,
            decoration: InputDecoration(
              hintText: otherHint,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: (_) => _notifyQ3Change(),
          ),
        ],
      ],
    );
  }
}
