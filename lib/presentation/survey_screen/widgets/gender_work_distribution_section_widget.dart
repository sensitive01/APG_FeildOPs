import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';

// ─── Response key ─────────────────────────────────────────────────────────────

const String kGenderWorkDistributionKey = 'T-GENDER-WORK-DISTRIBUTION';

// ─── Stable deterministic codes for the 18 activity rows ─────────────────────
// Fixed at compile time so edits/reopens never create duplicate logical rows.

/// The 21 canonical activities across 5 groups for Q1.1–Q1.21 (preserving legacy codes).
const List<Map<String, String>> _kActivities = [
  {'code': 'T-01', 'group': '01. Crop Production', 'label': 'Q1.1 Land preparation & sowing / planting'},
  {'code': 'T-02', 'group': '01. Crop Production', 'label': 'Q1.2 Weeding & intercultural operations'},
  {'code': 'T-19', 'group': '01. Crop Production', 'label': 'Q1.3 Irrigation & water management'},
  {'code': 'T-20', 'group': '01. Crop Production', 'label': 'Q1.4 Application of manure & fertilisers'},
  {'code': 'T-03', 'group': '01. Crop Production', 'label': 'Q1.5 Harvesting, threshing & winnowing'},
  {'code': 'T-05', 'group': '01. Crop Production', 'label': 'Q1.6 Drying & storage of harvested produce'},
  {'code': 'T-06', 'group': '01. Crop Production', 'label': 'Q1.7 Seed selection & preservation'},
  {'code': 'T-07', 'group': '02. Livestock Management', 'label': 'Q1.8 Traditional animal healthcare'},
  {'code': 'T-09', 'group': '02. Livestock Management', 'label': 'Q1.9 Procurement of animal feed'},
  {'code': 'T-10', 'group': '02. Livestock Management', 'label': 'Q1.10 Cleaning animal sheds'},
  {'code': 'T-11', 'group': '02. Livestock Management', 'label': 'Q1.11 Feeding & care of livestock'},
  {'code': 'T-12', 'group': '02. Livestock Management', 'label': 'Q1.12 Collection of green fodder'},
  {'code': 'T-13', 'group': '02. Livestock Management', 'label': 'Q1.13 Milking & milk disposal'},
  {'code': 'T-15', 'group': '02. Livestock Management', 'label': 'Q1.14 Animal breeding management'},
  {'code': 'T-04', 'group': '03. Post-harvest & Marketing', 'label': 'Q1.15 Processing & value addition'},
  {'code': 'T-14', 'group': '03. Post-harvest & Marketing', 'label': 'Q1.16 Marketing & selling of agri produce'},
  {'code': 'T-16', 'group': '03. Post-harvest & Marketing', 'label': 'Q1.17 Sale of livestock & products'},
  {'code': 'T-08', 'group': '04. Forest & Household', 'label': 'Q1.18 Collection of fuelwood / firewood'},
  {'code': 'T-21', 'group': '04. Forest & Household', 'label': 'Q1.19 Collection of NTFP / forest products'},
  {'code': 'T-17', 'group': '04. Forest & Household', 'label': 'Q1.20 Childcare & household care'},
  {'code': 'T-18', 'group': '05. Other Activities', 'label': 'Q1.21 Other livelihood / household activities'},
];

const List<String> _kFrequencies = [
  'Never',
  'Rarely',
  'Sometimes',
  'Frequently',
  'Always',
];

// ─── Data model for one activity row ─────────────────────────────────────────

class _ActivityRow {
  final String code;
  final String label;
  final bool isOther;
  String whoPerforms; // Male | Female | Both | Not practised | ''
  String frequency; // one of _kFrequencies or ''
  String maleFrequency;
  String femaleFrequency;
  String remarks;
  String otherText; // only used when isOther == true

  _ActivityRow({
    required this.code,
    required this.label,
    required this.isOther,
  }) : whoPerforms = '',
       frequency = '',
       maleFrequency = '',
       femaleFrequency = '',
       remarks = '',
       otherText = '';

