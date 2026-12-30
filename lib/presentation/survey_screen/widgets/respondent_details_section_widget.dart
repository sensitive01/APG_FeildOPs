import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/data/location_master_data.dart';
import '../../../theme/app_theme.dart';
import '../../../core/utils/privacy_mask_utils.dart';
import '../../../services/supabase_service.dart';

class RespondentDetailsSectionWidget extends StatefulWidget {
  final String householdId;
  final String initialHouseholdName;
  final Map<String, dynamic> initialAnswers;
  final ValueChanged<Map<String, dynamic>> onSave;
  final bool isReadOnly;
  final String currentAgentName;
  final String? lockedState;
  final String? lockedDistrict;
  final String? lockedBlock;

  const RespondentDetailsSectionWidget({
    super.key,
    required this.householdId,
    required this.initialHouseholdName,
    required this.initialAnswers,
    required this.onSave,
    this.isReadOnly = false,
    this.currentAgentName = 'Field Agent',
    this.lockedState,
    this.lockedDistrict,
    this.lockedBlock,
  });

  @override
  State<RespondentDetailsSectionWidget> createState() =>
      RespondentDetailsSectionWidgetState();
}

class RespondentDetailsSectionWidgetState
    extends State<RespondentDetailsSectionWidget> {
  final _formKey = GlobalKey<FormState>();

  bool get _isStateLocked =>
      widget.lockedState != null && widget.lockedState!.trim().isNotEmpty;
  bool get _isDistrictLocked =>
      widget.lockedDistrict != null && widget.lockedDistrict!.trim().isNotEmpty;
  bool get _isBlockLocked =>
      widget.lockedBlock != null && widget.lockedBlock!.trim().isNotEmpty;

  // A2: Salutation
  String? _salutation;
  final List<String> _salutations = [
    'Mr.',
    'Mrs.',
    'Ms.',
    'Dr.',
    'Shri',
    'Smt.',
  ];

  // A3: Respondent Name
  late TextEditingController _nameController;

  // A4: Relationship to Head
  String? _relationshipToHead;
  final List<String> _relationships = [
    'Head',
    'Spouse',
    'Son or daughter',
    'In laws',
    'Blood Relatives',
    'Guardian',
    'Others (Specify)',
  ];
  late TextEditingController _otherRelationshipController;
  late TextEditingController _headNameController;
  late TextEditingController _headAgeController;
  String? _headSex;
  late TextEditingController _headPhoneController;

  // A5: Location Hierarchy
  String? _selectedState;
  String? _selectedDistrict;
  String? _selectedBlock;
  bool _isOtherBlock = false;
  late TextEditingController _otherBlockController;
  String? _selectedVillage;
  bool _isOtherVillage = false;
  late TextEditingController _otherVillageController;
  late TextEditingController _circleController;
  late TextEditingController _gramPanchayatController;
  late TextEditingController _policeStationController;
  late TextEditingController _postOfficeController;
  late TextEditingController _psPoController;
  late TextEditingController _lgdCodeController;

  // LGD API Dynamic state
  List<String> _states = [];
  List<String> _districts = [];
  List<String> _blocks = [];
  List<VillageRecord> _villages = [];
  bool _isLoadingDistricts = false;
  bool _isLoadingBlocks = false;
  bool _isLoadingVillages = false;
  final TextEditingController _quickLookupController = TextEditingController();
  bool _isSearchingLocation = false;
  String? _lookupMessage;

  // A6: Mobile Number
  late TextEditingController _mobileController;

  // A7: Aadhaar Number
  late TextEditingController _aadhaarController;
  bool _maskAadhaar = true;

  // A8: Survey Date
  DateTime _surveyDate = DateTime.now();

  // A9: Interview Language
  String? _preferredLanguage;
  final List<String> _languages = [
    'English',
    'Hindi',
    'Local language (specify)',
  ];
  late TextEditingController _localLanguageController;

  // A10: Enumerator Name
  late TextEditingController _enumeratorController;

  @override
  void initState() {
    super.initState();
    final ans = widget.initialAnswers;

    _salutation = ans['A2_salutation'] as String? ?? 'Mr.';
    _nameController = TextEditingController(
      text:
          (ans['A3_respondent_name'] as String? ??
                  ans['A-01'] as String? ??
                  ans['respondent_name'] as String? ??
                  widget.initialHouseholdName)
              .toUpperCase(),
    );

    final rawRel = ans['A4_relationship_to_head'] as String? ?? 'Head';
    _relationshipToHead = (rawRel == 'Others' || rawRel == 'Other')
        ? 'Others (Specify)'
        : rawRel;
    _otherRelationshipController = TextEditingController(
      text: ans['A4_relationship_other'] as String? ?? '',
    );
    _headNameController = TextEditingController(
      text: (ans['A4_head_name'] as String? ?? '').toUpperCase(),
    );
    _headAgeController = TextEditingController(
      text: ans['A4_head_age']?.toString() ?? '',
    );
    _headSex = ans['A4_head_sex'] as String? ?? 'Male';
    _headPhoneController = TextEditingController(
      text: ans['A4_head_phone'] as String? ?? '',
    );

    // Location
    _selectedState = _isStateLocked
        ? widget.lockedState!.trim()
        : (ans['A5_state'] as String? ?? 'Manipur');
    _selectedDistrict = _isDistrictLocked
        ? widget.lockedDistrict!.trim()
        : (ans['A5_district'] as String? ?? 'Churachandpur');
    _selectedBlock = _isBlockLocked
        ? widget.lockedBlock!.trim()
        : (ans['A5_block'] as String? ?? ans['A5_city'] as String? ?? 'Lamka');
    _isOtherBlock =
        !_isBlockLocked && (ans['A5_is_other_block'] as bool? ?? false);
    _otherBlockController = TextEditingController(
      text: ans['A5_other_block_name'] as String? ?? '',
    );
    _selectedVillage = ans['A5_village'] as String? ?? 'Tuibong';
    _isOtherVillage = ans['A5_is_other_village'] as bool? ?? false;
    _otherVillageController = TextEditingController(
      text: ans['A5_other_village_name'] as String? ?? '',
    );
    _circleController = TextEditingController(
      text: ans['A5_circle'] as String? ?? '',
    );
    _gramPanchayatController = TextEditingController(
      text: ans['A5_gram_panchayat'] as String? ?? '',
    );
    _policeStationController = TextEditingController(
      text: ans['A5_police_station'] as String? ?? '',
    );
    _postOfficeController = TextEditingController(
      text: ans['A5_post_office'] as String? ?? '',
    );
    _psPoController = TextEditingController(
      text: ans['A5_police_station_post_office'] as String? ?? '',
    );
    _lgdCodeController = TextEditingController(
      text: ans['A5_lgd_code'] as String? ?? '',
    );

    _autoPopulateVillageMetadata(_selectedVillage);

    // Mobile & Aadhaar
    _mobileController = TextEditingController(
      text:
          ans['A6_mobile_number'] as String? ??
          ans['A-02'] as String? ??
          ans['contact_number'] as String? ??
          '',
    );
    _aadhaarController = TextEditingController(
      text: ans['A7_aadhaar_number'] as String? ?? ans['A-03'] as String? ?? '',
    );

    // Survey Date
    final dateStr = ans['A8_survey_date'] as String? ?? '';
    if (dateStr.isNotEmpty) {
      try {
        _surveyDate = DateTime.parse(dateStr);
      } catch (_) {
        _surveyDate = DateTime.now();
      }
    } else {
      _surveyDate = DateTime.now();
    }

    // Language
    _preferredLanguage = ans['A9_preferred_language'] as String? ?? 'English';
    _localLanguageController = TextEditingController(
      text: ans['A9_local_language_specify'] as String? ?? '',
    );

    // Enumerator
    _enumeratorController = TextEditingController(
      text: ans['A10_enumerator_name'] as String? ?? widget.currentAgentName,
    );

    // Initial LGD API load
    _loadLocationData();
  }

  @override
  void didUpdateWidget(covariant RespondentDetailsSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final stateChanged = widget.lockedState != oldWidget.lockedState;
    final districtChanged = widget.lockedDistrict != oldWidget.lockedDistrict;
    final blockChanged = widget.lockedBlock != oldWidget.lockedBlock;
    if (stateChanged || districtChanged || blockChanged) {
      setState(() {
        if (_isStateLocked) _selectedState = widget.lockedState!.trim();
        if (_isDistrictLocked) _selectedDistrict = widget.lockedDistrict!.trim();
        if (_isBlockLocked) _selectedBlock = widget.lockedBlock!.trim();
      });
      _loadLocationData();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyParent();
      });
    }
  }

  void _loadLocationData() async {
    final states = await LocationMasterData.fetchStates();
    if (!mounted) return;
    setState(() {
      _states = states;
    });

    if (_selectedState != null) {
      final dists = await LocationMasterData.fetchDistricts(_selectedState!);
      if (!mounted) return;
      setState(() {
        _districts = dists;
      });

      if (_selectedDistrict != null) {
        final blks = await LocationMasterData.fetchCitiesOrBlocks(
          _selectedState!,
          _selectedDistrict!,
        );
        if (!mounted) return;
        setState(() {
          _blocks = blks;
        });

        if (_selectedBlock != null) {
          final vills = await LocationMasterData.fetchVillages(
            _selectedState!,
            _selectedDistrict!,
            _selectedBlock!,
          );
          if (!mounted) return;
          setState(() {
            _villages = vills;
          });
          _autoPopulateVillageMetadata(_selectedVillage);
        }
      }
    }
  }

  void _autoPopulateVillageMetadata(String? villageName) {
    if (villageName == null || villageName == 'Other / Not Listed') {
      return;
    }
    final record = _villages.firstWhere(
      (v) => v.villageName.toLowerCase() == villageName.toLowerCase(),
      orElse: () =>
          LocationMasterData.findVillage(
            _selectedState ?? '',
            _selectedDistrict ?? '',
            _selectedBlock ?? '',
            villageName,
          ) ??
          const VillageRecord(
            villageName: '',
            lgdCode: '',
            gramPanchayat: '',
            policeStationPostOffice: '',
          ),
    );
    if (record.villageName.isNotEmpty) {
      _circleController.text = record.circle;
      _gramPanchayatController.text = record.gramPanchayat;
      _policeStationController.text = record.policeStation;
      _postOfficeController.text = record.postOffice;
      _psPoController.text = record.policeStationPostOffice;
      _lgdCodeController.text = record.lgdCode;
    }
  }

  Future<void> _applyResolvedLocation(LgdResolvedLocation loc) async {
    if ((_isStateLocked &&
            loc.state.trim().toLowerCase() !=
                widget.lockedState!.trim().toLowerCase()) ||
        (_isDistrictLocked &&
            loc.district.trim().toLowerCase() !=
                widget.lockedDistrict!.trim().toLowerCase()) ||
        (_isBlockLocked &&
            loc.cityOrBlock.trim().toLowerCase() !=
                widget.lockedBlock!.trim().toLowerCase())) {
      if (!mounted) return;
      setState(() {
        _isSearchingLocation = false;
        _lookupMessage =
            'Village "${loc.villageName}" belongs to ${loc.cityOrBlock}, ${loc.district}, ${loc.state} (outside your assigned location).';
      });
      return;
    }
    final dists = await LocationMasterData.fetchDistricts(loc.state);
    final blks = await LocationMasterData.fetchCitiesOrBlocks(
      loc.state,
      loc.district,
    );
    final vills = await LocationMasterData.fetchVillages(
      loc.state,
      loc.district,
      loc.cityOrBlock,
    );
    if (!mounted) return;
    setState(() {
      if (!_states.contains(loc.state)) {
        _states = [..._states, loc.state]..sort();
      }
      _selectedState = loc.state;
      _districts = dists.contains(loc.district)
          ? dists
          : ([...dists, loc.district]..sort());
      _selectedDistrict = loc.district;
      _blocks = blks.contains(loc.cityOrBlock)
          ? blks
          : ([...blks, loc.cityOrBlock]..sort());
      _selectedBlock = loc.cityOrBlock;
      _villages = vills;
      _isOtherVillage = false;
      _selectedVillage = loc.villageName;
      _isSearchingLocation = false;
      _lookupMessage =
          'Auto-filled: ${loc.villageName}, ${loc.cityOrBlock}, ${loc.district}, ${loc.state}';
      _autoPopulateVillageMetadata(loc.villageName);
      if (loc.lgdCode.isNotEmpty) {
        _lgdCodeController.text = loc.lgdCode;
      }
    });
    _notifyParent();
  }

  Future<void> _searchByVillageOrLgd(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) {
      setState(() {
        _lookupMessage = null;
      });
      return;
    }
    setState(() {
      _isSearchingLocation = true;
      _lookupMessage = null;
    });
    final matches = await LocationMasterData.searchLocationsByQuery(
      query,
      hintState: _selectedState,
    );
    if (!mounted) return;
    if (matches.isEmpty) {
      setState(() {
        _isSearchingLocation = false;
        _lookupMessage = 'No matching village or LGD code found.';
      });
      return;
    }
    await _applyResolvedLocation(matches.first);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _otherRelationshipController.dispose();
    _headNameController.dispose();
    _headAgeController.dispose();
    _headPhoneController.dispose();
    _otherBlockController.dispose();
    _otherVillageController.dispose();
    _quickLookupController.dispose();
    _circleController.dispose();
    _gramPanchayatController.dispose();
    _policeStationController.dispose();
    _postOfficeController.dispose();
    _psPoController.dispose();
    _lgdCodeController.dispose();
    _mobileController.dispose();
    _aadhaarController.dispose();
    _localLanguageController.dispose();
    _enumeratorController.dispose();
    super.dispose();
  }

  void _notifyParent() {
    final dateIso =
        "${_surveyDate.year.toString().padLeft(4, '0')}-${_surveyDate.month.toString().padLeft(2, '0')}-${_surveyDate.day.toString().padLeft(2, '0')}";

    final map = <String, dynamic>{
      'A1_household_id': widget.householdId,
      'A2_salutation': _salutation,
      'A3_respondent_name': _nameController.text.trim().toUpperCase(),
      'A4_relationship_to_head': _relationshipToHead,
      'A4_relationship_other': _relationshipToHead == 'Others (Specify)'
          ? _otherRelationshipController.text.trim()
          : null,
      'A4_head_name': _relationshipToHead != 'Head'
          ? _headNameController.text.trim().toUpperCase()
          : null,
      'A4_head_age': _relationshipToHead != 'Head'
          ? int.tryParse(_headAgeController.text.trim())
          : null,
      'A4_head_sex': _relationshipToHead != 'Head' ? _headSex : null,
      'A4_head_phone': _relationshipToHead != 'Head'
          ? _headPhoneController.text.trim()
          : null,
      'A5_state': _selectedState,
      'A5_district': _selectedDistrict,
      'A5_block': _isOtherBlock
          ? _otherBlockController.text.trim()
          : _selectedBlock,
      'A5_city': _isOtherBlock
          ? _otherBlockController.text.trim()
          : _selectedBlock,
      'A5_is_other_block': _isOtherBlock,
      'A5_other_block_name': _otherBlockController.text.trim(),
      'A5_village': _isOtherVillage
          ? _otherVillageController.text.trim()
          : _selectedVillage,
      'A5_is_other_village': _isOtherVillage,
      'A5_other_village_name': _otherVillageController.text.trim(),
      'A5_circle': _circleController.text.trim(),
      'A5_gram_panchayat': _gramPanchayatController.text.trim(),
      'A5_police_station': _policeStationController.text.trim(),
      'A5_post_office': _postOfficeController.text.trim(),
      'A5_police_station_post_office': _psPoController.text.trim().isNotEmpty
          ? _psPoController.text.trim()
          : [
              _policeStationController.text.trim(),
              _postOfficeController.text.trim(),
            ].where((s) => s.isNotEmpty).join(' / '),
      'A5_lgd_code': _lgdCodeController.text.trim(),
      'A6_mobile_number': _mobileController.text.trim(),
      'A7_aadhaar_number': _aadhaarController.text.trim(),
      'A8_survey_date': dateIso,
      'A9_preferred_language': _preferredLanguage,
      'A9_local_language_specify':
          _preferredLanguage == 'Local language (specify)'
          ? _localLanguageController.text.trim()
          : null,
      'A10_enumerator_name': _enumeratorController.text.trim(),
      'A10_enumerator_id':
          widget.initialAnswers['A10_enumerator_id']?.toString() ??
          SupabaseService.instance.currentUser?.id ??
          '',

      // Backward compatibility keys for reporting and queries:
      'A-01': _nameController.text.trim().toUpperCase(),
      'respondent_name': _nameController.text.trim().toUpperCase(),
      'A-02': _mobileController.text.trim(),
      'contact_number': _mobileController.text.trim(),
      'A-03': _aadhaarController.text.trim(),
    };

    widget.onSave(map);
  }

  /// Validates the form and notifies parent with current data.
  /// Returns true if all validations pass.
  bool validateAndSave() {
    final isValid = _formKey.currentState?.validate() ?? true;
    _notifyParent();
    return isValid;
  }

  /// Unconditionally serializes current state and notifies parent.
  void saveData() {
    _notifyParent();
  }

  Future<void> _pickDate() async {
    if (widget.isReadOnly) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _surveyDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppTheme.primary,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _surveyDate = picked;
      });
      _notifyParent();
    }
  }

  String _formatDateDisplay(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Header Card
          _buildHeaderCard(theme),
          const SizedBox(height: 16),

          // A1 & A2 & A3: Household ID, Salutation & Respondent Name
          _buildRespondentCard(theme),
          const SizedBox(height: 16),

          // A4: Relationship to Head
          _buildRelationshipCard(theme),
          const SizedBox(height: 16),

          // A5: Location Hierarchy
          _buildLocationCard(theme),
          const SizedBox(height: 16),

          // A6 & A7: Mobile & Aadhaar
          _buildIdentityCard(theme),
          const SizedBox(height: 16),

          // A8, A9, A10: Survey Date, Language & Enumerator
          _buildSurveyAuditCard(theme),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withAlpha(50)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.badge_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SECTION A: RESPONDENT DETAILS',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Verify respondent identification and administrative location coding.',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRespondentCard(ThemeData theme) {
    return _cardContainer(
      theme: theme,
      title: 'A1–A3: Respondent Identification',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A1: Household ID (Retained)
          Text(
            'A1. Household ID',
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withAlpha(80),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: theme.colorScheme.outline.withAlpha(50),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: Colors.grey,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.householdId,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Retained Existing ID',
                  style: GoogleFonts.manrope(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // A2: Salutation
          Text(
            'A2. Salutation *',
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _salutation,
            decoration: _inputDecoration(theme, 'Select Salutation'),
            items: _salutations.map((s) {
              return DropdownMenuItem(
                value: s,
                child: Text(s, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _salutation = val);
                    _notifyParent();
                  },
          ),
          const SizedBox(height: 16),

          // A3: Respondent Name (CAPS ONLY)
          Text(
            'A3. Respondent Name (CAPS ONLY) *',
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _nameController,
            readOnly: widget.isReadOnly,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
              _UpperCaseTextFormatter(),
            ],
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: _inputDecoration(
              theme,
              'ENTER FULL NAME IN CAPITAL LETTERS',
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Respondent name is required';
              }
              return null;
            },
            onChanged: (_) => _notifyParent(),
          ),
        ],
      ),
    );
  }

  Widget _buildRelationshipCard(ThemeData theme) {
    return _cardContainer(
      theme: theme,
      title: 'A4: Relationship to Household Head',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Respondent relationship to household head *',
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _relationshipToHead,
            decoration: _inputDecoration(theme, 'Select Relationship'),
            items: _relationships.map((r) {
              return DropdownMenuItem(
                value: r,
                child: Text(r, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _relationshipToHead = val);
                    _notifyParent();
                  },
          ),
          if (_relationshipToHead == 'Others (Specify)') ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _otherRelationshipController,
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(theme, 'Specify relationship'),
              onChanged: (_) => _notifyParent(),
            ),
          ],
          if (_relationshipToHead != null && _relationshipToHead != 'Head') ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withAlpha(50),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.primary.withAlpha(40)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 18,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Head of Household Details',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Head of Household Full Name *',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _headNameController,
                    readOnly: widget.isReadOnly,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _inputDecoration(
                      theme,
                      'Enter head of household name',
                    ),
                    onChanged: (_) => _notifyParent(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Age (Years)',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TextFormField(
                              controller: _headAgeController,
                              readOnly: widget.isReadOnly,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _inputDecoration(theme, 'Age'),
                              onChanged: (_) => _notifyParent(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gender',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _headSex,
                              decoration: _inputDecoration(theme, 'Gender'),
                              items: ['Male', 'Female', 'Other']
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: widget.isReadOnly
                                  ? null
                                  : (val) {
                                      setState(() => _headSex = val);
                                      _notifyParent();
                                    },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Head Contact Number (10 digits)',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _headPhoneController,
                    readOnly: widget.isReadOnly,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    inputFormatters: [_IndianMobileInputFormatter()],
                    decoration: _inputDecoration(
                      theme,
                      '10-digit mobile number',
                    ).copyWith(counterText: ''),
                    onChanged: (_) => _notifyParent(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationCard(ThemeData theme) {
    final baseStates = _states.isNotEmpty
        ? _states
        : LocationMasterData.getStates();
    final states = (_selectedState != null &&
            _selectedState!.isNotEmpty &&
            !baseStates.contains(_selectedState))
        ? [...baseStates, _selectedState!]
        : baseStates;
    final baseDistricts = _districts.isNotEmpty
        ? _districts
        : (_selectedState != null
              ? LocationMasterData.getDistricts(_selectedState!)
              : <String>[]);
    final districts = (_selectedDistrict != null &&
            _selectedDistrict!.isNotEmpty &&
            !baseDistricts.contains(_selectedDistrict))
        ? [...baseDistricts, _selectedDistrict!]
        : baseDistricts;
    final baseBlocks = _blocks.isNotEmpty
        ? _blocks
        : (_selectedState != null && _selectedDistrict != null
              ? LocationMasterData.getBlocks(
                  _selectedState!,
                  _selectedDistrict!,
                )
              : <String>[]);
    final blocks = (_selectedBlock != null &&
            _selectedBlock!.isNotEmpty &&
            !baseBlocks.contains(_selectedBlock))
        ? [...baseBlocks, _selectedBlock!]
        : baseBlocks;
    final villages = _villages.isNotEmpty
        ? _villages
        : (_selectedState != null &&
                  _selectedDistrict != null &&
                  _selectedBlock != null
              ? LocationMasterData.getVillages(
                  _selectedState!,
                  _selectedDistrict!,
                  _selectedBlock!,
                )
              : <VillageRecord>[]);

    return _cardContainer(
      theme: theme,
      title: 'A5: Location Hierarchy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select State -> District -> City/Block -> Village, or search directly by Village / LGD Code to auto-fill State, District & City/Block.',
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),

          // Quick Lookup by Village or LGD Code
          if (!widget.isReadOnly) ...[
            _label('Quick Lookup (Village Name or LGD Code)', theme),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quickLookupController,
                    decoration: _inputDecoration(
                      theme,
                      'Enter Village name or LGD code',
                    ),
                    textInputAction: TextInputAction.search,
                    onFieldSubmitted: _searchByVillageOrLgd,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _isSearchingLocation
                        ? null
                        : () => _searchByVillageOrLgd(
                            _quickLookupController.text,
                          ),
                    icon: _isSearchingLocation
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.search, size: 18),
                    label: const Text('Fetch'),
                  ),
                ),
              ],
            ),
            if (_lookupMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                _lookupMessage!,
                style: GoogleFonts.manrope(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _lookupMessage!.startsWith('Auto-filled')
                      ? AppTheme.primary
                      : theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 14),
          ],

          // State
          _label('State *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: ValueKey('state_$_selectedState'),
            initialValue: states.contains(_selectedState)
                ? _selectedState
                : null,
            decoration: _inputDecoration(theme, 'Select State').copyWith(
              suffixIcon: _isStateLocked
                  ? const Icon(Icons.lock_outline, size: 16)
                  : null,
            ),
            items: states
                .map(
                  (s) => DropdownMenuItem(
                    value: s,
                    child: Text(s, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (widget.isReadOnly || _isStateLocked)
                ? null
                : (val) async {
                    setState(() {
                      _selectedState = val;
                      _selectedDistrict = null;
                      _selectedBlock = null;
                      _selectedVillage = null;
                      _districts = [];
                      _blocks = [];
                      _villages = [];
                      _isLoadingDistricts = true;
                      _isOtherVillage = false;
                      _gramPanchayatController.clear();
                      _psPoController.clear();
                      _lgdCodeController.clear();
                    });
                    _notifyParent();
                    if (val != null) {
                      final dists = await LocationMasterData.fetchDistricts(
                        val,
                      );
                      if (mounted && _selectedState == val) {
                        setState(() {
                          _districts = dists;
                          _isLoadingDistricts = false;
                        });
                      }
                    }
                  },
          ),
          const SizedBox(height: 12),

          // District
          _label('District *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: ValueKey('district_${_selectedState}_$_selectedDistrict'),
            initialValue: districts.contains(_selectedDistrict)
                ? _selectedDistrict
                : null,
            decoration: _inputDecoration(
              theme,
              _isLoadingDistricts
                  ? 'Loading districts from LGD API...'
                  : 'Select District',
            ).copyWith(
              suffixIcon: _isDistrictLocked
                  ? const Icon(Icons.lock_outline, size: 16)
                  : null,
            ),
            items: districts
                .map(
                  (d) => DropdownMenuItem(
                    value: d,
                    child: Text(d, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (widget.isReadOnly || _isDistrictLocked)
                ? null
                : (val) async {
                    setState(() {
                      _selectedDistrict = val;
                      _selectedBlock = null;
                      _selectedVillage = null;
                      _blocks = [];
                      _villages = [];
                      _isLoadingBlocks = true;
                      _isOtherVillage = false;
                      _gramPanchayatController.clear();
                      _psPoController.clear();
                      _lgdCodeController.clear();
                    });
                    _notifyParent();
                    if (_selectedState != null && val != null) {
                      final blks = await LocationMasterData.fetchCitiesOrBlocks(
                        _selectedState!,
                        val,
                      );
                      if (mounted && _selectedDistrict == val) {
                        setState(() {
                          _blocks = blks;
                          _isLoadingBlocks = false;
                        });
                      }
                    }
                  },
          ),
          const SizedBox(height: 12),

          // City / Block
          _label('City / Block *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: ValueKey('block_${_selectedDistrict}_$_selectedBlock'),
            initialValue: _isOtherBlock
                ? 'Others'
                : (blocks.contains(_selectedBlock) ? _selectedBlock : null),
            decoration: _inputDecoration(
              theme,
              _isLoadingBlocks
                  ? 'Loading cities/blocks from LGD API...'
                  : 'Select City / Block',
            ).copyWith(
              suffixIcon: _isBlockLocked
                  ? const Icon(Icons.lock_outline, size: 16)
                  : null,
            ),
            items: [
              ...blocks.map(
                (b) => DropdownMenuItem(
                  value: b,
                  child: Text(b, overflow: TextOverflow.ellipsis),
                ),
              ),
              if (!_isBlockLocked)
                const DropdownMenuItem(
                  value: 'Others',
                  child: Text(
                    'Others (Manual entry)',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (widget.isReadOnly || _isBlockLocked)
                ? null
                : (val) async {
                    if (val == 'Others') {
                      setState(() {
                        _isOtherBlock = true;
                        _selectedBlock = 'Others';
                        _selectedVillage = null;
                        _villages = [];
                        _isLoadingVillages = false;
                      });
                      _notifyParent();
                      return;
                    }
                    setState(() {
                      _isOtherBlock = false;
                      _selectedBlock = val;
                      _selectedVillage = null;
                      _villages = [];
                      _isLoadingVillages = true;
                      _isOtherVillage = false;
                      _gramPanchayatController.clear();
                      _psPoController.clear();
                      _lgdCodeController.clear();
                    });
                    _notifyParent();
                    if (_selectedState != null &&
                        _selectedDistrict != null &&
                        val != null) {
                      final vills = await LocationMasterData.fetchVillages(
                        _selectedState!,
                        _selectedDistrict!,
                        val,
                      );
                      if (mounted && _selectedBlock == val) {
                        setState(() {
                          _villages = vills;
                          _isLoadingVillages = false;
                        });
                      }
                    }
                  },
          ),
          if (_isOtherBlock) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _otherBlockController,
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(
                theme,
                'Enter City / Block Name (Manual entry)',
              ),
              onChanged: (_) => _notifyParent(),
            ),
          ],
          const SizedBox(height: 12),

          // Village
          _label('Village *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: ValueKey('village_${_selectedBlock}_$_selectedVillage'),
            initialValue: _isOtherVillage
                ? 'Other / Not Listed'
                : (villages.any((v) => v.villageName == _selectedVillage)
                      ? _selectedVillage
                      : null),
            decoration: _inputDecoration(
              theme,
              _isLoadingVillages
                  ? 'Loading villages from LGD API...'
                  : 'Select Village from Master',
            ),
            items: [
              ...villages.map(
                (v) => DropdownMenuItem(
                  value: v.villageName,
                  child: Text(v.villageName, overflow: TextOverflow.ellipsis),
                ),
              ),
              const DropdownMenuItem(
                value: 'Other / Not Listed',
                child: Text(
                  'Others (Manual entry)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() {
                      if (val == 'Other / Not Listed') {
                        _isOtherVillage = true;
                        _selectedVillage = 'Other / Not Listed';
                        _circleController.clear();
                        _gramPanchayatController.clear();
                        _policeStationController.clear();
                        _postOfficeController.clear();
                        _psPoController.clear();
                        _lgdCodeController.clear();
                      } else {
                        _isOtherVillage = false;
                        _selectedVillage = val;
                        _autoPopulateVillageMetadata(val);
                      }
                    });
                    _notifyParent();
                  },
          ),

          if (_isOtherVillage) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _otherVillageController,
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(
                theme,
                'Enter Village Name (Not listed in master)',
              ),
              onChanged: (_) => _notifyParent(),
            ),
          ],

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 10),

          // Auto-populated metadata
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Gram Panchayat', theme),
                    TextFormField(
                      controller: _gramPanchayatController,
                      readOnly: widget.isReadOnly,
                      decoration: _inputDecoration(theme, 'Auto-populated GP'),
                      onChanged: (_) => _notifyParent(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('LGD Code', theme),
                    TextFormField(
                      controller: _lgdCodeController,
                      readOnly: widget.isReadOnly,
                      decoration:
                          _inputDecoration(
                            theme,
                            'Enter or auto-populated LGD Code',
                          ).copyWith(
                            suffixIcon: widget.isReadOnly
                                ? const Icon(
                                    Icons.lock_outline,
                                    size: 16,
                                    color: Colors.grey,
                                  )
                                : IconButton(
                                    tooltip: 'Fetch State, District & City from LGD Code',
                                    icon: const Icon(Icons.search, size: 18),
                                    onPressed: () => _searchByVillageOrLgd(
                                      _lgdCodeController.text,
                                    ),
                                  ),
                          ),
                      textInputAction: TextInputAction.search,
                      onFieldSubmitted: widget.isReadOnly
                          ? null
                          : _searchByVillageOrLgd,
                      onChanged: (_) => _notifyParent(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _label('Circle', theme),
          TextFormField(
            controller: _circleController,
            readOnly: widget.isReadOnly,
            decoration: _inputDecoration(theme, 'Auto-populated Circle'),
            onChanged: (_) => _notifyParent(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Police Station', theme),
                    TextFormField(
                      controller: _policeStationController,
                      readOnly: widget.isReadOnly,
                      decoration: _inputDecoration(theme, 'Police Station'),
                      onChanged: (_) => _notifyParent(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Post Office', theme),
                    TextFormField(
                      controller: _postOfficeController,
                      readOnly: widget.isReadOnly,
                      decoration: _inputDecoration(theme, 'Post Office'),
                      onChanged: (_) => _notifyParent(),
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

  Widget _buildIdentityCard(ThemeData theme) {
    return _cardContainer(
      theme: theme,
      title: 'A6–A7: Contact & Identity',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A6: Mobile
          _label('A6. Mobile Number *', theme),
          TextFormField(
            controller: _mobileController,
            readOnly: widget.isReadOnly,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [_IndianMobileInputFormatter()],
            decoration: _inputDecoration(
              theme,
              'Enter 10-digit mobile number',
            ).copyWith(counterText: ''),
            validator: (v) {
              if (v != null && v.isNotEmpty) {
                if (!RegExp(r'^[6-9]\d{9}$').hasMatch(v)) {
                  return 'Must be 10 digits starting with 6, 7, 8, or 9';
                }
              }
              return null;
            },
            onChanged: (_) => _notifyParent(),
          ),
          const SizedBox(height: 16),

          // A7: Aadhaar
          Row(
            children: [
              _label('A7. Aadhaar Number *', theme),
              const Spacer(),
              if (!widget.isReadOnly && _aadhaarController.text.isNotEmpty)
                GestureDetector(
                  onTap: () => setState(() => _maskAadhaar = !_maskAadhaar),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _maskAadhaar
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 16,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _maskAadhaar ? 'Unmask' : 'Mask',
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
          ),
          const SizedBox(height: 6),
          if (widget.isReadOnly)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                _aadhaarController.text.trim().isEmpty
                    ? 'Not provided'
                    : PrivacyMaskUtils.maskAadhaar(_aadhaarController.text),
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
            )
          else ...[
            TextFormField(
              controller: _aadhaarController,
              readOnly: widget.isReadOnly,
              keyboardType: TextInputType.number,
              maxLength: 12,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _inputDecoration(
                theme,
                'Enter 12-digit Aadhaar number',
              ).copyWith(counterText: ''),
              validator: (v) {
                if (v != null && v.isNotEmpty && v.length != 12) {
                  return 'Aadhaar must be exactly 12 digits';
                }
                return null;
              },
              onChanged: (_) => _notifyParent(),
            ),
            if (_maskAadhaar && _aadhaarController.text.length == 12) ...[
              const SizedBox(height: 4),
              Text(
                'Masked Preview: ${PrivacyMaskUtils.maskAadhaar(_aadhaarController.text)}',
                style: GoogleFonts.manrope(
                  fontSize: 11,
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildSurveyAuditCard(ThemeData theme) {
    return _cardContainer(
      theme: theme,
      title: 'A8–A10: Survey Execution & Audit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A8: Survey Date
          _label('A8. Survey Date *', theme),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.outline.withAlpha(80),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 18,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _formatDateDisplay(_surveyDate),
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  if (!widget.isReadOnly)
                    Text(
                      'Change Date',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // A9: Preferred Interview Language
          _label('A9. Preferred Interview Language *', theme),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _preferredLanguage,
            decoration: _inputDecoration(theme, 'Select Language'),
            items: _languages
                .map(
                  (l) => DropdownMenuItem(
                    value: l,
                    child: Text(l, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: widget.isReadOnly
                ? null
                : (val) {
                    setState(() => _preferredLanguage = val);
                    _notifyParent();
                  },
          ),
          if (_preferredLanguage == 'Local language (specify)') ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _localLanguageController,
              readOnly: widget.isReadOnly,
              decoration: _inputDecoration(
                theme,
                'Specify local language (e.g. Meiteilon, Paite)',
              ),
              onChanged: (_) => _notifyParent(),
            ),
          ],
          const SizedBox(height: 16),

          // A10: Enumerator Name & ID
          _label('A10. Enumerator Name *', theme),
          TextFormField(
            controller: _enumeratorController,
            readOnly: widget.isReadOnly,
            decoration: _inputDecoration(theme, 'Enumerator full name'),
            onChanged: (_) => _notifyParent(),
          ),
          const SizedBox(height: 8),
          Text(
            'Enumerator ID: ${widget.initialAnswers['A10_enumerator_id'] ?? SupabaseService.instance.currentUser?.id ?? 'Auto-linked to login'}',
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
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

  Widget _cardContainer({
    required ThemeData theme,
    required String title,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: theme.colorScheme.outline.withAlpha(40)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(ThemeData theme, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.manrope(
        fontSize: 12,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: theme.colorScheme.surface,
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
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

/// Restricts user input so that:
/// - Only numeric digits are accepted
/// - The very first typed character MUST be 6, 7, 8, or 9
/// - Rejects typing or pasting anything starting with 0-5
/// - Max length is capped at 10 digits
class _IndianMobileInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) {
      return newValue;
    }
    // Only numeric digits allowed
    if (!RegExp(r'^\d+$').hasMatch(text)) {
      return oldValue;
    }
    // First digit must strictly be 6, 7, 8, or 9
    if (!RegExp(r'^[6-9]').hasMatch(text)) {
      return oldValue;
    }
    // Maximum 10 digits
    if (text.length > 10) {
      return oldValue;
    }
    return newValue;
  }
}
