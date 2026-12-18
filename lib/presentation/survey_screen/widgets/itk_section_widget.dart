import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/utils/media_capture_helper.dart';
import '../../../theme/app_theme.dart';

const Color _neutralDark = Color(0xFF1E293B);
const String kItkSectionKey = 'H-ITK-SECTION';
const String kItkHoldersDocsKey = 'H-ITK-HOLDERS-DOCS';

const List<String> _kH3PurposeOptions = [
  'Crop management',
  'Crop protection',
  'Storage',
  'Food preservation',
  'Animal management',
  'Herbal medicine',
  'Others (Specify)',
];

const List<String> _kH4EffectivenessOptions = [
  'Low',
  'Medium',
  'High',
  'Not sure',
];

const List<String> _kH5ConstraintOptions = [
  'Lack of awareness',
  'Knowledge not passed to younger generations',
  'Lack of documentation',
  'Labour-intensive / time-consuming',
  'Limited availability of materials',
  'Doubts about effectiveness',
  'Lack of institutional support',
  'Others (Specify)',
];

const List<String> _kH8DocFormatOptions = [
  'Booklet / published material',
  'Written notes / manuscripts',
  'Traditional records',
  'Photographs',
  'Videos / audio recordings',
  'Others (Specify)',
];

class _ItkPracticeEntry {
  final TextEditingController nameCtrl;
  final TextEditingController localNameCtrl;
  final TextEditingController purposeCtrl;
  final TextEditingController methodCtrl;

  _ItkPracticeEntry({
    String name = '',
    String localName = '',
    String purpose = '',
    String method = '',
  }) : nameCtrl = TextEditingController(text: name),
       localNameCtrl = TextEditingController(text: localName),
       purposeCtrl = TextEditingController(text: purpose),
       methodCtrl = TextEditingController(text: method);

  Map<String, dynamic> toJson() => {
    'itk_practice': nameCtrl.text.trim(),
    'local_name': localNameCtrl.text.trim(),
    'purpose_use': purposeCtrl.text.trim(),
    'materials_used': methodCtrl.text.trim(),
  };

  void dispose() {
    nameCtrl.dispose();
    localNameCtrl.dispose();
    purposeCtrl.dispose();
    methodCtrl.dispose();
  }
}

class ItkSectionWidget extends StatefulWidget {
  final Map<String, dynamic> initialAnswers;
  final bool isReadOnly;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;

  const ItkSectionWidget({
    super.key,
    required this.initialAnswers,
    this.isReadOnly = false,
    this.onDataChanged,
  });

  @override
  State<ItkSectionWidget> createState() => ItkSectionWidgetState();
}

