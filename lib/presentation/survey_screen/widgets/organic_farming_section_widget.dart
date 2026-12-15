import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

const Color _neutralDark = Color(0xFF1E293B);
const String kOrganicFarmingKey = 'G-ORGANIC-FARMING';

const List<String> _kG1Options = [
  'Yes, practicing',
  'Yes, heard about',
  'Not aware exactly',
];

const List<String> _kG2Options = [
  'Farming without chemicals',
  'Use of natural inputs',
  'Traditional farming',
  'Not sure',
  'Others (Specify)',
];

const List<String> _kG3Options = [
  'FYM or Compost',
  'Vermicompost',
  'Bio-fertilizers',
  'Jeevamrit',
  'Green manure',
  'Crop residues',
  'Mulching',
  'Crop rotation',
  'Agroforestry',
  'Others (Specify)',
  'None',
];

const List<String> _kG5Options = [
  'Yes, registered',
  'No',
  'Applied / pending',
  'Not sure',
];

class OrganicFarmingSectionWidget extends StatefulWidget {
  final Map<String, dynamic> initialAnswers;
  final bool isReadOnly;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;

  const OrganicFarmingSectionWidget({
    super.key,
    required this.initialAnswers,
    this.isReadOnly = false,
    this.onDataChanged,
  });

  @override
  State<OrganicFarmingSectionWidget> createState() =>
      OrganicFarmingSectionWidgetState();
}