  Map<String, dynamic> toJson() => {
    'code': code,
    'label': label,
    'who_performs': whoPerforms,
    'frequency': frequency,
    if (maleFrequency.isNotEmpty) 'male_frequency': maleFrequency,
    if (femaleFrequency.isNotEmpty) 'female_frequency': femaleFrequency,
    if (remarks.isNotEmpty) 'remarks': remarks,
    if (isOther) 'otherText': otherText,
  };
}

// ─── Main Widget ──────────────────────────────────────────────────────────────

class GenderWorkDistributionSectionWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final bool isReadOnly;

  const GenderWorkDistributionSectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
  });

  @override
  State<GenderWorkDistributionSectionWidget> createState() =>
      _GenderWorkDistributionSectionWidgetState();
}

class _GenderWorkDistributionSectionWidgetState
    extends State<GenderWorkDistributionSectionWidget> {
  late List<_ActivityRow> _rows;
  late TextEditingController _otherTextController;
  int _currentGroupIndex = 0;
  String? _expandedCode;

  static const List<Map<String, String>> _kGroups = [
    {'key': '01. Crop Production', 'title': '01. Crop Production Activities'},
    {'key': '02. Livestock Management', 'title': '02. Livestock Management'},
    {'key': '03. Post-harvest & Marketing', 'title': '03. Post-harvest, Processing & Marketing'},
    {'key': '04. Forest & Household', 'title': '04. Forest & Household Activities'},
    {'key': '05. Other Activities', 'title': '05. Other Activities'},
  ];

  @override
  void initState() {
    super.initState();
    _initRows();
    _loadFromAnswer(widget.answer);
    _otherTextController = TextEditingController(text: _rows.last.otherText);
  }

  @override
  void didUpdateWidget(GenderWorkDistributionSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer) {
      _loadFromAnswer(widget.answer);
      if (_otherTextController.text != _rows.last.otherText) {
        _otherTextController.text = _rows.last.otherText;
      }
      setState(() {});
    }
  }

  @override
  void dispose() {
    _otherTextController.dispose();
    super.dispose();
  }

  void _initRows() {
    _rows = _kActivities.map((act) {
      return _ActivityRow(
        code: act['code']!,
        label: act['label']!,
        isOther: act['code'] == 'T-18',
      );
    }).toList();
  }

  void _loadFromAnswer(dynamic raw) {
    if (raw == null) return;
    Map<String, dynamic>? data;
    if (raw is Map) {
      data = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    if (data == null) return;

    final rawActivities = data['activities'];
    if (rawActivities is List) {
      for (final item in rawActivities) {
        if (item is! Map) continue;
        final itemMap = Map<String, dynamic>.from(item);
        final code = itemMap['code'] as String?;
        if (code == null) continue;
        final rowIdx = _rows.indexWhere((r) => r.code == code);
        if (rowIdx < 0) continue;
        _rows[rowIdx].whoPerforms = (itemMap['who_performs'] as String?) ?? '';
        _rows[rowIdx].frequency = (itemMap['frequency'] as String?) ?? '';
        _rows[rowIdx].maleFrequency = (itemMap['male_frequency'] as String?) ?? '';
        _rows[rowIdx].femaleFrequency = (itemMap['female_frequency'] as String?) ?? '';
        _rows[rowIdx].remarks = (itemMap['remarks'] as String?) ?? '';
        if (_rows[rowIdx].isOther) {
          _rows[rowIdx].otherText = (itemMap['otherText'] as String?) ?? '';
        }
      }
    }
  }

  void _emitAnswer() {
    final payload = {'activities': _rows.map((r) => r.toJson()).toList()};
    widget.onAnswer(payload);
  }

  bool _isRowComplete(_ActivityRow r) {
    if (r.whoPerforms.isEmpty) return false;
    if (r.isOther &&
        r.whoPerforms != 'Not practised' &&
        r.otherText.trim().isEmpty) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completedCount = _rows.where(_isRowComplete).length;

    if (widget.isReadOnly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderCard(theme),
          const SizedBox(height: 12),
          for (final g in _kGroups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 8),
              child: Text(
                g['title']!,
                style: GoogleFonts.manrope(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
            ),
            ..._rowsForGroup(g['key']!).map(
              (entry) => _buildActivityCard(
                context,
                theme,
                entry.key,
                entry.value,
                forceExpanded: true,
              ),
            ),
          ],
        ],
      );
    }

    final currentGroup = _kGroups[_currentGroupIndex];
    final groupRows = _rowsForGroup(currentGroup['key']!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeaderCard(theme),
        const SizedBox(height: 14),

        // ── Group Progress + Container ──────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Group ${_currentGroupIndex + 1} of ${_kGroups.length}',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '$completedCount/${_rows.length} activities completed',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(_kGroups.length, (i) {
                  final active = i <= _currentGroupIndex;
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(
                        right: i < _kGroups.length - 1 ? 4 : 0,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? AppTheme.primary
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              Text(
                currentGroup['title']!,
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Select an activity to record participation and frequency.',
                style: GoogleFonts.manrope(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),

              // ── Expandable Activity rows for active group ─────────────────
              ...groupRows.map(
                (entry) => _buildActivityCard(
                  context,
                  theme,
                  entry.key,
                  entry.value,
                ),
              ),

              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: _currentGroupIndex > 0
                        ? () => setState(() {
                              _currentGroupIndex--;
                              _expandedCode = null;
                            })
                        : null,
                    child: const Text('Previous'),
                  ),
                  if (_currentGroupIndex < _kGroups.length - 1)
                    Builder(
                      builder: (context) {
                        final isGroupComplete = groupRows.every(
                          (e) => _isRowComplete(e.value),
                        );
                        return FilledButton(
                          onPressed: isGroupComplete
                              ? () => setState(() {
                                    _currentGroupIndex++;
                                    _expandedCode = null;
                                  })
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                          ),
                          child: const Text('Next group'),
                        );
                      },
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Last group',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<MapEntry<int, _ActivityRow>> _rowsForGroup(String groupKey) {
    final result = <MapEntry<int, _ActivityRow>>[];
    for (int i = 0; i < _rows.length && i < _kActivities.length; i++) {
      if (_kActivities[i]['group'] == groupKey) {
        result.add(MapEntry(i, _rows[i]));
      }
    }
    return result;
  }

  Widget _buildHeaderCard(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withAlpha(40)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Section Q1',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Gender-based Work Distribution /\nFarm Activity Participation',
              style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(
    BuildContext context,
    ThemeData theme,
    int idx,
    _ActivityRow row, {
    bool forceExpanded = false,
  }) {
    final isExpanded = forceExpanded || _expandedCode == row.code;
    final subtitle = row.whoPerforms.isNotEmpty
        ? row.whoPerforms
        : 'Select participation';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isExpanded
              ? AppTheme.primary
              : theme.colorScheme.outlineVariant,
          width: isExpanded ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Expandable Activity title row
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: forceExpanded
                ? null
                : () => setState(() {
                      _expandedCode = isExpanded ? null : row.code;
                    }),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.label,
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: GoogleFonts.manrope(
                            fontSize: 11.5,
                            fontWeight: row.whoPerforms.isNotEmpty
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: row.whoPerforms.isNotEmpty
                                ? AppTheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!forceExpanded)
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),

          if (isExpanded) ...[

          // "Other" text field
          if (row.isOther)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: TextField(
                controller: _otherTextController,
                readOnly: widget.isReadOnly,
                decoration: InputDecoration(
                  hintText: 'Specify activity…',
                  hintStyle: GoogleFonts.manrope(
                    fontSize: 12,
                    color: theme.colorScheme.outline,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
                  ),
                ),
                style: GoogleFonts.manrope(fontSize: 13),
                onChanged: (val) {
                  if (widget.isReadOnly) return;
                  _rows[idx].otherText = val;
                  _emitAnswer();
                },
              ),
            ),

          // Who performs this activity + separate Male/Female frequencies + Remarks
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ['Male', 'Female', 'Both', 'Not practised'].map((who) {
                    final sel = row.whoPerforms == who;
                    return ChoiceChip(
                      label: Text(who, style: GoogleFonts.manrope(fontSize: 11)),
                      selected: sel,
                      selectedColor: AppTheme.primaryContainer,
                      onSelected: widget.isReadOnly
                          ? null
                          : (v) {
                              if (v) {
                                setState(() => row.whoPerforms = who);
                                _emitAnswer();
                              }
                            },
                    );
                  }).toList(),
                ),
                if (row.whoPerforms == 'Both' || row.whoPerforms == 'Male') ...[
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _kFrequencies.contains(row.maleFrequency)
                        ? row.maleFrequency
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Male Frequency',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _kFrequencies
                        .map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: widget.isReadOnly
                        ? null
                        : (v) {
                            setState(() {
                              row.maleFrequency = v ?? '';
                              if (row.frequency.isEmpty) row.frequency = v ?? '';
                            });
                            _emitAnswer();
                          },
                  ),
                ],
                if (row.whoPerforms == 'Both' || row.whoPerforms == 'Female') ...[
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _kFrequencies.contains(row.femaleFrequency)
                        ? row.femaleFrequency
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Female Frequency',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _kFrequencies
                        .map((f) => DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: widget.isReadOnly
                        ? null
                        : (v) {
                            setState(() {
                              row.femaleFrequency = v ?? '';
                              if (row.frequency.isEmpty) row.frequency = v ?? '';
                            });
                            _emitAnswer();
                          },
                  ),
                ],
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: row.remarks,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (optional)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    row.remarks = v;
                    _emitAnswer();
                  },
                ),
              ],
            ),
          ),
          ],
        ],
      ),
    );
  }
}