class ItkSectionWidgetState extends State<ItkSectionWidget> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String? _h1Aware; // Yes / No
  String? _h2StillUse; // Yes / No
  final Set<String> _h3Purposes = {};
  final TextEditingController _h3OtherCtrl = TextEditingController();
  String? _h4Effectiveness; // Low / Medium / High / Not sure
  final Set<String> _h5Constraints = {};
  final TextEditingController _h5OtherCtrl = TextEditingController();

  final List<_ItkPracticeEntry> _h6Practices = [];

  String? _h7HasHolders; // Yes / No / Not sure
  final List<Map<String, dynamic>> _h7Holders = [];

  String? _h8HasDocs; // Yes / No / Not sure
  final Set<String> _h8DocFormats = {};
  final TextEditingController _h8OtherCtrl = TextEditingController();
  String _h8AttachmentRef = '';

  final TextEditingController _h9SupportCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    if (_h6Practices.isEmpty) {
      _h6Practices.add(_ItkPracticeEntry());
    }
  }

  void _loadInitialData() {
    final saved = widget.initialAnswers[kItkSectionKey];
    final map = saved is Map
        ? Map<String, dynamic>.from(saved)
        : widget.initialAnswers;

    _h1Aware = map['H1_aware']?.toString();
    _h2StillUse = map['H2_still_use']?.toString();

    if (map['H3_purposes'] is List) {
      _h3Purposes.addAll(
        (map['H3_purposes'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _h3OtherCtrl.text = map['H3_other']?.toString() ?? '';
    _h4Effectiveness = map['H4_effectiveness']?.toString();

    if (map['H5_constraints'] is List) {
      _h5Constraints.addAll(
        (map['H5_constraints'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _h5OtherCtrl.text = map['H5_other']?.toString() ?? '';

    if (map['H6_practices'] is List) {
      for (final item in (map['H6_practices'] as List)) {
        if (item is Map) {
          _h6Practices.add(
            _ItkPracticeEntry(
              name: item['itk_practice']?.toString() ?? '',
              localName: item['local_name']?.toString() ?? '',
              purpose: item['purpose_use']?.toString() ?? '',
              method: item['materials_used']?.toString() ?? '',
            ),
          );
        }
      }
    }

    // Also hydrate H7-H8 from legacy kItkHoldersDocsKey if present
    final rawLegacy = widget.initialAnswers[kItkHoldersDocsKey];
    Map<String, dynamic> legacyMap = {};
    if (rawLegacy is Map) {
      legacyMap = Map<String, dynamic>.from(rawLegacy);
    } else if (rawLegacy is String && rawLegacy.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLegacy);
        if (decoded is Map) legacyMap = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    _h7HasHolders = map['H7_has_holders']?.toString();
    final holdersSrc = map['H7_holders'] ?? legacyMap['knowledge_holders'];
    if (holdersSrc is List) {
      for (final h in holdersSrc) {
        if (h is Map) _h7Holders.add(Map<String, dynamic>.from(h));
      }
      if (_h7HasHolders == null && _h7Holders.isNotEmpty) {
        _h7HasHolders = 'Yes';
      }
    }

    _h8HasDocs =
        map['H8_has_docs']?.toString() ??
        (legacyMap['has_written_docs'] == true
            ? 'Yes'
            : (legacyMap['has_written_docs'] == false ? 'No' : null));
    final formatsSrc = map['H8_doc_formats'] ?? legacyMap['doc_formats'];
    if (formatsSrc is List) {
      _h8DocFormats.addAll(
        formatsSrc.map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _h8OtherCtrl.text = map['H8_other']?.toString() ?? '';
    _h8AttachmentRef =
        (map['H8_attachment_ref'] ?? legacyMap['doc_attachment_ref'] ?? '')
            .toString();

    _h9SupportCtrl.text = map['H9_support_required']?.toString() ?? '';
  }

  @override
  void dispose() {
    _h3OtherCtrl.dispose();
    _h5OtherCtrl.dispose();
    for (final p in _h6Practices) {
      p.dispose();
    }
    _h8OtherCtrl.dispose();
    _h9SupportCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> buildPayload() {
    final isAware = _h1Aware == 'Yes';
    final isUsed = isAware && _h2StillUse == 'Yes';

    final practicesJson = isUsed
        ? _h6Practices
              .map((p) => p.toJson())
              .where(
                (m) =>
                    (m['itk_practice'] as String).isNotEmpty ||
                    (m['local_name'] as String).isNotEmpty ||
                    (m['purpose_use'] as String).isNotEmpty ||
                    (m['materials_used'] as String).isNotEmpty,
              )
              .toList()
        : <Map<String, dynamic>>[];

    final hData = <String, dynamic>{
      'H1_aware': _h1Aware,
      'H2_still_use': isAware ? _h2StillUse : null,
      'H3_purposes': isUsed ? _h3Purposes.toList() : <String>[],
      'H3_other': isUsed && _h3Purposes.contains('Others (Specify)')
          ? _h3OtherCtrl.text.trim()
          : '',
      'H4_effectiveness': isUsed ? _h4Effectiveness : null,
      'H5_constraints': isAware ? _h5Constraints.toList() : <String>[],
      'H5_other': isAware && _h5Constraints.contains('Others (Specify)')
          ? _h5OtherCtrl.text.trim()
          : '',
      'H6_practices': practicesJson,
      'H7_has_holders': isAware ? _h7HasHolders : null,
      'H7_holders': isAware && _h7HasHolders == 'Yes'
          ? _h7Holders
          : <Map<String, dynamic>>[],
      'H8_has_docs': isAware ? _h8HasDocs : null,
      'H8_doc_formats': isAware && _h8HasDocs == 'Yes'
          ? _h8DocFormats.toList()
          : <String>[],
      'H8_other': isAware &&
              _h8HasDocs == 'Yes' &&
              _h8DocFormats.contains('Others (Specify)')
          ? _h8OtherCtrl.text.trim()
          : '',
      'H8_attachment_ref': isAware && _h8HasDocs == 'Yes'
          ? _h8AttachmentRef
          : '',
      'H9_support_required': isAware ? _h9SupportCtrl.text.trim() : '',
    };

    final legacyPayload = <String, dynamic>{
      'knowledge_holders': hData['H7_holders'],
      'has_written_docs': _h8HasDocs == 'Yes'
          ? true
          : (_h8HasDocs == 'No' ? false : null),
      'doc_formats': hData['H8_doc_formats'],
      'doc_attachment_ref': hData['H8_attachment_ref'],
      'preservation_support': <String>[],
    };

    return {kItkSectionKey: hData, kItkHoldersDocsKey: legacyPayload, ...hData};
  }

  void saveData() {
    final payload = buildPayload();
    widget.initialAnswers.addAll(payload);
    widget.onDataChanged?.call(payload);
  }

  void _emitChanged() {
    saveData();
  }

  bool validate() {
    return _formKey.currentState?.validate() ?? true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAware = _h1Aware == 'Yes';
    final isUsed = isAware && _h2StillUse == 'Yes';

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.menu_book_outlined, color: AppTheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Section H — Indigenous Technical Knowledge (ITK)',
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Traditional practices, knowledge holders, documentation & support',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Card 1: H1–H5 ───────────────────────────────────────────────────
          _card(
            title: 'H1–H5. ITK Awareness, Usage & Constraints',
            icon: Icons.psychology_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _questionText(
                  'H1. Are you aware of traditional/indigenous farming practices (ITK)?',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['Yes', 'No'].map((opt) {
                    return _singleChoiceChip(opt, _h1Aware == opt, () {
                      setState(() => _h1Aware = opt);
                      _emitChanged();
                    });
                  }).toList(),
                ),
                if (isAware) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  _questionText(
                    'H2. Do you still use any traditional/indigenous practices in your farming?',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Yes', 'No'].map((opt) {
                      return _singleChoiceChip(opt, _h2StillUse == opt, () {
                        setState(() => _h2StillUse = opt);
                        _emitChanged();
                      });
                    }).toList(),
                  ),
                  if (isUsed) ...[
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    _questionText(
                      'H3. For what purposes do you use traditional practices?',
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Select all that apply.',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _kH3PurposeOptions.map((opt) {
                        final sel = _h3Purposes.contains(opt);
                        return _multiFilterChip(opt, sel, (v) {
                          setState(() {
                            if (v) {
                              _h3Purposes.add(opt);
                            } else {
                              _h3Purposes.remove(opt);
                            }
                          });
                          _emitChanged();
                        });
                      }).toList(),
                    ),
                    if (_h3Purposes.contains('Others (Specify)')) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _h3OtherCtrl,
                        readOnly: widget.isReadOnly,
                        decoration: _inputDecoration(
                          theme,
                          'Specify other ITK purpose',
                        ),
                        onChanged: (_) => _emitChanged(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    _questionText(
                      'H4. How effective do you find ITK practices? ',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _kH4EffectivenessOptions.map((opt) {
                        return _singleChoiceChip(
                          opt,
                          _h4Effectiveness == opt,
                          () {
                            setState(() => _h4Effectiveness = opt);
                            _emitChanged();
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  _questionText(
                    'H5. What are the main constraints in using ITK?',
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Select all that apply.',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _kH5ConstraintOptions.map((opt) {
                      final sel = _h5Constraints.contains(opt);
                      return _multiFilterChip(opt, sel, (v) {
                        setState(() {
                          if (v) {
                            _h5Constraints.add(opt);
                          } else {
                            _h5Constraints.remove(opt);
                          }
                        });
                        _emitChanged();
                      });
                    }).toList(),
                  ),
                  if (_h5Constraints.contains('Others (Specify)')) ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _h5OtherCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: _inputDecoration(
                        theme,
                        'Specify other constraint',
                      ),
                      onChanged: (_) => _emitChanged(),
                    ),
                  ],
                ],
              ],
            ),
          ),

          if (isUsed) ...[
            const SizedBox(height: 14),
            // ── Card 2: H6 Traditional Practices Used ─────────────────────────
            _card(
              title: 'H6. Traditional Practices Used',
              icon: Icons.agriculture_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _questionText(
                    'Specify the traditional practices used in agricultural and livestock production, management and other farming activities.',
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(_h6Practices.length, (idx) {
                    final entry = _h6Practices[idx];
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Practice ${idx + 1}',
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ),
                              if (_h6Practices.length > 1 && !widget.isReadOnly)
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      final removed = _h6Practices.removeAt(
                                        idx,
                                      );
                                      removed.dispose();
                                    });
                                    _emitChanged();
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: entry.nameCtrl,
                            readOnly: widget.isReadOnly,
                            decoration: _inputDecoration(
                              theme,
                              'Name of traditional practice',
                            ),
                            onChanged: (_) => _emitChanged(),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: entry.localNameCtrl,
                            readOnly: widget.isReadOnly,
                            decoration: _inputDecoration(
                              theme,
                              'Local / indigenous name',
                            ),
                            onChanged: (_) => _emitChanged(),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: entry.purposeCtrl,
                            readOnly: widget.isReadOnly,
                            decoration: _inputDecoration(
                              theme,
                              'Purpose (crop, livestock, storage, etc.)',
                            ),
                            onChanged: (_) => _emitChanged(),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: entry.methodCtrl,
                            readOnly: widget.isReadOnly,
                            maxLines: 2,
                            decoration: _inputDecoration(
                              theme,
                              'Method / how the practice is followed',
                            ),
                            onChanged: (_) => _emitChanged(),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (!widget.isReadOnly)
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _h6Practices.add(_ItkPracticeEntry()));
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(
                        'Add Another Practice',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ),
          ],

          if (isAware) ...[
            const SizedBox(height: 14),
            // ── Card 3: H7, H8, H9 ────────────────────────────────────────────
            _card(
              title: 'H7–H9. Knowledge Holders, Documentation & Support',
              icon: Icons.groups_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _questionText(
                    'H7. Are there any traditional knowledge holders in your household or village who possess knowledge of ITK?',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Yes', 'No', 'Not sure'].map((opt) {
                      return _singleChoiceChip(opt, _h7HasHolders == opt, () {
                        setState(() {
                          _h7HasHolders = opt;
                          if (opt == 'Yes' && _h7Holders.isEmpty) {
                            _h7Holders.add({
                              'name': '',
                              'village': '',
                              'contact': '',
                              'area': '',
                              'consent': false,
                            });
                          }
                        });
                        _emitChanged();
                      });
                    }).toList(),
                  ),
                  if (_h7HasHolders == 'Yes') ...[
                    const SizedBox(height: 12),
                    ...List.generate(_h7Holders.length, (idx) {
                      final h = _h7Holders[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.grey.shade50,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Knowledge Holder ${idx + 1}',
                                        style: GoogleFonts.manrope(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.primary,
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
                                        onPressed: () {
                                          setState(
                                            () => _h7Holders.removeAt(idx),
                                          );
                                          _emitChanged();
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  initialValue: h['name']?.toString() ?? '',
                                  readOnly: widget.isReadOnly,
                                  decoration: _inputDecoration(
                                    theme,
                                    'Name of knowledge holder',
                                  ),
                                  onChanged: (v) {
                                    h['name'] = v;
                                    _emitChanged();
                                  },
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        initialValue:
                                            h['village']?.toString() ?? '',
                                        readOnly: widget.isReadOnly,
                                        decoration: _inputDecoration(
                                          theme,
                                          'Village / locality',
                                        ),
                                        onChanged: (v) {
                                          h['village'] = v;
                                          _emitChanged();
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        initialValue:
                                            h['contact']?.toString() ?? '',
                                        readOnly: widget.isReadOnly,
                                        keyboardType: TextInputType.phone,
                                        maxLength: 10,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(10),
                                        ],
                                        decoration: _inputDecoration(
                                          theme,
                                          'Contact number (optional)',
                                        ).copyWith(counterText: ''),
                                        validator: (v) {
                                          final trimmed = v?.trim() ?? '';
                                          if (trimmed.isNotEmpty &&
                                              !RegExp(
                                                r'^[6-9]\d{9}$',
                                              ).hasMatch(trimmed)) {
                                            return 'Must be 10 digits starting with 6, 7, 8, or 9';
                                          }
                                          return null;
                                        },
                                        onChanged: (v) {
                                          h['contact'] = v;
                                          _emitChanged();
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  initialValue: h['area']?.toString() ?? '',
                                  readOnly: widget.isReadOnly,
                                  decoration: _inputDecoration(
                                    theme,
                                    'Area of traditional knowledge',
                                  ),
                                  onChanged: (v) {
                                    h['area'] = v;
                                    _emitChanged();
                                  },
                                ),
                                CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  value: h['consent'] as bool? ?? false,
                                  onChanged: widget.isReadOnly
                                      ? null
                                      : (v) {
                                          setState(
                                            () => h['consent'] = v ?? false,
                                          );
                                          _emitChanged();
                                        },
                                  title: Text(
                                    'Consent given to record & acknowledge knowledge',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    if (!widget.isReadOnly)
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _h7Holders.add({
                              'name': '',
                              'village': '',
                              'contact': '',
                              'area': '',
                              'consent': false,
                            });
                          });
                          _emitChanged();
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(
                          'Add Another Knowledge Holder',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  _questionText(
                    'H8. Is any written or recorded documentation available on these traditional practices?',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Yes', 'No', 'Not sure'].map((opt) {
                      return _singleChoiceChip(opt, _h8HasDocs == opt, () {
                        setState(() => _h8HasDocs = opt);
                        _emitChanged();
                      });
                    }).toList(),
                  ),
                  if (_h8HasDocs == 'Yes') ...[
                    const SizedBox(height: 12),
                    _subLabel('What form of documentation is available?'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _kH8DocFormatOptions.map((fmt) {
                        final sel = _h8DocFormats.contains(fmt);
                        return _multiFilterChip(fmt, sel, (v) {
                          setState(() {
                            if (v) {
                              _h8DocFormats.add(fmt);
                            } else {
                              _h8DocFormats.remove(fmt);
                            }
                          });
                          _emitChanged();
                        });
                      }).toList(),
                    ),
                    if (_h8DocFormats.contains('Others (Specify)')) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _h8OtherCtrl,
                        readOnly: widget.isReadOnly,
                        decoration: _inputDecoration(
                          theme,
                          'Specify other documentation format',
                        ),
                        onChanged: (_) => _emitChanged(),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: widget.isReadOnly
                              ? null
                              : () async {
                                  final path =
                                      await MediaCaptureHelper.pickImagePath(
                                        context,
                                        fallbackPrefix: 'itk_doc',
                                        existingRef: _h8AttachmentRef,
                                      );
                                  if (!mounted || path == null) return;
                                  setState(() => _h8AttachmentRef = path);
                                  _emitChanged();
                                },
                          icon: Icon(
                            _h8AttachmentRef.isNotEmpty
                                ? Icons.check_circle_outline
                                : Icons.attach_file_rounded,
                            size: 16,
                          ),
                          label: Text(
                            _h8AttachmentRef.isNotEmpty
                                ? 'Attachment Saved Offline'
                                : 'Attach Photo / Document (Optional)',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (_h8AttachmentRef.isNotEmpty &&
                            !widget.isReadOnly) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            tooltip: 'Remove attachment',
                            onPressed: () {
                              setState(() => _h8AttachmentRef = '');
                              _emitChanged();
                            },
                          ),
                        ],
                      ],
                    ),
                    if (_h8AttachmentRef.isNotEmpty)
                      MediaCaptureHelper.buildPhotoPreview(
                        context,
                        path: _h8AttachmentRef,
                        isReadOnly: widget.isReadOnly,
                        onRemove: () {
                          setState(() => _h8AttachmentRef = '');
                          _emitChanged();
                        },
                      ),
                    if (_h8AttachmentRef.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Ref: $_h8AttachmentRef (queued for sync)',
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  _questionText('H9. Support required and suggestions'),
                  const SizedBox(height: 2),
                  Text(
                    'What support would your household / practitioner require to preserve, learn or promote traditional/indigenous farming practices?',
                    style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _h9SupportCtrl,
                    readOnly: widget.isReadOnly,
                    maxLines: 3,
                    decoration: _inputDecoration(
                      theme,
                      'Enter the support required, suggestions and specific needs of the household / knowledge holder...',
                    ),
                    onChanged: (_) => _emitChanged(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'The enumerator may update this response after consulting the household or identified traditional knowledge holders.',
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _card({
    required String title,
    required IconData icon,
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
      ),
    );
  }

  Widget _questionText(String text) {
    return Text(
      text,
      style: GoogleFonts.manrope(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: _neutralDark,
      ),
    );
  }

  Widget _subLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.manrope(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: _neutralDark,
        ),
      ),
    );
  }

  Widget _singleChoiceChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: selected ? AppTheme.primary : _neutralDark,
        ),
      ),
      selected: selected,
      selectedColor: AppTheme.primaryContainer,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? AppTheme.primary : Colors.grey.shade300,
        width: selected ? 1.5 : 1.0,
      ),
      onSelected: widget.isReadOnly ? null : (_) => onTap(),
    );
  }

  Widget _multiFilterChip(
    String label,
    bool selected,
    ValueChanged<bool> onChanged,
  ) {
    return FilterChip(
      label: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: selected ? AppTheme.primary : _neutralDark,
        ),
      ),
      selected: selected,
      selectedColor: AppTheme.primaryContainer,
      backgroundColor: Colors.white,
      checkmarkColor: AppTheme.primary,
      side: BorderSide(
        color: selected ? AppTheme.primary : Colors.grey.shade300,
        width: selected ? 1.5 : 1.0,
      ),
      onSelected: widget.isReadOnly ? null : onChanged,
    );
  }

  InputDecoration _inputDecoration(ThemeData theme, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.manrope(fontSize: 13, color: Colors.grey.shade500),
      isDense: true,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
        borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );
  }
}
