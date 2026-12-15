import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

const Color _neutralDark = Color(0xFF1E293B);
const String kClimateChangeKey = 'F-CLIMATE-CHANGE';

const List<String> _kF4ChangesOptions = [
  'Increase in temperature',
  'Irregular rainfall',
  'Delayed onset of monsoon',
  'Increase in drought events',
  'Increase in flood events',
  'Early withdrawal of rainfall',
  'Others (Specify)',
];

const List<String> _kF5ImpactOptions = [
  'Reduced yield',
  'Crop failure',
  'Increased pest/disease incidence',
  'Soil moisture loss',
  'Water scarcity',
  'Others (Specify)',
];

const List<String> _kF8AdaptationOptions = [
  'Improved / drought-tolerant varieties',
  'Crop diversification',
  'Change in sowing dates',
  'Water conservation',
  'Agroforestry',
  'Soil moisture conservation (mulching, biochar etc.)',
  'Others (Specify)',
];

class ClimateChangeSectionWidget extends StatefulWidget {
  final Map<String, dynamic> initialAnswers;
  final bool isReadOnly;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;

  const ClimateChangeSectionWidget({
    super.key,
    required this.initialAnswers,
    this.isReadOnly = false,
    this.onDataChanged,
  });

  @override
  State<ClimateChangeSectionWidget> createState() =>
      ClimateChangeSectionWidgetState();
}

class ClimateChangeSectionWidgetState extends State<ClimateChangeSectionWidget> {
  String? _f1ObservedChange; // Yes / No / Not sure
  final Set<String> _f4Changes = {};
  final TextEditingController _f4OtherCtrl = TextEditingController();

  String? _f2CropLoss; // Yes / No / Not sure
  final TextEditingController _f2AffectedCropsCtrl = TextEditingController();
  final TextEditingController _f2CropLossDescCtrl = TextEditingController();

  final Set<String> _f5Impacts = {};
  final TextEditingController _f5OtherCtrl = TextEditingController();

  String? _f7AdoptedPractices; // Yes / No
  final Set<String> _f8Strategies = {};
  final TextEditingController _f8OtherCtrl = TextEditingController();

  bool get _hasClimateImpactInSectionD {
    final ans = widget.initialAnswers;
    final raw = ans.toString().toLowerCase();
    return raw.contains('climate change/rainfall variability') ||
        raw.contains('climatic factor') ||
        raw.contains('climate / disaster');
  }

  bool get _showF5 => _f2CropLoss == 'Yes' || _hasClimateImpactInSectionD;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    final saved = widget.initialAnswers[kClimateChangeKey];
    final map = saved is Map
        ? Map<String, dynamic>.from(saved)
        : widget.initialAnswers;