// ─── Review Widget ────────────────────────────────────────────────────────────

class GenderWorkDistributionReviewWidget extends StatelessWidget {
  final dynamic answer;

  const GenderWorkDistributionReviewWidget({super.key, required this.answer});

  List<_ActivityRow> _parseRows(dynamic raw) {
    final rows = _kActivities.map((act) {
      return _ActivityRow(
        code: act['code']!,
        label: act['label']!,
        isOther: act['code'] == 'T-18',
      );
    }).toList();

    if (raw == null) return rows;
    Map<String, dynamic>? data;
    if (raw is Map) {
      data = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    if (data == null) return rows;

    final rawActivities = data['activities'];
    if (rawActivities is List) {
      for (final item in rawActivities) {
        if (item is! Map) continue;
        final itemMap = Map<String, dynamic>.from(item);
        final code = itemMap['code'] as String?;
        if (code == null) continue;
        final rowIdx = rows.indexWhere((r) => r.code == code);
        if (rowIdx < 0) continue;
        rows[rowIdx].frequency = (itemMap['frequency'] as String?) ?? '';
        if (rows[rowIdx].isOther) {
          rows[rowIdx].otherText = (itemMap['otherText'] as String?) ?? '';
        }
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = _parseRows(answer);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Gender based work distribution / farm activity participation',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: rows.asMap().entries.map((entry) {
                final idx = entry.key;
                final row = entry.value;
                final hasAnswer =
                    row.frequency.isNotEmpty ||
                    (row.isOther && row.otherText.isNotEmpty);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasAnswer
                                  ? AppTheme.success
                                  : theme.colorScheme.outline,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${row.code}  ${row.label}',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (row.frequency.isNotEmpty)
                                  Text(
                                    row.isOther && row.otherText.isNotEmpty
                                        ? '${row.frequency} (${row.otherText})'
                                        : row.frequency,
                                    style: GoogleFonts.manrope(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  )
                                else if (row.isOther &&
                                    row.otherText.isNotEmpty)
                                  Text(
                                    row.otherText,
                                    style: GoogleFonts.manrope(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  )
                                else
                                  Text(
                                    'Not answered',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: theme.colorScheme.outline,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (idx < rows.length - 1)
                      Divider(
                        height: 1,
                        indent: 32,
                        color: theme.colorScheme.outlineVariant,
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
