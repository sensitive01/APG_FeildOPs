import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

const Color _neutralDark = Color(0xFF1E293B);
const String kProcessingValueAdditionKey = 'I-PROCESSING-VALUE-ADDITION';

const List<String> _kI2ProductOptions = [
  'Flour',
  'Snacks',
  'Bakery products',
  'Traditional foods',
  'Ready-to-cook products',
  'Dried vegetables',
  'Dried fruits',
  'Pickles',
  'Spices',
  'Honey products',
  'Mushroom products',
  'Others (Specify)',
];

const List<String> _kI3FacilityOptions = [
  'Individual ',
  'SHG',
  'FPO / cooperative',
  'Common village facility',
  'Mobile / common processing service',
];

const List<String> _kI4SupportOptions = [
  'Machinery',
  'Training',
  'Packaging',
  'Branding',
  'Food safety / hygiene',
  'Certification',
  'Market linkage',
  'Working capital',
  'Others (Specify)',
];

class ProcessingValueAdditionSectionWidget extends StatefulWidget {
  final Map<String, dynamic> initialAnswers;
  final bool isReadOnly;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;

  const ProcessingValueAdditionSectionWidget({
    super.key,
    required this.initialAnswers,
    this.isReadOnly = false,
    this.onDataChanged,
  });

  @override
  State<ProcessingValueAdditionSectionWidget> createState() =>
      ProcessingValueAdditionSectionWidgetState();
}

class ProcessingValueAdditionSectionWidgetState
    extends State<ProcessingValueAdditionSectionWidget> {
  String? _i1Interest; // Yes / No / Not sure
  final Set<String> _i2Products = {};
  final TextEditingController _i2OtherCtrl = TextEditingController();

  String? _i3Facility;
  final Set<String> _i4Support = {};
  final TextEditingController _i4OtherCtrl = TextEditingController();

  bool get _showDetails => _i1Interest == 'Yes' || _i1Interest == 'Not sure';

  bool _isOtherOption(String opt) => opt.toLowerCase().contains('other');
  bool _hasOther(Iterable<String> items) => items.any(_isOtherOption);

  void _normalizeOtherSet(Set<String> target) {
    if (_hasOther(target)) {
      target.removeWhere(_isOtherOption);
      target.add('Others (Specify)');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    final saved = widget.initialAnswers[kProcessingValueAdditionKey];
    final map = saved is Map
        ? Map<String, dynamic>.from(saved)
        : widget.initialAnswers;

    _i1Interest = map['I1_interest']?.toString();

    if (map['I2_products'] is List) {
      _i2Products.addAll((map['I2_products'] as List).map((e) => e.toString()));
      _normalizeOtherSet(_i2Products);
    }
    _i2OtherCtrl.text = map['I2_other']?.toString() ?? '';

    _i3Facility = map['I3_facility_preference']?.toString();

    if (map['I4_support_required'] is List) {
      _i4Support.addAll(
        (map['I4_support_required'] as List).map((e) => e.toString()),
      );
      _normalizeOtherSet(_i4Support);
    }
    _i4OtherCtrl.text = map['I4_other']?.toString() ?? '';
  }

  @override
  void dispose() {
    _i2OtherCtrl.dispose();
    _i4OtherCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> buildPayload() {
    final iData = <String, dynamic>{
      'I1_interest': _i1Interest,
      'I2_products': _showDetails ? _i2Products.toList() : <String>[],
      'I2_other': _showDetails && _hasOther(_i2Products)
          ? _i2OtherCtrl.text.trim()
          : '',
      'I3_facility_preference': _showDetails ? _i3Facility : null,
      'I4_support_required': _showDetails ? _i4Support.toList() : <String>[],
      'I4_other': _showDetails && _hasOther(_i4Support)
          ? _i4OtherCtrl.text.trim()
          : '',
    };
    return {kProcessingValueAdditionKey: iData, ...iData};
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
            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              const Icon(Icons.factory_outlined, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Section I — Processing & Product Development (Value Addition)',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Processing interest, target products, facility preference & support',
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
        _card(
          title: 'I1–I4. Processing & Value-Addition',
          icon: Icons.inventory_2_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _questionText(
                'I1. Would your household be interested in undertaking processing or value addition of agricultural, livestock or other locally available products?',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Yes', 'No', 'Not sure'].map((opt) {
                  return _singleChoiceChip(opt, _i1Interest == opt, () {
                    setState(() => _i1Interest = opt);
                    _emitChanged();
                  });
                }).toList(),
              ),
              if (_showDetails) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText(
                  'I2. Which products would your household like to make?',
                ),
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
                  children: _kI2ProductOptions.map((opt) {
                    final sel = _i2Products.contains(opt);
                    return _multiFilterChip(opt, sel, (v) {
                      setState(() {
                        if (v) {
                          _i2Products.add(opt);
                        } else {
                          _i2Products.remove(opt);
                          if (_isOtherOption(opt)) {
                            _i2Products.removeWhere(_isOtherOption);
                            _i2OtherCtrl.clear();
                          }
                        }
                      });
                      _emitChanged();
                    });
                  }).toList(),
                ),
                if (_hasOther(_i2Products)) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _i2OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other product',
                    ),
                    onChanged: (_) => _emitChanged(),
                  ),
                ],
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText(
                  'I3. What type of processing facility would you prefer?',
                ),
                const SizedBox(height: 2),
                Text(
                  'Select one preferred option.',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kI3FacilityOptions.map((opt) {
                    return _singleChoiceChip(opt, _i3Facility == opt, () {
                      setState(() => _i3Facility = opt);
                      _emitChanged();
                    });
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _questionText('I4. What support would your household require?'),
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
                  children: _kI4SupportOptions.map((opt) {
                    final sel = _i4Support.contains(opt);
                    return _multiFilterChip(opt, sel, (v) {
                      setState(() {
                        if (v) {
                          _i4Support.add(opt);
                        } else {
                          _i4Support.remove(opt);
                          if (_isOtherOption(opt)) {
                            _i4Support.removeWhere(_isOtherOption);
                            _i4OtherCtrl.clear();
                          }
                        }
                      });
                      _emitChanged();
                    });
                  }).toList(),
                ),
                if (_hasOther(_i4Support)) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _i4OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: _inputDecoration(
                      theme,
                      'Specify other support required',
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
