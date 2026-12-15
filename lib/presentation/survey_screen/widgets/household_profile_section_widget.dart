import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/utils/indian_currency_formatter.dart';
import '../../../theme/app_theme.dart';

/// Data model representing a single household member record for Section B8.
class HouseholdMemberRecord {
  final String memberId;
  String memberName;
  int age;
  String gender; // Male | Female | Transgender
  String relationToHead;
  String? relationOther;

  // Education
  String educationLevel;
  String? educationLevelOther;
  String presentEducationStatus; // Pursuing | Not pursuing
  bool isDropout;
  String? ageAtDropout; // <15 | 15–20 | 20–25 | 25 and above
  List<String> dropoutReasons;
  String? dropoutReasonOther;
  bool? willingToContinue;
  List<String> supportNeeded;
  String? supportNeededOther;

  // Primary Occupation
  String primaryOccupation;
  List<String>
  farmingActivities; // Agriculture, Horticulture, Livestock, Fishery
  List<String> notWorkingReasons; // Age, Health, Searching job

  // Migration
  String
  migrationStatus; // Current migrant | Returned migrant | Migrates periodically | Not migrated / living in village
  String? placeOfMigration;
  String? destinationText;
  String? migrationReason;
  String? migrationReasonOther;
  String? durationAway;
  String? returnFrequency;
  String? returnFrequencyOther;
  bool? contributesIncome;
  String? annualContribution;

  // Secondary Skills
  List<String> secondarySkills;
  String? skillFrequency;
  List<String> skillMonths;
  String?
  skillProficiency; // Basic | Moderate | Advanced | Master or traditional expert
  List<String> commercialSupportNeeded;
  Map<String, Map<String, dynamic>> skillDetails;

  HouseholdMemberRecord({
    required this.memberId,
    this.memberName = '',
    this.age = 0,
    this.gender = 'Male',
    this.relationToHead = 'Head',
    this.relationOther,
    this.educationLevel = 'No formal education',
    this.educationLevelOther,
    this.presentEducationStatus = 'Not pursuing',
    this.isDropout = false,
    this.ageAtDropout,
    List<String>? dropoutReasons,
    this.dropoutReasonOther,
    this.willingToContinue,
    List<String>? supportNeeded,
    this.supportNeededOther,
    this.primaryOccupation = 'Farming',
    List<String>? farmingActivities,
    List<String>? notWorkingReasons,
    this.migrationStatus = 'Not migrated / living in village',
    this.placeOfMigration,
    this.destinationText,
    this.migrationReason,
    this.migrationReasonOther,
    this.durationAway,
    this.returnFrequency,
    this.returnFrequencyOther,
    this.contributesIncome,
    this.annualContribution,
    List<String>? secondarySkills,
    this.skillFrequency,
    List<String>? skillMonths,
    this.skillProficiency,
    List<String>? commercialSupportNeeded,
    Map<String, Map<String, dynamic>>? skillDetails,
  }) : dropoutReasons = dropoutReasons ?? [],
       supportNeeded = supportNeeded ?? [],
       farmingActivities = farmingActivities ?? [],
       notWorkingReasons = notWorkingReasons ?? [],
       secondarySkills = secondarySkills ?? [],
       skillMonths = skillMonths ?? [],
       commercialSupportNeeded = commercialSupportNeeded ?? [],
       skillDetails = skillDetails ?? {};

  Map<String, dynamic> toJson() => {
    'member_id': memberId,
    'member_name': memberName,
    'age': age,
    'gender': gender,
    'relation_to_head': relationToHead,
    if (relationOther != null && relationOther!.isNotEmpty)
      'relation_other': relationOther,
    'education_level': educationLevel,
    if (educationLevelOther != null && educationLevelOther!.isNotEmpty)
      'education_level_other': educationLevelOther,
    'present_education_status': presentEducationStatus,
    'is_dropout': isDropout,
    'age_at_dropout': ageAtDropout,
    'dropout_reasons': dropoutReasons,
    'dropout_reason_other': dropoutReasonOther,
    'willing_to_continue': willingToContinue,
    'support_needed': supportNeeded,
    'support_needed_other': supportNeededOther,
    'primary_occupation': primaryOccupation,
    'farming_activities': farmingActivities,
    'not_working_reasons': notWorkingReasons,
    'migration_status': migrationStatus,
    'place_of_migration': placeOfMigration,
    'destination_text': destinationText,
    'migration_reason': migrationReason,
    if (migrationReasonOther != null && migrationReasonOther!.isNotEmpty)
      'migration_reason_other': migrationReasonOther,
    'duration_away': durationAway,
    'return_frequency': returnFrequency,
    if (returnFrequencyOther != null && returnFrequencyOther!.isNotEmpty)
      'return_frequency_other': returnFrequencyOther,
    'contributes_income': contributesIncome,
    'annual_contribution': annualContribution,
    'secondary_skills': secondarySkills,
    'skill_frequency': skillFrequency,
    'skill_months': skillMonths,
    'skill_proficiency': skillProficiency,
    'commercial_support_needed': commercialSupportNeeded,
    'skill_details': skillDetails,
  };

  factory HouseholdMemberRecord.fromJson(Map<String, dynamic> json) {
    return HouseholdMemberRecord(
      memberId: json['member_id'] as String? ?? '01',
      memberName: json['member_name'] as String? ?? '',
      age: json['age'] is int
          ? json['age'] as int
          : int.tryParse(json['age']?.toString() ?? '0') ?? 0,
      gender: json['gender'] as String? ?? 'Male',
      relationToHead: json['relation_to_head'] as String? ?? 'Head',
      relationOther: json['relation_other'] as String?,
      educationLevel:
          json['education_level'] as String? ?? 'No formal education',
      educationLevelOther: json['education_level_other'] as String?,
      presentEducationStatus:
          json['present_education_status'] as String? ?? 'Not pursuing',
      isDropout: json['is_dropout'] as bool? ?? false,
      ageAtDropout: json['age_at_dropout'] as String?,
      dropoutReasons: (json['dropout_reasons'] as List?)?.cast<String>() ?? [],
      dropoutReasonOther: json['dropout_reason_other'] as String?,
      willingToContinue: json['willing_to_continue'] as bool?,
      supportNeeded: (json['support_needed'] as List?)?.cast<String>() ?? [],
      supportNeededOther: json['support_needed_other'] as String?,
      primaryOccupation: json['primary_occupation'] as String? ?? 'Farming',
      farmingActivities:
          (json['farming_activities'] as List?)?.cast<String>() ?? [],
      notWorkingReasons:
          (json['not_working_reasons'] as List?)?.cast<String>() ?? [],
      migrationStatus:
          json['migration_status'] as String? ??
          'Not migrated / living in village',
      placeOfMigration: json['place_of_migration'] as String?,
      destinationText: json['destination_text'] as String?,
      migrationReason: json['migration_reason'] as String?,
      migrationReasonOther: json['migration_reason_other'] as String?,
      durationAway: json['duration_away'] as String?,
      returnFrequency: json['return_frequency'] as String?,
      returnFrequencyOther: json['return_frequency_other'] as String?,
      contributesIncome: json['contributes_income'] as bool?,
      annualContribution: json['annual_contribution'] as String?,
      secondarySkills:
          (json['secondary_skills'] as List?)?.cast<String>() ?? [],
      skillFrequency: json['skill_frequency'] as String?,
      skillMonths: (json['skill_months'] as List?)?.cast<String>() ?? [],
      skillProficiency: json['skill_proficiency'] as String?,
      commercialSupportNeeded:
          (json['commercial_support_needed'] as List?)?.cast<String>() ?? [],
      skillDetails: json['skill_details'] is Map
          ? (json['skill_details'] as Map).map(
              (k, v) => MapEntry(
                k.toString(),
                v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{},
              ),
            )
          : {},
    );
  }
}