class OrganicFarmingSectionWidgetState
    extends State<OrganicFarmingSectionWidget> {
  String? _g1HeardAbout;
  String? _g2Understanding;
  final TextEditingController _g2OtherCtrl = TextEditingController();

  final Set<String> _g3Inputs = {};
  final TextEditingController _g3OtherCtrl = TextEditingController();

  String? _g4CertificationAware; // Yes / No

  String? _g5Registered;
  String? _g5RegistrationStatus; // Applied / Obtained / Pending
  final TextEditingController _g5DetailsCtrl = TextEditingController();
  String? _g5SupportInterest; // Yes / No

  bool get _showG2 =>
      _g1HeardAbout == 'Yes, practicing' || _g1HeardAbout == 'Yes, heard about';

  bool get _showG3 => _g1HeardAbout == 'Yes, practicing';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    final saved = widget.initialAnswers[kOrganicFarmingKey];
    final map = saved is Map
        ? Map<String, dynamic>.from(saved)
        : widget.initialAnswers;

    _g1HeardAbout = map['G1_heard_about']?.toString();
    final rawG2 = map['G2_understanding']?.toString();
    _g2Understanding = (rawG2 != null && rawG2.toLowerCase().startsWith('other'))
        ? 'Others (Specify)'
        : rawG2;
    _g2OtherCtrl.text = map['G2_other']?.toString() ?? '';

    if (map['G3_inputs_used'] is List) {
      _g3Inputs.addAll(
        (map['G3_inputs_used'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _g3OtherCtrl.text = map['G3_other']?.toString() ?? '';

    _g4CertificationAware = map['G4_certification_aware']?.toString();

    _g5Registered = map['G5_registered']?.toString();
    _g5RegistrationStatus = map['G5_registration_status']?.toString();
    _g5DetailsCtrl.text = map['G5_registration_details']?.toString() ?? '';
    _g5SupportInterest = map['G5_registration_support_interest']?.toString();
  }

  @override
  void dispose() {
    _g2OtherCtrl.dispose();
    _g3OtherCtrl.dispose();
    _g5DetailsCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> buildPayload() {
    final gData = <String, dynamic>{
      'G1_heard_about': _g1HeardAbout,
      'G2_understanding': _showG2 ? _g2Understanding : null,
      'G2_other': _showG2 && _g2Understanding == 'Others (Specify)'
          ? _g2OtherCtrl.text.trim()
          : '',
      'G3_inputs_used': _showG3 ? _g3Inputs.toList() : <String>[],
      'G3_other': _showG3 && _g3Inputs.contains('Others (Specify)')
          ? _g3OtherCtrl.text.trim()
          : '',
      'G4_certification_aware': _g4CertificationAware,
      'G5_registered': _g5Registered,
      'G5_registration_status':
          _g5Registered == 'Yes, registered' ? _g5RegistrationStatus : null,
      'G5_registration_details': _g5Registered == 'Yes, registered'
          ? _g5DetailsCtrl.text.trim()
          : '',
      'G5_registration_support_interest':
          _g5Registered == 'No' ? _g5SupportInterest : null,
    };
    return {
      kOrganicFarmingKey: gData,
      ...gData,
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
              const Icon(Icons.spa_outlined, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Section G — Organic & Natural Farming',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Awareness, organic inputs, certification & farmer registration',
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

        // ── Card 1: G1, G2, G3 ──────────────────────────────────────────────
        _card(
          title: 'G1–G3. Awareness & Organic Practices',
          icon: Icons.eco_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _questionText(
                'G1. Have you heard about organic / natural farming practices before?',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kG1Options.map((opt) {
                  return _singleChoiceChip(
                    opt,
                    _g1HeardAbout == opt,
                    () {
                      setState(() => _g1HeardAbout = opt);
                      _emitChanged();
                    },
                  );
                }).toList(),
              ),
              if (_showG2) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText('G2. Understanding of Organic Farming'),
                const SizedBox(height: 2),
                Text(
                  'What do you understand by organic farming?',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kG2Options.map((opt) {
                    return _singleChoiceChip(
                      opt,
                      _g2Understanding == opt,
                      () {
                        setState(() => _g2Understanding = opt);
                        _emitChanged();
                      },
                    );
                  }).toList(),
                ),
                if (_g2Understanding == 'Others (Specify)') ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _g2OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other understanding of organic farming',
                    ),
                    onChanged: (_) => _emitChanged(),
                  ),
                ],
              ],
              if (_showG3) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText('G3. Organic Inputs and Practices'),
                const SizedBox(height: 2),
                Text(
                  'Which organic inputs/practices do you use on your farm? Select all applicable options. If none are used, select None.',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kG3Options.map((opt) {
                    final sel = _g3Inputs.contains(opt);
                    return _multiFilterChip(opt, sel, (v) {
                      setState(() {
                        if (v) {
                          if (opt == 'None') {
                            _g3Inputs.clear();
                          } else {
                            _g3Inputs.remove('None');
                          }
                          _g3Inputs.add(opt);
                        } else {
                          _g3Inputs.remove(opt);
                        }
                      });
                      _emitChanged();
                    });
                  }).toList(),
                ),
                if (_g3Inputs.contains('Others (Specify)')) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _g3OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other organic input / practice',
                    ),
                    onChanged: (_) => _emitChanged(),
                  ),
                ],
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // ── Card 2: G4 & G5 ─────────────────────────────────────────────────
        _card(
          title: 'G4–G5. Certification & Registration',
          icon: Icons.verified_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _questionText('G4. Awareness of Organic Certification'),
              const SizedBox(height: 2),
              Text(
                'Are you aware of organic certification?',
                style: GoogleFonts.manrope(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Yes', 'No'].map((opt) {
                  return _singleChoiceChip(
                    opt,
                    _g4CertificationAware == opt,
                    () {
                      setState(() => _g4CertificationAware = opt);
                      _emitChanged();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),
              _questionText('G5. Organic / Natural Farming Registration'),
              const SizedBox(height: 2),
              Text(
                'Are you registered as an organic / natural farmer?',
                style: GoogleFonts.manrope(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kG5Options.map((opt) {
                  return _singleChoiceChip(
                    opt,
                    _g5Registered == opt,
                    () {
                      setState(() => _g5Registered = opt);
                      _emitChanged();
                    },
                  );
                }).toList(),
              ),
              if (_g5Registered == 'Yes, registered') ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _subLabel('If Yes — Registration status'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ['Applied', 'Obtained', 'Pending'].map((st) {
                          return _singleChoiceChip(
                            st,
                            _g5RegistrationStatus == st,
                            () {
                              setState(() => _g5RegistrationStatus = st);
                              _emitChanged();
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      _subLabel('Registration / agency details (optional)'),
                      TextFormField(
                        controller: _g5DetailsCtrl,
                        readOnly: widget.isReadOnly,
                        decoration: _inputDecoration(
                          theme,
                          'Enter certification agency / registration details',
                        ),
                        onChanged: (_) => _emitChanged(),
                      ),
                    ],
                  ),
                ),
              ],
              if (_g5Registered == 'No') ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _subLabel('If No — Are you interested in registration support?'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ['Yes', 'No'].map((opt) {
                          return _singleChoiceChip(
                            opt,
                            _g5SupportInterest == opt,
                            () {
                              setState(() => _g5SupportInterest = opt);
                              _emitChanged();
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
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
