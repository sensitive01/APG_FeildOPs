import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';

const String kOperationalGapKey = 'S-OPERATIONAL-GAP';

class OperationalGapSectionWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final List<String> practicedEnterprises;
  final bool isReadOnly;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  const OperationalGapSectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.practicedEnterprises = const [],
    this.isReadOnly = false,
    this.onNext,
    this.onPrevious,
  });

  @override
  State<OperationalGapSectionWidget> createState() =>
      _OperationalGapSectionWidgetState();
}

class _OperationalGapSectionWidgetState
    extends State<OperationalGapSectionWidget> {
  String _s1Inputs = '';
  String _s2LabourShortage = '';
  String _s2Season = '';
  final List<String> _s3Constraints = [];
  String _s3Other = '';
  final List<String> _s3LinkedEnterprises = [];
  String _s4Electricity = '';
  String _s5Weather = '';
  final List<String> _s6AffectedOps = [];
  String _s6Other = '';
  final List<String> _s7Impacts = [];
  String _s7Other = '';

  final _s2SeasonCtrl = TextEditingController();
  final _s3OtherCtrl = TextEditingController();
  final _s6OtherCtrl = TextEditingController();
  final _s7OtherCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFromAnswer(widget.answer);
  }

  @override
  void didUpdateWidget(covariant OperationalGapSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer) {
      _loadFromAnswer(widget.answer);
    }
  }

  @override
  void dispose() {
    _s2SeasonCtrl.dispose();
    _s3OtherCtrl.dispose();
    _s6OtherCtrl.dispose();
    _s7OtherCtrl.dispose();
    super.dispose();
  }

  void _loadFromAnswer(dynamic raw) {
    if (raw is! Map) return;
    final m = Map<String, dynamic>.from(raw);
    _s1Inputs = m['s1_inputs']?.toString() ?? '';
    _s2LabourShortage = m['s2_labour_shortage']?.toString() ?? '';
    _s2Season = m['s2_season_operation']?.toString() ?? '';
    _s2SeasonCtrl.text = _s2Season;
    _s3Constraints
      ..clear()
      ..addAll(
        (m['s3_constraints'] as List? ?? []).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    _s3Other = m['s3_other']?.toString() ?? '';
    _s3OtherCtrl.text = _s3Other;
    _s3LinkedEnterprises
      ..clear()
      ..addAll((m['s3_linked_enterprises'] as List? ?? []).map((e) => e.toString()));
    _s4Electricity = m['s4_electricity']?.toString() ?? '';
    _s5Weather = m['s5_weather']?.toString() ?? '';
    _s6AffectedOps
      ..clear()
      ..addAll(
        (m['s6_affected_operations'] as List? ?? []).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    _s6Other = m['s6_other']?.toString() ?? '';
    _s6OtherCtrl.text = _s6Other;
    _s7Impacts
      ..clear()
      ..addAll(
        (m['s7_impacts'] as List? ?? []).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    _s7Other = m['s7_other']?.toString() ?? '';
    _s7OtherCtrl.text = _s7Other;
  }

  void _emit() {
    widget.onAnswer({
      's1_inputs': _s1Inputs,
      's2_labour_shortage': _s2LabourShortage,
      if (_s2LabourShortage == 'Yes') 's2_season_operation': _s2Season,
      's3_constraints': List<String>.from(_s3Constraints),
      if (_s3Constraints.contains('Others (Specify)')) 's3_other': _s3Other,
      if (_s3LinkedEnterprises.isNotEmpty)
        's3_linked_enterprises': List<String>.from(_s3LinkedEnterprises),
      's4_electricity': _s4Electricity,
      's5_weather': _s5Weather,
      's6_affected_operations': List<String>.from(_s6AffectedOps),
      if (_s6AffectedOps.contains('Others (Specify)')) 's6_other': _s6Other,
      's7_impacts': List<String>.from(_s7Impacts),
      if (_s7Impacts.contains('Others (Specify)')) 's7_other': _s7Other,
    });
  }

  Widget _singleChips(
    List<String> options,
    String current,
    ValueChanged<String> onChanged,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final selected = current == opt;
        return ChoiceChip(
          label: Text(opt),
          selected: selected,
          selectedColor: AppTheme.primary.withValues(alpha: 0.16),
          labelStyle: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppTheme.primary : Colors.grey.shade800,
          ),
          onSelected: widget.isReadOnly
              ? null
              : (_) {
                  setState(() => onChanged(opt));
                  _emit();
                },
        );
      }).toList(),
    );
  }

  Widget _multiChips(List<String> options, List<String> selectedList) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final selected = selectedList.contains(opt);
        return FilterChip(
          label: Text(opt),
          selected: selected,
          selectedColor: AppTheme.primary.withValues(alpha: 0.16),
          checkmarkColor: AppTheme.primary,
          labelStyle: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppTheme.primary : Colors.grey.shade800,
          ),
          onSelected: widget.isReadOnly
              ? null
              : (val) {
                  setState(() {
                    if (val) {
                      if (!selectedList.contains(opt)) selectedList.add(opt);
                    } else {
                      selectedList.remove(opt);
                    }
                  });
                  _emit();
                },
        );
      }).toList(),
    );
  }

  Widget _card(String code, String title, Widget child, {String? hint}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  code,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade900,
                  ),
                ),
              ),
            ],
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint,
              style: GoogleFonts.manrope(
                fontSize: 11.5,
                color: Colors.grey.shade600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
          ),
          child: Text(
            'Section S: Operational Gaps & Constraints',
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
        ),
        _card(
          'S1',
          'Are you able to access all required farm inputs on time?',
          _singleChips(
            ['Always', 'Sometimes', 'Never'],
            _s1Inputs,
            (v) => _s1Inputs = v,
          ),
        ),
        _card(
          'S2',
          'Do you face labour shortages during peak season?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _singleChips(
                ['Yes', 'No'],
                _s2LabourShortage,
                (v) => _s2LabourShortage = v,
              ),
              if (_s2LabourShortage == 'Yes') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _s2SeasonCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Affected season & farm operation (optional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _s2Season = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
        ),
        _card(
          'S3',
          'What are the major operational constraints faced in your farming activities or enterprises?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips([
                'Input supply',
                'Credit',
                'Labour',
                'Machinery',
                'Market',
                'Transport',
                'Storage',
                'Technical knowledge',
                'Irrigation/water',
                'Processing facilities',
                'Others (Specify)',
              ], _s3Constraints),
              if (_s3Constraints.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _s3OtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify other constraint',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _s3Other = v;
                    _emit();
                  },
                ),
              ],
              if (widget.practicedEnterprises.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Link constraints to household enterprise(s):',
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                _multiChips(widget.practicedEnterprises, _s3LinkedEnterprises),
              ],
            ],
          ),
        ),
        _card(
          'S4',
          'Is electricity available adequately for your household and farm-related activities?',
          _singleChips([
            'Regularly available',
            'Sometimes available',
            'Irregular supply',
            'Not available',
          ], _s4Electricity, (v) => _s4Electricity = v),
        ),
        _card(
          'S5',
          'Are you able to access required weather information on time?',
          _singleChips(
            ['Always', 'Sometimes', 'Never'],
            _s5Weather,
            (v) => _s5Weather = v,
          ),
        ),
        _card(
          'S6',
          'Which farming or enterprise operations are affected by these constraints?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips([
                'Land preparation',
                'Sowing/planting',
                'Crop management',
                'Irrigation',
                'Harvesting',
                'Post-harvest',
                'Processing',
                'Storage',
                'Marketing',
                'Livestock management',
                'Others (Specify)',
              ], _s6AffectedOps),
              if (_s6AffectedOps.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _s6OtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify other operation',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _s6Other = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
        ),
        _card(
          'S7',
          'How do operational constraints affect your farming or enterprise activities?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips([
                'Delay in operations',
                'Reduced production',
                'Increased cost',
                'Post-harvest loss',
                'Reduced income',
                'Temporary discontinuation',
                'Others (Specify)',
              ], _s7Impacts),
              if (_s7Impacts.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _s7OtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify other impact',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _s7Other = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
        ),
        if (widget.onPrevious != null || widget.onNext != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.onPrevious != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onPrevious,
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Previous'),
                  ),
                ),
              if (widget.onPrevious != null && widget.onNext != null)
                const SizedBox(width: 12),
              if (widget.onNext != null)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _emit();
                      widget.onNext!();
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Save & Continue'),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