class HouseholdProfileSectionWidget extends StatefulWidget {
  final String householdId;
  final Map<String, dynamic> initialAnswers;
  final ValueChanged<Map<String, dynamic>> onSave;
  final bool isReadOnly;

  const HouseholdProfileSectionWidget({
    super.key,
    required this.householdId,
    required this.initialAnswers,
    required this.onSave,
    this.isReadOnly = false,
  });

  @override
  State<HouseholdProfileSectionWidget> createState() =>
      HouseholdProfileSectionWidgetState();
}

class HouseholdProfileSectionWidgetState
    extends State<HouseholdProfileSectionWidget> {
  final _formKey = GlobalKey<FormState>();
  int? _expandedMemberIndex;

  // B1: Household Type
  String? _householdType;
  final List<String> _householdTypes = ['Nuclear', 'Joint', 'Single-person'];

  // B2: Household Head Status
  String? _headStatus;
  final List<String> _headStatuses = [
    'Male-headed',
    'Female-headed',
    'Jointly headed',
  ];

  // B3: Type of House
  String? _houseType;
  final List<String> _houseTypes = ['Kutcha', 'Semi-pucca', 'Pucca'];

  // B4: Religion
  String? _religion;
  final List<String> _religions = [
    'Hindu',
    'Christian',
    'Buddhist',
    'Muslim',
    'Other religion (specify)',
    'Does not follow any religion',
    'Prefer not to answer',
  ];
  late TextEditingController _religionOtherController;

  // B5: Social Category
  String? _socialCategory;
  final List<String> _socialCategories = [
    'OBC',
    'General',
    'SC',
    'ST',
    'Others (Specify)',
    'Prefer not to answer',
  ];
  late TextEditingController _socialCategoryOtherController;

  // B6: Tribe / Ethnic Group
  late TextEditingController _tribeController;

  // B7: Family Size Breakdown
  late TextEditingController _adultMaleController;
  late TextEditingController _adultFemaleController;
  late TextEditingController _childMaleController;
  late TextEditingController _childFemaleController;

  // B8: Repeatable Member Records
  List<HouseholdMemberRecord> _members = [];

  @override
  void initState() {
    super.initState();
    final ans = widget.initialAnswers;

    _householdType =
        ans['B1_household_type'] as String? ??
        ans['B-03'] as String? ??
        'Nuclear';
    _headStatus = ans['B2_head_status'] as String? ?? 'Male-headed';
    _houseType =
        ans['B3_house_type'] as String? ??
        ans['B-04'] as String? ??
        'Semi-pucca';

    _religion = ans['B4_religion'] as String? ?? 'Hindu';
    _religionOtherController = TextEditingController(
      text: ans['B4_religion_other'] as String? ?? '',
    );

    final rawSocial = ans['B5_social_category'] as String? ?? 'ST';
    _socialCategory = rawSocial.toLowerCase().startsWith('other')
        ? 'Others (Specify)'
        : rawSocial;
    _socialCategoryOtherController = TextEditingController(
      text: ans['B5_social_category_other'] as String? ?? '',
    );

    _tribeController = TextEditingController(
      text: ans['B6_tribe'] as String? ?? ans['B-02'] as String? ?? '',
    );

    _adultMaleController = TextEditingController(
      text: (ans['B7_adult_male'] ?? ans['adult_male'] ?? '1').toString(),
    );
    _adultFemaleController = TextEditingController(
      text: (ans['B7_adult_female'] ?? ans['adult_female'] ?? '1').toString(),
    );
    _childMaleController = TextEditingController(
      text: (ans['B7_child_male'] ?? ans['child_male'] ?? '0').toString(),
    );
    _childFemaleController = TextEditingController(
      text: (ans['B7_child_female'] ?? ans['child_female'] ?? '0').toString(),
    );

    // Load members
    final rawMembers = ans['B8_members'] ?? ans['household_members'];
    if (rawMembers is List && rawMembers.isNotEmpty) {
      _members = rawMembers
          .map(
            (m) => HouseholdMemberRecord.fromJson(
              m is Map ? Map<String, dynamic>.from(m) : {},
            ),
          )
          .toList();
    } else {
      // Default: generate 1 head member with household name if available
      final hhName =
          ans['A3_respondent_name'] as String? ?? ans['A-01'] as String? ?? '';
      _members = [
        HouseholdMemberRecord(
          memberId: '${widget.householdId}-01',
          memberName: hhName,
          age: 35,
          gender: 'Male',
          relationToHead: 'Head',
        ),
      ];
    }
  }

  @override
  void dispose() {
    _religionOtherController.dispose();
    _socialCategoryOtherController.dispose();
    _tribeController.dispose();
    _adultMaleController.dispose();
    _adultFemaleController.dispose();
    _childMaleController.dispose();
    _childFemaleController.dispose();
    super.dispose();
  }

  int get _calculatedFamilySize {
    final am = int.tryParse(_adultMaleController.text.trim()) ?? 0;
    final af = int.tryParse(_adultFemaleController.text.trim()) ?? 0;
    final cm = int.tryParse(_childMaleController.text.trim()) ?? 0;
    final cf = int.tryParse(_childFemaleController.text.trim()) ?? 0;
    return am + af + cm + cf;
  }

  void _notifyParent() {
    final totalSize = _calculatedFamilySize;

    final map = <String, dynamic>{
      'B1_household_type': _householdType,
      'B2_head_status': _headStatus,
      'B3_house_type': _houseType,
      'B4_religion': _religion,
      'B4_religion_other': _religion == 'Other religion (specify)'
          ? _religionOtherController.text.trim()
          : null,
      'B5_social_category': _socialCategory,
      'B5_social_category_other': _socialCategory == 'Others (Specify)'
          ? _socialCategoryOtherController.text.trim()
          : null,
      'B6_tribe': _tribeController.text.trim(),
      'B7_family_size': totalSize,
      'B7_adult_male': int.tryParse(_adultMaleController.text.trim()) ?? 0,
      'B7_adult_female': int.tryParse(_adultFemaleController.text.trim()) ?? 0,
      'B7_child_male': int.tryParse(_childMaleController.text.trim()) ?? 0,
      'B7_child_female': int.tryParse(_childFemaleController.text.trim()) ?? 0,
      'B8_members': _members.map((m) => m.toJson()).toList(),

      // Backward compatibility keys
      'B-01': totalSize.toString(),
      'B-02': _tribeController.text.trim(),
      'B-03': _householdType,
      'B-04': _houseType,
      'household_members': _members.map((m) => m.toJson()).toList(),
    };

    // Also populate legacy member keys if members exist
    for (int i = 0; i < _members.length; i++) {
      final m = _members[i];
      final prefix = 'B1_M${i + 1}';
      map['${prefix}_NAME'] = m.memberName;
      map['${prefix}_AGE'] = m.age.toString();
      map['${prefix}_GENDER'] = m.gender;
      map['${prefix}_RELATIONSHIP'] = m.relationToHead;
      map['${prefix}_EDUCATION'] = m.educationLevel;
      map['${prefix}_OCCUPATION'] = m.primaryOccupation;
      map['${prefix}_LIVING_STATUS'] =
          m.migrationStatus == 'Not migrated / living in village'
          ? 'yes'
          : 'no';
    }

    widget.onSave(map);
  }

  bool validateAndSave() {
    final isValid = _formKey.currentState?.validate() ?? true;
    _notifyParent();
    return isValid;
  }

  void saveData() {
    _notifyParent();
  }

  void _addMember() {
    if (widget.isReadOnly) return;
    final nextNum = (_members.length + 1).toString().padLeft(2, '0');
    final newMember = HouseholdMemberRecord(
      memberId: '${widget.householdId}-$nextNum',
      memberName: '',
      age: 25,
      gender: 'Male',
      relationToHead: 'Son or daughter',
    );
    setState(() {
      _members.add(newMember);
      _expandedMemberIndex = _members.length - 1;
    });
    _notifyParent();
  }

  void _editMember(int index) {
    if (widget.isReadOnly) return;
    setState(() {
      _expandedMemberIndex = _expandedMemberIndex == index ? null : index;
    });
  }

  void _deleteMember(int index) {
    if (widget.isReadOnly) return;
    setState(() {
      _members.removeAt(index);
    });
    _notifyParent();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHouseholdProfileCard(theme),
          const SizedBox(height: 16),
          _buildFamilySizeCard(theme),
          const SizedBox(height: 16),
          _buildMembersCard(theme),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _cardContainer({
    required ThemeData theme,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(40)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          child,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(ThemeData theme, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.manrope(fontSize: 13, color: Colors.grey.shade500),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: theme.colorScheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.colorScheme.outline.withAlpha(80)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.colorScheme.outline.withAlpha(80)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );
  }

  Widget _label(String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.manrope(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildHouseholdProfileCard(ThemeData theme) {
    return _cardContainer(
      theme: theme,
      title: 'B1–B6: Household Structure & Demographics',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // B1: Household Type
          _label('B1. Household Type *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _householdType,
            decoration: _inputDecoration(theme, 'Select Household Type'),
            items: _householdTypes.map((t) {
              return DropdownMenuItem(
                value: t,
                child: Text(t, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _householdType = val);
                    _notifyParent();
                  },
          ),
          const SizedBox(height: 14),

          // B2: Household Head Status
          _label('B2. Household Head Status *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _headStatus,
            decoration: _inputDecoration(theme, 'Select Head Status'),
            items: _headStatuses.map((s) {
              return DropdownMenuItem(
                value: s,
                child: Text(s, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _headStatus = val);
                    _notifyParent();
                  },
          ),
          const SizedBox(height: 14),

          // B3: Type of House
          _label('B3. Type of House *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _houseType,
            decoration: _inputDecoration(theme, 'Select Type of House'),
            items: _houseTypes.map((h) {
              return DropdownMenuItem(
                value: h,
                child: Text(h, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _houseType = val);
                    _notifyParent();
                  },
          ),
          const SizedBox(height: 14),

          // B4: Religion of Household
          _label('B4. Religion of Household *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _religion,
            decoration: _inputDecoration(theme, 'Select Religion'),
            items: _religions.map((r) {
              return DropdownMenuItem(
                value: r,
                child: Text(r, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _religion = val);
                    _notifyParent();
                  },
          ),
          if (_religion == 'Other religion (specify)') ...[
            const SizedBox(height: 8),
            TextFormField(
              controller: _religionOtherController,
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(theme, 'Specify religion'),
              onChanged: (_) => _notifyParent(),
            ),
          ],
          const SizedBox(height: 14),

          // B5: Social Category
          _label('B5. Social Category *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _socialCategory,
            decoration: _inputDecoration(theme, 'Select Social Category'),
            items: _socialCategories.map((c) {
              return DropdownMenuItem(
                value: c,
                child: Text(c, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _socialCategory = val);
                    _notifyParent();
                  },
          ),
          if (_socialCategory == 'Others (Specify)') ...[
            const SizedBox(height: 8),
            TextFormField(
              controller: _socialCategoryOtherController,
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(theme, 'Specify category'),
              onChanged: (_) => _notifyParent(),
            ),
          ],
          const SizedBox(height: 14),

          // B6: Tribe / Ethnic Group
          _label(
            'B6. Tribe / Ethnic Group (e.g., Adi, Monpa, Tagin, Galo)',
            theme,
          ),
          TextFormField(
            controller: _tribeController,
            readOnly: widget.isReadOnly,
            textCapitalization: TextCapitalization.words,
            decoration: _inputDecoration(theme, 'Enter Tribe / Community name'),
            onChanged: (_) => _notifyParent(),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilySizeCard(ThemeData theme) {
    final total = _calculatedFamilySize;

    return _cardContainer(
      theme: theme,
      title: 'B7: Family Size Breakdown (Linked to Member Records)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.people_alt_outlined,
                  color: AppTheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Total Family Size: $total members',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_members.length} records added',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _members.length == total
                        ? Colors.green.shade700
                        : Colors.orange.shade800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Adult Male & Female
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Adults: Male', theme),
                    TextFormField(
                      controller: _adultMaleController,
                      readOnly: widget.isReadOnly,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _inputDecoration(theme, '0'),
                      onChanged: (_) {
                        setState(() {});
                        _notifyParent();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Adults: Female', theme),
                    TextFormField(
                      controller: _adultFemaleController,
                      readOnly: widget.isReadOnly,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _inputDecoration(theme, '0'),
                      onChanged: (_) {
                        setState(() {});
                        _notifyParent();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Children Male & Female
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Children: Male', theme),
                    TextFormField(
                      controller: _childMaleController,
                      readOnly: widget.isReadOnly,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _inputDecoration(theme, '0'),
                      onChanged: (_) {
                        setState(() {});
                        _notifyParent();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Children: Female', theme),
                    TextFormField(
                      controller: _childFemaleController,
                      readOnly: widget.isReadOnly,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _inputDecoration(theme, '0'),
                      onChanged: (_) {
                        setState(() {});
                        _notifyParent();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, ThemeData theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: GoogleFonts.manrope(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildMembersCard(ThemeData theme) {
    final totalMales = _members
        .where((m) => m.gender.toLowerCase() == 'male')
        .length;
    final totalFemales = _members
        .where((m) => m.gender.toLowerCase() == 'female')
        .length;
    final totalChildren = _members.where((m) => m.age > 0 && m.age < 18).length;
    final adultMales = _members
        .where((m) => m.gender.toLowerCase() == 'male' && m.age >= 18)
        .length;
    final adultFemales = _members
        .where((m) => m.gender.toLowerCase() == 'female' && m.age >= 18)
        .length;
    final childMales = _members
        .where((m) => m.gender.toLowerCase() == 'male' && m.age < 18)
        .length;
    final childFemales = _members
        .where((m) => m.gender.toLowerCase() == 'female' && m.age < 18)
        .length;
    final b7AdultM = int.tryParse(_adultMaleController.text.trim()) ?? 0;
    final b7AdultF = int.tryParse(_adultFemaleController.text.trim()) ?? 0;
    final b7ChildM = int.tryParse(_childMaleController.text.trim()) ?? 0;
    final b7ChildF = int.tryParse(_childFemaleController.text.trim()) ?? 0;
    final hasBreakdownMismatch =
        _members.isNotEmpty &&
        (adultMales != b7AdultM ||
            adultFemales != b7AdultF ||
            childMales != b7ChildM ||
            childFemales != b7ChildF);
    final targetSize = _calculatedFamilySize;

    return _cardContainer(
      theme: theme,
      title: 'B8: Member-Level Repeatable Records',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Live Roster Summary Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer.withAlpha(50),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.primary.withAlpha(40)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  'Total Members',
                  '${_members.length}${targetSize > 0 ? " / $targetSize" : ""}',
                  theme,
                ),
                _buildSummaryItem('Males', '$totalMales', theme),
                _buildSummaryItem('Females', '$totalFemales', theme),
                _buildSummaryItem('Children (<18)', '$totalChildren', theme),
              ],
            ),
          ),
          if (hasBreakdownMismatch) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Colors.orange.shade800,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'B7 vs B8.1 mismatch: B7 lists $b7AdultM Adult M, $b7AdultF Adult F, $b7ChildM Child M, $b7ChildF Child F — added members have $adultMales Adult M, $adultFemales Adult F, $childMales Child M, $childFemales Child F.',
                      style: GoogleFonts.manrope(
                        fontSize: 11.5,
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Individual records for every household member',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (!widget.isReadOnly)
                FilledButton.icon(
                  onPressed: _addMember,
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                  label: const Text('Add Member'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    textStyle: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          if (_members.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    Icon(
                      Icons.group_outlined,
                      size: 40,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No members recorded yet.\nClick "Add Member" to record household members.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _members.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final m = _members[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outline.withAlpha(50),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppTheme.primary.withAlpha(30),
                        child: Text(
                          (index + 1).toString(),
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    m.memberName.isNotEmpty
                                        ? m.memberName
                                        : 'Member ${index + 1}',
                                    style: GoogleFonts.manrope(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    m.memberId,
                                    style: GoogleFonts.manrope(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.blue.shade800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                _badge(
                                  '${m.age} yrs',
                                  Colors.grey.shade700,
                                  Colors.grey.shade100,
                                ),
                                _badge(
                                  m.gender,
                                  Colors.teal.shade800,
                                  Colors.teal.shade50,
                                ),
                                _badge(
                                  m.relationToHead,
                                  Colors.purple.shade800,
                                  Colors.purple.shade50,
                                ),
                                _badge(
                                  m.educationLevel,
                                  Colors.indigo.shade800,
                                  Colors.indigo.shade50,
                                ),
                                _badge(
                                  m.primaryOccupation,
                                  Colors.amber.shade900,
                                  Colors.amber.shade50,
                                ),
                                if (m.migrationStatus !=
                                    'Not migrated / living in village')
                                  _badge(
                                    'Migrant',
                                    Colors.red.shade800,
                                    Colors.red.shade50,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (!widget.isReadOnly) ...[
                        IconButton(
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: Colors.blue,
                          ),
                          onPressed: () => _editMember(index),
                          tooltip: 'Edit Member',
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          onPressed: () {
                            if (_expandedMemberIndex == index) {
                              _expandedMemberIndex = null;
                            }
                            _deleteMember(index);
                          },
                          tooltip: 'Delete Member',
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          if (_expandedMemberIndex != null &&
              _expandedMemberIndex! < _members.length &&
              !widget.isReadOnly) ...[
            const SizedBox(height: 12),
            _MemberFormDialog(
              key: ValueKey('inline_member_$_expandedMemberIndex'),
              member: _members[_expandedMemberIndex!],
              householdId: widget.householdId,
              inline: true,
              onCancelInline: () => setState(() => _expandedMemberIndex = null),
              onSave: (savedMember) {
                setState(() {
                  _members[_expandedMemberIndex!] = savedMember;
                  _expandedMemberIndex = null;
                });
                _notifyParent();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _badge(String text, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: GoogleFonts.manrope(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Member Add / Edit Modal Dialog
// ─────────────────────────────────────────────────────────────────────────────

class _MemberFormDialog extends StatefulWidget {
  final HouseholdMemberRecord member;
  final String householdId;
  final ValueChanged<HouseholdMemberRecord> onSave;
  final bool inline;
  final VoidCallback? onCancelInline;

  const _MemberFormDialog({
    super.key,
    required this.member,
    required this.householdId,
    required this.onSave,
    this.inline = false,
    this.onCancelInline,
  });

  @override
  State<_MemberFormDialog> createState() => _MemberFormDialogState();
}

class _MemberFormDialogState extends State<_MemberFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late String _gender;
  late String _relation;
  late TextEditingController _relationOtherController;

  // Education
  late String _educationLevel;
  late TextEditingController _educationOtherController;
  late String _presentEducationStatus;
  late bool _isDropout;
  String? _ageAtDropout;
  late List<String> _dropoutReasons;
  late TextEditingController _dropoutReasonOtherController;
  bool? _willingToContinue;
  late List<String> _supportNeeded;
  late TextEditingController _supportOtherController;

  // Primary Occupation
  late String _primaryOccupation;
  late List<String> _farmingActivities;
  late List<String> _notWorkingReasons;

  // Migration
  late String _migrationStatus;
  String? _placeOfMigration;
  late TextEditingController _destinationController;
  String? _migrationReason;
  late TextEditingController _migrationReasonOtherController;
  String? _durationAway;
  String? _returnFrequency;
  late TextEditingController _returnFrequencyOtherController;
  bool? _contributesIncome;
  late TextEditingController _annualContributionController;

  // Secondary Skills
  late List<String> _secondarySkills;
  String? _skillFrequency;
  late List<String> _skillMonths;
  String? _skillProficiency;
  late List<String> _commercialSupport;
  late Map<String, Map<String, dynamic>> _skillDetails;

  final List<String> _genders = ['Male', 'Female', 'Transgender'];
  final List<String> _relations = [
    'Head',
    'Spouse',
    'Son or daughter',
    'Parent',
    'Sibling',
    'In laws',
    'Blood Relatives',
    'Guardian',
    'Others (Specify)',
  ];
  final List<String> _educationLevels = [
    'No formal education',
    'Read and write',
    'Primary school (1-5)',
    'Secondary school (6-10)',
    'Higher secondary (11-12)',
    'ITI or vocational',
    'Diploma',
    'Graduate',
    'Postgraduate',
    'PhD',
    'Others (Specify)',
  ];
  final List<String> _dropoutAgeBands = [
    '<15',
    '15–20',
    '20–25',
    '25 and above',
  ];
  final List<String> _allDropoutReasons = [
    'Not interested',
    'Family financial difficulty',
    'No suitable school nearby',
    'Transportation',
    'Health',
    'Family migration',
    'Marriage',
    'Poor academic performance',
    'Others (Specify)',
  ];
  final List<String> _allSupportOptions = [
    'Admission support',
    'Transport',
    'Hostel',
    'Others (Specify)',
  ];
  final List<String> _allOccupations = [
    'Farming',
    'Wage labour',
    'Business',
    'Government service',
    'Self-employment',
    'Pension / retired',
    'Unemployed',
    'Not working',
    'Housewife / Homemaker',
  ];
  final List<String> _allFarmingActivities = [
    'Agriculture',
    'Horticulture',
    'Livestock',
    'Fishery',
  ];
  final List<String> _allNotWorkingReasons = ['Age', 'Health', 'Searching job'];
  final List<String> _allMigrationStatuses = [
    'Not migrated / living in village',
    'Current migrant',
    'Returned migrant',
    'Migrates periodically',
  ];
  final List<String> _allMigrationPlaces = [
    'Nearby city/district or state capital',
    'Within country',
    'Outside country',
  ];
  final List<String> _allMigrationReasons = [
    'Employment',
    'Higher income',
    'Business',
    'Education',
    'Health',
    'Family reasons',
    'Marriage',
    'Lack of local livelihood',
    'Others (Specify)',
  ];
  final List<String> _allDurations = [
    '<1 month',
    '1–3 months',
    '3–6 months',
    '6–12 months',
    '>12 months',
    'Does not return regularly',
  ];
  final List<String> _allFrequencies = [
    'Monthly',
    'Seasonally',
    'Annually',
    'Irregular',
    'Never during period',
    'Others (Specify)',
  ];
  final List<String> _allSkills = [
    'Beekeeping',
    'Mushroom',
    'Poultry',
    'Piggery',
    'Goatery',
    'Dairy',
    'Fishery',
    'Nursery',
    'Food processing',
    'Baking',
    'Weaving',
    'Handicraft',
    'Bamboo/cane',
    'Carpentry/woodwork',
    'Masonry',
    'NTFP/MAP collection',
    'Tourism/homestay',
    'Electrician',
    'Others (Specify)',
    'None / Not Known',
  ];
  final List<String> _allSkillFrequencies = [
    'Regular and daily',
    'Regular but seasonal',
    'Occasionally',
    'Rarely',
    'Only when required',
  ];
  final List<String> _allSkillMonths = [
    'Year Round',
    'Jan–Mar',
    'Apr–Jun',
    'Jul–Sep',
    'Oct–Dec',
  ];
  final List<String> _allProficiencies = [
    'Basic',
    'Moderate',
    'Advanced',
    'Master or traditional expert',
  ];
  final List<String> _allCommercialSupports = [
    'Training/upskilling',
    'Equipment',
    'Raw material',
    'Workspace',
    'Working capital',
    'Packaging',
    'Branding',
    'Certification',
    'Market linkage',
    'Digital marketing',
    'Business planning',
    'Credit/loan',
    'Others (Specify)',
  ];

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    _nameController = TextEditingController(text: m.memberName);
    _ageController = TextEditingController(
      text: m.age > 0 ? m.age.toString() : '',
    );
    _gender = m.gender;
    _relation = m.relationToHead.toLowerCase().startsWith('other')
        ? 'Others (Specify)'
        : m.relationToHead;
    _relationOtherController = TextEditingController(
      text: m.relationOther ?? '',
    );

    _educationLevel = m.educationLevel.toLowerCase().startsWith('other')
        ? 'Others (Specify)'
        : m.educationLevel;
    _educationOtherController = TextEditingController(
      text: m.educationLevelOther ?? '',
    );
    _presentEducationStatus = m.presentEducationStatus;
    _isDropout = m.isDropout;
    _ageAtDropout = m.ageAtDropout;
    _dropoutReasons = m.dropoutReasons
        .map(
          (r) => r.toLowerCase().startsWith('other') ? 'Others (Specify)' : r,
        )
        .toList();
    _dropoutReasonOtherController = TextEditingController(
      text: m.dropoutReasonOther ?? '',
    );
    _willingToContinue = m.willingToContinue;
    _supportNeeded = m.supportNeeded
        .map(
          (s) => s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s,
        )
        .toList();
    _supportOtherController = TextEditingController(
      text: m.supportNeededOther ?? '',
    );

    _primaryOccupation = m.primaryOccupation;
    _farmingActivities = List.from(m.farmingActivities);
    _notWorkingReasons = List.from(m.notWorkingReasons);

    _migrationStatus = m.migrationStatus;
    _placeOfMigration = m.placeOfMigration;
    _destinationController = TextEditingController(
      text: m.destinationText ?? '',
    );
    _migrationReason =
        (m.migrationReason != null &&
            m.migrationReason!.toLowerCase().startsWith('other'))
        ? 'Others (Specify)'
        : m.migrationReason;
    _migrationReasonOtherController = TextEditingController(
      text: m.migrationReasonOther ?? '',
    );
    _durationAway = m.durationAway;
    _returnFrequency =
        (m.returnFrequency != null &&
            m.returnFrequency!.toLowerCase().startsWith('other'))
        ? 'Others (Specify)'
        : m.returnFrequency;
    _returnFrequencyOtherController = TextEditingController(
      text: m.returnFrequencyOther ?? '',
    );
    _contributesIncome = m.contributesIncome;
    _annualContributionController = TextEditingController(
      text: formatIndianCommas(m.annualContribution ?? ''),
    );

    _secondarySkills = m.secondarySkills
        .map(
          (s) => s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s,
        )
        .toList();
    _skillFrequency = m.skillFrequency;
    _skillMonths = List.from(m.skillMonths);
    _skillProficiency = m.skillProficiency;
    _commercialSupport = m.commercialSupportNeeded
        .map(
          (s) => s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s,
        )
        .toList();
    _skillDetails = m.skillDetails.map((k, v) {
      final normKey = k.toLowerCase().startsWith('other')
          ? 'Others (Specify)'
          : k;
      final copy = Map<String, dynamic>.from(v);
      if (copy['support'] is List) {
        copy['support'] = (copy['support'] as List)
            .map(
              (e) => e.toString().toLowerCase().startsWith('other')
                  ? 'Others (Specify)'
                  : e.toString(),
            )
            .toList();
      }
      return MapEntry(normKey, copy);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _relationOtherController.dispose();
    _educationOtherController.dispose();
    _dropoutReasonOtherController.dispose();
    _supportOtherController.dispose();
    _destinationController.dispose();
    _migrationReasonOtherController.dispose();
    _returnFrequencyOtherController.dispose();
    _annualContributionController.dispose();
    super.dispose();
  }

  int? get _parsedMemberAge => int.tryParse(_ageController.text.trim());

  void _onSavePressed() {
    if (!_formKey.currentState!.validate()) return;

    final parsedAge = int.tryParse(_ageController.text.trim()) ?? 0;
    final isUnder5 = parsedAge > 0 && parsedAge < 5;

    final updated = HouseholdMemberRecord(
      memberId: widget.member.memberId,
      memberName: _nameController.text.trim().toUpperCase(),
      age: parsedAge,
      gender: _gender,
      relationToHead: _relation,
      relationOther: _relation == 'Others (Specify)'
          ? _relationOtherController.text.trim()
          : null,
      educationLevel: isUnder5 ? 'No formal education' : _educationLevel,
      educationLevelOther: (!isUnder5 && _educationLevel == 'Others (Specify)')
          ? _educationOtherController.text.trim()
          : null,
      presentEducationStatus: isUnder5
          ? 'Not pursuing'
          : _presentEducationStatus,
      isDropout: isUnder5 ? false : _isDropout,
      ageAtDropout: (!isUnder5 && _isDropout) ? _ageAtDropout : null,
      dropoutReasons: (!isUnder5 && _isDropout) ? _dropoutReasons : [],
      dropoutReasonOther: (!isUnder5 && _isDropout)
          ? _dropoutReasonOtherController.text.trim()
          : null,
      willingToContinue:
          (!isUnder5 && _isDropout && parsedAge >= 10 && parsedAge <= 25)
          ? _willingToContinue
          : null,
      supportNeeded: (!isUnder5 && _isDropout && _willingToContinue == true)
          ? _supportNeeded
          : [],
      supportNeededOther:
          (!isUnder5 && _isDropout && _willingToContinue == true)
          ? _supportOtherController.text.trim()
          : null,
      primaryOccupation: isUnder5 ? 'Not working' : _primaryOccupation,
      farmingActivities: (!isUnder5 && _primaryOccupation == 'Farming')
          ? _farmingActivities
          : [],
      notWorkingReasons: isUnder5
          ? ['Age']
          : (_primaryOccupation == 'Not working' ? _notWorkingReasons : []),
      migrationStatus: isUnder5
          ? 'Not migrated / living in village'
          : _migrationStatus,
      placeOfMigration: (!isUnder5 && _isMigrant) ? _placeOfMigration : null,
      destinationText: (!isUnder5 && _isMigrant)
          ? _destinationController.text.trim()
          : null,
      migrationReason: (!isUnder5 && _isMigrant) ? _migrationReason : null,
      migrationReasonOther:
          (!isUnder5 && _isMigrant && _migrationReason == 'Others (Specify)')
          ? _migrationReasonOtherController.text.trim()
          : null,
      durationAway: (!isUnder5 && _isMigrant) ? _durationAway : null,
      returnFrequency: (!isUnder5 && _isMigrant) ? _returnFrequency : null,
      returnFrequencyOther:
          (!isUnder5 && _isMigrant && _returnFrequency == 'Others (Specify)')
          ? _returnFrequencyOtherController.text.trim()
          : null,
      contributesIncome: (!isUnder5 && _isMigrant) ? _contributesIncome : null,
      annualContribution:
          (!isUnder5 && _isMigrant && _contributesIncome == true)
          ? stripIndianCommas(_annualContributionController.text)
          : null,
      secondarySkills: isUnder5 ? [] : _secondarySkills,
      skillFrequency: (!isUnder5 && _hasSkills) ? _skillFrequency : null,
      skillMonths: (!isUnder5 && _hasSkills) ? _skillMonths : [],
      skillProficiency: (!isUnder5 && _hasSkills) ? _skillProficiency : null,
      commercialSupportNeeded: (!isUnder5 && _hasSkills)
          ? _commercialSupport
          : [],
      skillDetails: (!isUnder5 && _hasSkills) ? _skillDetails : {},
    );

    widget.onSave(updated);
    if (!widget.inline) {
      Navigator.of(context).pop();
    }
  }

  bool get _isPursuing => _presentEducationStatus == 'Pursuing';
  bool get _isMigrant => _migrationStatus != 'Not migrated / living in village';
  bool get _hasSkills =>
      _secondarySkills.isNotEmpty &&
      !_secondarySkills.contains('None / Not Known');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          decoration: const BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Row(
            children: [
              const Icon(Icons.person_outline, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Household Member Details (${widget.member.memberId})',
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),

        // Form Body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader('1. Basic Demographics'),
                  const SizedBox(height: 12),

                  // Name
                  _label('Full Name (CAPS ONLY) *', theme),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _dialogInputDecoration('ENTER FULL NAME'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Member name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // Age & Gender
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Age *', theme),
                            TextFormField(
                              controller: _ageController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _dialogInputDecoration(
                                'Age in years',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Age is required';
                                }
                                return null;
                              },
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
                            _label('Gender *', theme),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _gender,
                              decoration: _dialogInputDecoration('Gender'),
                              items: _genders
                                  .map(
                                    (g) => DropdownMenuItem(
                                      value: g,
                                      child: Text(
                                        g,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() => _gender = val!),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Relation to Head
                  _label('Relationship to Household Head *', theme),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _relation,
                    decoration: _dialogInputDecoration('Select Relationship'),
                    items: _relations
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(r, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _relation = val!),
                  ),
                  if (_relation == 'Others (Specify)') ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _relationOtherController,
                      decoration: _dialogInputDecoration(
                        'Specify relationship',
                      ),
                    ),
                  ],
                  if (_parsedMemberAge != null &&
                      _parsedMemberAge! > 0 &&
                      _parsedMemberAge! < 5) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.child_friendly,
                            color: Colors.amber.shade900,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Member is under 5 years of age (Early Childhood). Formal education, employment, and migration questions are not applicable and are skipped.',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                color: Colors.amber.shade900,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 20),

                    _sectionHeader('2. Education & Status'),
                    const SizedBox(height: 12),

                    _label('Highest Education Level *', theme),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _educationLevel,
                      decoration: _dialogInputDecoration('Select Level'),
                      items: _educationLevels
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(e, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _educationLevel = val!),
                    ),
                    if (_educationLevel == 'Others (Specify)') ...[
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _educationOtherController,
                        decoration: _dialogInputDecoration(
                          'Specify education level',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    _label('Present Status of Education *', theme),
                    Row(
                      children: [
                        _choiceChip(
                          'Pursuing',
                          _presentEducationStatus == 'Pursuing',
                          () {
                            setState(
                              () => _presentEducationStatus = 'Pursuing',
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        _choiceChip(
                          'Not pursuing',
                          _presentEducationStatus == 'Not pursuing',
                          () {
                            setState(
                              () => _presentEducationStatus = 'Not pursuing',
                            );
                          },
                        ),
                      ],
                    ),

                    if (_isPursuing) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.blue.shade700,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Member is currently pursuing education. Dropout & occupation questions (8.1.5–8.1.9) are skipped; migration (8.1.10) remains available below.',
                                style: GoogleFonts.manrope(
                                  fontSize: 12,
                                  color: Colors.blue.shade900,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 16),
                      _label(
                        'School / College Dropout or Not Attended? *',
                        theme,
                      ),
                      Row(
                        children: [
                          _choiceChip(
                            'Yes',
                            _isDropout,
                            () => setState(() => _isDropout = true),
                          ),
                          const SizedBox(width: 12),
                          _choiceChip(
                            'No',
                            !_isDropout,
                            () => setState(() => _isDropout = false),
                          ),
                        ],
                      ),

                      if (_isDropout) ...[
                        const SizedBox(height: 12),
                        _label('Age at Dropout', theme),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _ageAtDropout,
                          decoration: _dialogInputDecoration('Select Age Band'),
                          items: _dropoutAgeBands
                              .map(
                                (b) => DropdownMenuItem(
                                  value: b,
                                  child: Text(
                                    b,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _ageAtDropout = val),
                        ),
                        const SizedBox(height: 12),

                        _label(
                          'Main Reason for Dropping (Select up to 2)',
                          theme,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _allDropoutReasons.map((reason) {
                            final selected = _dropoutReasons.contains(reason);
                            return _filterChip(
                              label: reason,
                              selected: selected,
                              onSelected: (sel) {
                                setState(() {
                                  if (sel) {
                                    if (_dropoutReasons.length < 2) {
                                      _dropoutReasons.add(reason);
                                    }
                                  } else {
                                    _dropoutReasons.remove(reason);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        if (_dropoutReasons.contains('Others (Specify)')) ...[
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _dropoutReasonOtherController,
                            decoration: _dialogInputDecoration(
                              'Specify dropout reason',
                            ),
                          ),
                        ],

                        // Willing to continue if age 10-25
                        if ((int.tryParse(_ageController.text.trim()) ?? 0) >=
                                10 &&
                            (int.tryParse(_ageController.text.trim()) ?? 0) <=
                                25) ...[
                          const SizedBox(height: 12),
                          _label(
                            'Willing to continue education if support is given?',
                            theme,
                          ),
                          Row(
                            children: [
                              _choiceChip(
                                'Yes',
                                _willingToContinue == true,
                                () => setState(() => _willingToContinue = true),
                              ),
                              const SizedBox(width: 12),
                              _choiceChip(
                                'No',
                                _willingToContinue == false,
                                () =>
                                    setState(() => _willingToContinue = false),
                              ),
                            ],
                          ),
                          if (_willingToContinue == true) ...[
                            const SizedBox(height: 8),
                            _label('Type of Support Desired', theme),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _allSupportOptions.map((opt) {
                                final sel = _supportNeeded.contains(opt);
                                return _filterChip(
                                  label: opt,
                                  selected: sel,
                                  onSelected: (val) {
                                    setState(() {
                                      if (val) {
                                        _supportNeeded.add(opt);
                                      } else {
                                        _supportNeeded.remove(opt);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            if (_supportNeeded.contains(
                              'Others (Specify)',
                            )) ...[
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _supportOtherController,
                                decoration: _dialogInputDecoration(
                                  'Specify support needed',
                                ),
                              ),
                            ],
                          ],
                        ],
                      ],

                      const SizedBox(height: 20),
                      _sectionHeader('3. Primary Occupation'),
                      const SizedBox(height: 12),

                      _label('Current / Primary Occupation *', theme),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _primaryOccupation,
                        decoration: _dialogInputDecoration('Select Occupation'),
                        items: _allOccupations
                            .map(
                              (o) => DropdownMenuItem(
                                value: o,
                                child: Text(o, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _primaryOccupation = val!),
                      ),

                      if (_primaryOccupation == 'Farming') ...[
                        const SizedBox(height: 10),
                        _label(
                          'Farming Activities Practiced (Select all that apply)',
                          theme,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _allFarmingActivities.map((act) {
                            final sel = _farmingActivities.contains(act);
                            return _filterChip(
                              label: act,
                              selected: sel,
                              onSelected: (val) {
                                setState(() {
                                  if (val) {
                                    _farmingActivities.add(act);
                                  } else {
                                    _farmingActivities.remove(act);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ],

                      if (_primaryOccupation == 'Not working') ...[
                        const SizedBox(height: 10),
                        _label(
                          'Reason Not Working (Select all that apply)',
                          theme,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _allNotWorkingReasons.map((r) {
                            final sel = _notWorkingReasons.contains(r);
                            return _filterChip(
                              label: r,
                              selected: sel,
                              onSelected: (val) {
                                setState(() {
                                  if (val) {
                                    _notWorkingReasons.add(r);
                                  } else {
                                    _notWorkingReasons.remove(r);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ],

                    const SizedBox(height: 20),
                    _sectionHeader('4. Migration Profile'),
                    const SizedBox(height: 12),

                    _label('Migration Status *', theme),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _migrationStatus,
                      decoration: _dialogInputDecoration('Select Status'),
                      items: _allMigrationStatuses
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _migrationStatus = val!),
                    ),

                    if (_isMigrant) ...[
                      const SizedBox(height: 12),
                      _label('Place of Migration', theme),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _placeOfMigration,
                        decoration: _dialogInputDecoration('Select Place'),
                        items: _allMigrationPlaces
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(p, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _placeOfMigration = val),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _destinationController,
                        decoration: _dialogInputDecoration(
                          'Destination City / State / Country',
                        ),
                      ),
                      const SizedBox(height: 12),

                      _label('Main Reason for family Migration', theme),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _migrationReason,
                        decoration: _dialogInputDecoration('Select Reason'),
                        items: _allMigrationReasons
                            .map(
                              (r) => DropdownMenuItem(
                                value: r,
                                child: Text(r, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _migrationReason = val),
                      ),
                      if (_migrationReason == 'Others (Specify)') ...[
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _migrationReasonOtherController,
                          decoration: _dialogInputDecoration(
                            'Specify migration reason',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      _label('Typical Duration Away', theme),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _durationAway,
                        decoration: _dialogInputDecoration(
                          'Select Duration Away',
                        ),
                        items: _allDurations
                            .map(
                              (d) => DropdownMenuItem(
                                value: d,
                                child: Text(d, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _durationAway = val),
                      ),
                      const SizedBox(height: 12),

                      _label('Return Frequency', theme),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _returnFrequency,
                        decoration: _dialogInputDecoration(
                          'Select Return Frequency',
                        ),
                        items: _allFrequencies
                            .map(
                              (f) => DropdownMenuItem(
                                value: f,
                                child: Text(f, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _returnFrequency = val),
                      ),
                      if (_returnFrequency == 'Others (Specify)') ...[
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _returnFrequencyOtherController,
                          decoration: _dialogInputDecoration(
                            'Specify return frequency',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      _label('Contributes to Household Income?', theme),
                      Row(
                        children: [
                          _choiceChip(
                            'Yes',
                            _contributesIncome == true,
                            () => setState(() => _contributesIncome = true),
                          ),
                          const SizedBox(width: 12),
                          _choiceChip(
                            'No',
                            _contributesIncome == false,
                            () => setState(() => _contributesIncome = false),
                          ),
                        ],
                      ),
                      if (_contributesIncome == true) ...[
                        const SizedBox(height: 8),
                        _label('Approximate Annual Contribution (₹)', theme),
                        TextFormField(
                          controller: _annualContributionController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [IndianCommaInputFormatter()],
                          decoration: _dialogInputDecoration(
                            '₹ Amount per year',
                          ),
                        ),
                      ],
                    ],

                    const SizedBox(height: 20),
                    _sectionHeader('5. Secondary Occupation & Skills'),
                    const SizedBox(height: 12),

                    _label(
                      'Secondary Occupations / Skills Known (Multi-select)',
                      theme,
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _allSkills.map((sk) {
                        final sel = _secondarySkills.contains(sk);
                        return _filterChip(
                          label: sk,
                          selected: sel,
                          onSelected: (val) {
                            setState(() {
                              if (sk == 'None / Not Known') {
                                _secondarySkills.clear();
                                if (val) {
                                  _secondarySkills.add('None / Not Known');
                                }
                              } else {
                                _secondarySkills.remove('None / Not Known');
                                if (val) {
                                  _secondarySkills.add(sk);
                                } else {
                                  _secondarySkills.remove(sk);
                                }
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),

                    if (_hasSkills) ...[
                      const SizedBox(height: 14),
                      ..._secondarySkills.where((s) => s != "Don't Know").map((
                        skill,
                      ) {
                        final det = _skillDetails.putIfAbsent(
                          skill,
                          () => <String, dynamic>{
                            'frequency': _skillFrequency,
                            'months': List<String>.from(_skillMonths),
                            'proficiency': _skillProficiency,
                            'support': List<String>.from(_commercialSupport),
                          },
                        );
                        final sFreq = det['frequency'] as String?;
                        final sMonths =
                            (det['months'] as List?)?.cast<String>() ??
                            <String>[];
                        final sProf = det['proficiency'] as String?;
                        final sSup =
                            (det['support'] as List?)?.cast<String>() ??
                            <String>[];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Skill: $skill',
                                style: GoogleFonts.manrope(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _label('8.1.16 Frequency', theme),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: sFreq,
                                decoration: _dialogInputDecoration(
                                  'Select Frequency',
                                ),
                                items: _allSkillFrequencies
                                    .map(
                                      (f) => DropdownMenuItem(
                                        value: f,
                                        child: Text(
                                          f,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) => setState(() {
                                  det['frequency'] = val;
                                  _skillFrequency = val;
                                }),
                              ),
                              const SizedBox(height: 10),
                              _label('8.1.17 Months / Season', theme),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _allSkillMonths.map((m) {
                                  final sel = sMonths.contains(m);
                                  return _filterChip(
                                    label: m,
                                    selected: sel,
                                    onSelected: (val) => setState(() {
                                      if (val) {
                                        if (!sMonths.contains(m)) {
                                          sMonths.add(m);
                                        }
                                      } else {
                                        sMonths.remove(m);
                                      }
                                      det['months'] = sMonths;
                                    }),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 10),
                              _label('8.1.18 Skill Proficiency', theme),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: sProf,
                                decoration: _dialogInputDecoration(
                                  'Select Proficiency',
                                ),
                                items: _allProficiencies
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p,
                                        child: Text(
                                          p,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) => setState(() {
                                  det['proficiency'] = val;
                                  _skillProficiency = val;
                                }),
                              ),
                              const SizedBox(height: 10),
                              _label(
                                '8.1.19 Support Needed to Commercialise',
                                theme,
                              ),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _allCommercialSupports.map((cs) {
                                  final sel = sSup.contains(cs);
                                  return _filterChip(
                                    label: cs,
                                    selected: sel,
                                    onSelected: (val) => setState(() {
                                      if (val) {
                                        if (!sSup.contains(cs)) sSup.add(cs);
                                      } else {
                                        sSup.remove(cs);
                                      }
                                      det['support'] = sSup;
                                    }),
                                  );
                                }).toList(),
                              ),
                              if (sSup.contains('Others (Specify)')) ...[
                                const SizedBox(height: 8),
                                TextFormField(
                                  initialValue:
                                      det['support_other']?.toString() ?? '',
                                  decoration: _dialogInputDecoration(
                                    'Specify other support needed',
                                  ),
                                  onChanged: (v) => det['support_other'] = v,
                                ),
                              ],
                              if (skill == 'Others (Specify)') ...[
                                const SizedBox(height: 8),
                                TextFormField(
                                  initialValue:
                                      det['skill_other']?.toString() ?? '',
                                  decoration: _dialogInputDecoration(
                                    'Specify other skill',
                                  ),
                                  onChanged: (v) => det['skill_other'] = v,
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),

        // Footer actions
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outline.withAlpha(50)),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: widget.inline
                    ? widget.onCancelInline
                    : () => Navigator.of(context).pop(),
                child: Text(widget.inline ? 'Collapse' : 'Cancel'),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _onSavePressed,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                ),
                child: const Text('Save Member'),
              ),
            ],
          ),
        ),
      ],
    );

    if (widget.inline) {
      return Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppTheme.primary.withAlpha(110),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 640),
          child: content,
        ),
      );
    }

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 800),
        child: content,
      ),
    );
  }

  Widget _sectionHeader(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: GoogleFonts.manrope(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppTheme.primary,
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
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    final textColor = selected ? Colors.white : const Color(0xFF1E293B);
    return FilterChip(
      label: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: textColor,
        ),
      ),
      labelStyle: GoogleFonts.manrope(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        color: textColor,
      ),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppTheme.primary,
      backgroundColor: const Color(0xFFF1F5F9),
      checkmarkColor: Colors.white,
      side: BorderSide(
        color: selected ? AppTheme.primary : const Color(0xFFCBD5E1),
        width: selected ? 1.5 : 1.0,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  Widget _choiceChip(String text, bool selected, VoidCallback onTap) {
    final isNegative =
        text.toLowerCase() == 'no' || text.toLowerCase() == 'not pursuing';
    final activeColor = isNegative ? const Color(0xFF475569) : AppTheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : const Color(0xFFCBD5E1),
            width: selected ? 1.5 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: activeColor.withAlpha(50),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          text,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }

  InputDecoration _dialogInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.manrope(fontSize: 12, color: Colors.grey.shade400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      isDense: true,
    );
  }
}
