import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';

const String kExtensionServicesKey = 'O-EXTENSION-SERVICES';

class ExtensionServicesSectionWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final bool isReadOnly;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  const ExtensionServicesSectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
    this.onNext,
    this.onPrevious,
  });

  @override
  State<ExtensionServicesSectionWidget> createState() =>
      _ExtensionServicesSectionWidgetState();
}

class _ExtensionServicesSectionWidgetState
    extends State<ExtensionServicesSectionWidget> {
  String _o1Access = '';
  String _o2Frequency = '';
  String _o3Training = '';
  final List<String> _o4Sources = [];
  String _o4OtherText = '';
  String _o5MobileUse = '';
  final List<String> _o51Purposes = [];
  String _o51OtherText = '';
  final List<String> _o52SmartphoneUsers = [];
  String _o53NetworkQuality = '';
  final List<String> _o54Languages = [];
  String _o54LocalText = '';
  final List<String> _o55Formats = [];

  final _o4OtherCtrl = TextEditingController();
  final _o51OtherCtrl = TextEditingController();
  final _o54LocalCtrl = TextEditingController();
  Map<String, dynamic>? _lastEmittedPayload;

  static const _o4Options = [
    'Extension staff',
    'Fellow farmers',
    'Social media',
    'KVK',
    'Agricultural University',
    'Department officials',
    'TV / Radio',
    'Others (Specify)',
  ];

  static const _o51Options = [
    'Crop advisory',
    'Weather',
    'Market prices',
    'Pest / disease advice',
    'Government schemes',
    'Training',
    'Others (Specify)',
  ];

  static const _o52Options = [
    'Male',
    'Female',
    'Children / Youth',
    'All / Shared',
  ];

  static const _o53Options = [
    'Excellent',
    'Good',
    'Weak',
    'Very weak',
    'No network',
  ];

  static const _o54Options = [
    'English',
    'Hindi',
    'Local language',
    'Mixed',
  ];

  static const _o55Options = [
    'Text / SMS',
    'Voice message',
    'Video',
    'Picture / Infographic',
    'IVR',
    'WhatsApp',
    'Mobile app',
    'Face-to-face',
  ];

  @override
  void initState() {
    super.initState();
    _loadFromAnswer(widget.answer);
  }

  @override
  void didUpdateWidget(covariant ExtensionServicesSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer &&
        !identical(widget.answer, _lastEmittedPayload)) {
      _loadFromAnswer(widget.answer);
    }
  }

  @override
  void dispose() {
    _o4OtherCtrl.dispose();
    _o51OtherCtrl.dispose();
    _o54LocalCtrl.dispose();
    super.dispose();
  }

  void _loadFromAnswer(dynamic raw) {
    if (raw is! Map) return;
    final m = Map<String, dynamic>.from(raw);
    _o1Access = m['o1_access']?.toString() ?? '';
    _o2Frequency = m['o2_frequency']?.toString() ?? '';
    _o3Training = m['o3_training']?.toString() ?? '';
    _o4Sources
      ..clear()
      ..addAll(
        (m['o4_sources'] as List? ?? []).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    _o4OtherText = m['o4_other']?.toString() ?? '';
    _o4OtherCtrl.text = _o4OtherText;
    _o5MobileUse = m['o5_mobile_use']?.toString() ?? '';
    _o51Purposes
      ..clear()
      ..addAll(
        (m['o5_1_purposes'] as List? ?? []).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    _o51OtherText = m['o5_1_other']?.toString() ?? '';
    _o51OtherCtrl.text = _o51OtherText;
    _o52SmartphoneUsers
      ..clear()
      ..addAll((m['o5_2_smartphone_users'] as List? ?? []).map((e) => e.toString()));
    _o53NetworkQuality = m['o5_3_network_quality']?.toString() ?? '';
    _o54Languages
      ..clear()
      ..addAll((m['o5_4_languages'] as List? ?? []).map((e) => e.toString()));
    _o54LocalText = m['o5_4_local_specify']?.toString() ?? '';
    _o54LocalCtrl.text = _o54LocalText;
    _o55Formats
      ..clear()
      ..addAll((m['o5_5_formats'] as List? ?? []).map((e) => e.toString()));
  }

  void _emit() {
    final payload = {
      'o1_access': _o1Access,
      'o2_frequency': _o1Access == 'No' ? 'Not applicable' : _o2Frequency,
      'o3_training': _o3Training,
      'o4_sources': List<String>.from(_o4Sources),
      if (_o4Sources.contains('Others (Specify)')) 'o4_other': _o4OtherText,
      'o5_mobile_use': _o5MobileUse,
      if (_o5MobileUse == 'Yes') 'o5_1_purposes': List<String>.from(_o51Purposes),
      if (_o5MobileUse == 'Yes' && _o51Purposes.contains('Others (Specify)'))
        'o5_1_other': _o51OtherText,
      'o5_2_smartphone_users': List<String>.from(_o52SmartphoneUsers),
      'o5_3_network_quality': _o53NetworkQuality,
      'o5_4_languages': List<String>.from(_o54Languages),
      if (_o54Languages.contains('Local language'))
        'o5_4_local_specify': _o54LocalText,
      'o5_5_formats': List<String>.from(_o55Formats),
    };
    _lastEmittedPayload = payload;
    widget.onAnswer(payload);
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

  Widget _multiChips(
    List<String> options,
    List<String> selectedList, {
    String? exclusiveOption,
  }) {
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
                      if (exclusiveOption != null) {
                        if (opt == exclusiveOption) {
                          selectedList.clear();
                        } else {
                          selectedList.remove(exclusiveOption);
                        }
                      }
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

  Widget _blockHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.manrope(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: AppTheme.primary,
        ),
      ),
    );
  }

  Widget _questionCard(String code, String title, Widget child, {String? hint}) {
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Section O: Access to Extension Services & Digital Connectivity',
                style: GoogleFonts.manrope(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Record household extension access, digital information use, network quality, and preferred advisory channels.',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
        _blockHeader('A. Access to extension services'),
        _questionCard(
          'O1',
          'Do you have access to agricultural extension services?',
          _singleChips(['Yes', 'No'], _o1Access, (v) => _o1Access = v),
        ),
        if (_o1Access == 'Yes')
          _questionCard(
            'O2',
            'How often do you meet extension workers?',
            _singleChips(
              ['Never', 'Occasionally', 'Frequently'],
              _o2Frequency,
              (v) => _o2Frequency = v,
            ),
          ),
        _questionCard(
          'O3',
          'Do you attend agricultural training / demonstrations?',
          _singleChips(
            ['Yes - Always', 'Yes - Sometimes', 'No'],
            _o3Training,
            (v) => _o3Training = v,
          ),
        ),
        _questionCard(
          'O4',
          'Sources of agricultural information',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips(_o4Options, _o4Sources),
              if (_o4Sources.contains('Others (Specify)')) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _o4OtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify other source',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _o4OtherText = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
          hint: 'Select all applicable sources.',
        ),
        _blockHeader('B. Mobile and digital information use'),
        _questionCard(
          'O5',
          'Do you use mobile / WhatsApp to obtain agricultural information?',
          _singleChips(['Yes', 'No'], _o5MobileUse, (v) => _o5MobileUse = v),
        ),
        if (_o5MobileUse == 'Yes')
          _questionCard(
            'O5.1',
            'Purpose of mobile / WhatsApp use',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _multiChips(_o51Options, _o51Purposes),
                if (_o51Purposes.contains('Others (Specify)')) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _o51OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(
                      labelText: 'Specify other purpose',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) {
                      _o51OtherText = v;
                      _emit();
                    },
                  ),
                ],
              ],
            ),
          ),
        _blockHeader('C. Household digital connectivity'),
        _questionCard(
          'O5.2',
          'Who primarily uses a smartphone for agriculture / business?',
          _multiChips(
            _o52Options,
            _o52SmartphoneUsers,
            exclusiveOption: 'All / Shared',
          ),
          hint: 'Asked independently of O5.',
        ),
        _questionCard(
          'O5.3',
          'Network availability & quality at household / village',
          _singleChips(
            _o53Options,
            _o53NetworkQuality,
            (v) => _o53NetworkQuality = v,
          ),
        ),
        _blockHeader('D. Preferred advisory services'),
        _questionCard(
          'O5.4',
          'Preferred advisory language',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips(_o54Options, _o54Languages),
              if (_o54Languages.contains('Local language')) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _o54LocalCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify local language',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _o54LocalText = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
        ),
        _questionCard(
          'O5.5',
          'Preferred format for receiving agricultural information',
          _multiChips(_o55Options, _o55Formats),
          hint: 'Select all preferred formats.',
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