    _f1ObservedChange = map['F1_observed_change']?.toString();
    if (map['F4_changes_observed'] is List) {
      _f4Changes.addAll(
        (map['F4_changes_observed'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _f4OtherCtrl.text = map['F4_other']?.toString() ?? '';

    _f2CropLoss = map['F2_crop_loss']?.toString();
    _f2AffectedCropsCtrl.text = map['F2_affected_crops']?.toString() ?? '';
    _f2CropLossDescCtrl.text =
        map['F2_crop_loss_description']?.toString() ?? '';

    if (map['F5_impacts_experienced'] is List) {
      _f5Impacts.addAll(
        (map['F5_impacts_experienced'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _f5OtherCtrl.text = map['F5_other']?.toString() ?? '';

    _f7AdoptedPractices = map['F7_adopted_practices']?.toString();
    if (map['F8_adaptation_strategies'] is List) {
      _f8Strategies.addAll(
        (map['F8_adaptation_strategies'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _f8OtherCtrl.text = map['F8_other']?.toString() ?? '';
  }

  @override
  void dispose() {
    _f4OtherCtrl.dispose();
    _f2AffectedCropsCtrl.dispose();
    _f2CropLossDescCtrl.dispose();
    _f5OtherCtrl.dispose();
    _f8OtherCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> buildPayload() {
    final fData = <String, dynamic>{
      'F1_observed_change': _f1ObservedChange,
      'F4_changes_observed':
          _f1ObservedChange == 'Yes' ? _f4Changes.toList() : <String>[],
      'F4_other': _f1ObservedChange == 'Yes' &&
              _f4Changes.contains('Others (Specify)')
          ? _f4OtherCtrl.text.trim()
          : '',
      'F2_crop_loss': _f2CropLoss,
      'F2_affected_crops':
          _f2CropLoss == 'Yes' ? _f2AffectedCropsCtrl.text.trim() : '',
      'F2_crop_loss_description':
          _f2CropLoss == 'Yes' ? _f2CropLossDescCtrl.text.trim() : '',
      'F5_impacts_experienced':
          _showF5 ? _f5Impacts.toList() : <String>[],
      'F5_other': _showF5 && _f5Impacts.contains('Others (Specify)')
          ? _f5OtherCtrl.text.trim()
          : '',
      'F7_adopted_practices': _f7AdoptedPractices,
      'F8_adaptation_strategies':
          _f7AdoptedPractices == 'Yes' ? _f8Strategies.toList() : <String>[],
      'F8_other': _f7AdoptedPractices == 'Yes' &&
              _f8Strategies.contains('Others (Specify)')
          ? _f8OtherCtrl.text.trim()
          : '',
    };
    return {
      kClimateChangeKey: fData,
      ...fData,
    };
  }

  void saveData() {
    final payload = buildPayload();
    widget.initialAnswers.addAll(payload);
    widget.onDataChanged?.call(payload);
  }

  void _emitChanged() {
    saveData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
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
              const Icon(Icons.wb_sunny_outlined, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Section F — Climate Change',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Climate observations, crop loss impacts & adaptation practices',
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

        // ── Card 1: F1 & F4 ─────────────────────────────────────────────────
        _card(
          title: 'F1. Climate Change Observations',
          icon: Icons.thermostat_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _questionText(
                'F1. Have you observed changes in climate over the last 10–15 years?',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Yes', 'No', 'Not sure'].map((opt) {
                  return _singleChoiceChip(
                    opt,
                    _f1ObservedChange == opt,
                    () {
                      setState(() => _f1ObservedChange = opt);
                      _emitChanged();
                    },
                  );
                }).toList(),
              ),
              if (_f1ObservedChange == 'Yes') ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText('F4. What changes have you observed?'),
                const SizedBox(height: 2),
                Text(
                  'Select all applicable changes.',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kF4ChangesOptions.map((opt) {
                    final sel = _f4Changes.contains(opt);
                    return _multiFilterChip(opt, sel, (v) {
                      setState(() {
                        if (v) {
                          _f4Changes.add(opt);
                        } else {
                          _f4Changes.remove(opt);
                        }
                      });
                      _emitChanged();
                    });
                  }).toList(),
                ),
                if (_f4Changes.contains('Others (Specify)')) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _f4OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other climate change observed',
                    ),
                    onChanged: (_) => _emitChanged(),
                  ),
                ],
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // ── Card 2: F2 & F5 ─────────────────────────────────────────────────
        _card(
          title: 'F2. Crop Loss & Climate Impacts',
          icon: Icons.grain_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _questionText(
                'F2. Have you experienced crop loss due to climatic factors?',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Yes', 'No', 'Not sure'].map((opt) {
                  return _singleChoiceChip(
                    opt,
                    _f2CropLoss == opt,
                    () {
                      setState(() => _f2CropLoss = opt);
                      _emitChanged();
                    },
                  );
                }).toList(),
              ),
              if (_f2CropLoss == 'Yes') ...[
                const SizedBox(height: 14),
                _subLabel('Affected crop(s)'),
                TextFormField(
                  controller: _f2AffectedCropsCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: _inputDecoration(theme, 'Enter crop name(s)'),
                  onChanged: (_) => _emitChanged(),
                ),
                const SizedBox(height: 12),
                _subLabel('Briefly describe the crop loss'),
                TextFormField(
                  controller: _f2CropLossDescCtrl,
                  readOnly: widget.isReadOnly,
                  maxLines: 3,
                  decoration: _inputDecoration(
                    theme,
                    'Describe the climatic event and its effect on crops',
                  ),
                  onChanged: (_) => _emitChanged(),
                ),
              ],
              if (_showF5) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText('F5. Type of impacts experienced'),
                const SizedBox(height: 2),
                Text(
                  'What impacts have you experienced due to climatic factors?',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kF5ImpactOptions.map((opt) {
                    final sel = _f5Impacts.contains(opt);
                    return _multiFilterChip(opt, sel, (v) {
                      setState(() {
                        if (v) {
                          _f5Impacts.add(opt);
                        } else {
                          _f5Impacts.remove(opt);
                        }
                      });
                      _emitChanged();
                    });
                  }).toList(),
                ),
                if (_f5Impacts.contains('Others (Specify)')) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _f5OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other impact experienced',
                    ),
                    onChanged: (_) => _emitChanged(),
                  ),
                ],
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // ── Card 3: F7 & F8 ─────────────────────────────────────────────────
        _card(
          title: 'F7. Adoption of Climate Adaptation Practices',
          icon: Icons.eco_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _questionText(
                'F7. Have you adopted any practices to cope with climate change?',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Yes', 'No'].map((opt) {
                  return _singleChoiceChip(
                    opt,
                    _f7AdoptedPractices == opt,
                    () {
                      setState(() => _f7AdoptedPractices = opt);
                      _emitChanged();
                    },
                  );
                }).toList(),
              ),
              if (_f7AdoptedPractices == 'Yes') ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText('F8. Adaptation Strategies Used'),
                const SizedBox(height: 2),
                Text(
                  'Select all applicable options.',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kF8AdaptationOptions.map((opt) {
                    final sel = _f8Strategies.contains(opt);
                    return _multiFilterChip(opt, sel, (v) {
                      setState(() {
                        if (v) {
                          _f8Strategies.add(opt);
                        } else {
                          _f8Strategies.remove(opt);
                        }
                      });
                      _emitChanged();
                    });
                  }).toList(),
                ),
                if (_f8Strategies.contains('Others (Specify)')) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _f8OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other adaptation strategy',
                    ),
                    onChanged: (_) => _emitChanged(),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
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
