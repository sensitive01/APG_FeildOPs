import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/utils/media_capture_helper.dart';
import '../../../theme/app_theme.dart';

// ─── Response key ─────────────────────────────────────────────────────────────

const String kEnumeratorObservationKey = 'Z-ENUMERATOR-OBSERVATION';

// ─── Main Widget ──────────────────────────────────────────────────────────────

class EnumeratorObservationSectionWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final bool isReadOnly;

  const EnumeratorObservationSectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
  });

  @override
  State<EnumeratorObservationSectionWidget> createState() =>
      _EnumeratorObservationSectionWidgetState();
}

const List<String> _kObservedNeedCategories = [
  'Agriculture and allied inputs',
  'Irrigation / water facilities',
  'Market access and connectivity',
  'Processing / value addition',
  'Credit / financial support',
  'Skill development',
  'Roads / transport',
  'Digital connectivity',
  'Health / education',
  'Livelihood diversification',
  'Others (Specify)',
];

class _EnumeratorObservationSectionWidgetState
    extends State<EnumeratorObservationSectionWidget> {
  late TextEditingController _rank1Controller;
  late TextEditingController _rank2Controller;
  late TextEditingController _rank3Controller;
  late TextEditingController _remarksController;
  late TextEditingController _completionReasonController;

  String? _selected1;
  String? _selected2;
  String? _selected3;

  bool _respondentDeclaration = false;
  bool _enumeratorDeclaration = false;
  String _completionStatus = 'Completed';
  String _verificationStatus = 'Pending';
  late TextEditingController _gpsLatController;
  late TextEditingController _gpsLngController;
  late TextEditingController _gpsAccuracyController;
  String _gpsCapturedAt = '';
  bool _photoConsent = false;
  String _photoRef = '';
  bool _isCapturingGps = false;

  @override
  void initState() {
    super.initState();
    final data = _parseData(widget.answer);
    _rank1Controller = TextEditingController(
      text: data['rank1'] as String? ?? '',
    );
    _rank2Controller = TextEditingController(
      text: data['rank2'] as String? ?? '',
    );
    _rank3Controller = TextEditingController(
      text: data['rank3'] as String? ?? '',
    );
    _remarksController = TextEditingController(
      text: data['remarks'] as String? ?? '',
    );
    _completionReasonController = TextEditingController(
      text: data['completion_correction_reason'] as String? ?? '',
    );
    _respondentDeclaration = data['respondent_declaration'] as bool? ?? false;
    _enumeratorDeclaration = data['enumerator_declaration'] as bool? ?? false;
    final rawStatus = data['completion_status'] as String? ?? 'Completed';
    _completionStatus =
        rawStatus == 'Unavailable' ? 'Respondent unavailable' : rawStatus;
    _verificationStatus =
        (data['verification_status'] as String?)?.isNotEmpty == true
            ? data['verification_status'] as String
            : 'Pending';
    _selected1 = _matchCategory(
      data['rank1_category'] as String? ?? _rank1Controller.text,
    );
    _selected2 = _matchCategory(
      data['rank2_category'] as String? ?? _rank2Controller.text,
    );
    _selected3 = _matchCategory(
      data['rank3_category'] as String? ?? _rank3Controller.text,
    );
    _gpsLatController = TextEditingController(
      text: data['gps_latitude']?.toString() ?? '',
    );
    _gpsLngController = TextEditingController(
      text: data['gps_longitude']?.toString() ?? '',
    );
    _gpsAccuracyController = TextEditingController(
      text: data['gps_accuracy']?.toString() ?? '',
    );
    _gpsCapturedAt = data['gps_captured_at']?.toString() ?? '';
    _photoConsent = data['photo_consent'] as bool? ?? false;
    _photoRef = data['photo_ref']?.toString() ?? '';
  }

  String? _matchCategory(String raw) {
    if (raw.isEmpty) return null;
    if (_kObservedNeedCategories.contains(raw)) return raw;
    if (raw == 'Other') return 'Others (Specify)';
    return 'Others (Specify)';
  }

  @override
  void didUpdateWidget(EnumeratorObservationSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer) {
      final data = _parseData(widget.answer);
      final r1 = data['rank1'] as String? ?? '';
      final r2 = data['rank2'] as String? ?? '';
      final r3 = data['rank3'] as String? ?? '';
      if (_rank1Controller.text != r1) _rank1Controller.text = r1;
      if (_rank2Controller.text != r2) _rank2Controller.text = r2;
      if (_rank3Controller.text != r3) _rank3Controller.text = r3;
      _selected1 = _matchCategory(data['rank1_category'] as String? ?? r1);
      _selected2 = _matchCategory(data['rank2_category'] as String? ?? r2);
      _selected3 = _matchCategory(data['rank3_category'] as String? ?? r3);
      final rawStatus = data['completion_status'] as String? ?? 'Completed';
      _completionStatus =
          rawStatus == 'Unavailable' ? 'Respondent unavailable' : rawStatus;
      final rawVerif = data['verification_status'] as String?;
      if (rawVerif != null && rawVerif.isNotEmpty) {
        _verificationStatus = rawVerif;
      }
      final reason = data['completion_correction_reason'] as String? ?? '';
      if (_completionReasonController.text != reason) {
        _completionReasonController.text = reason;
      }
      final rem = data['remarks'] as String? ?? '';
      if (_remarksController.text != rem) _remarksController.text = rem;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _rank1Controller.dispose();
    _rank2Controller.dispose();
    _rank3Controller.dispose();
    _remarksController.dispose();
    _completionReasonController.dispose();
    _gpsLatController.dispose();
    _gpsLngController.dispose();
    _gpsAccuracyController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _parseData(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return {};
  }

  void _emitAnswer() {
    widget.onAnswer({
      'rank1': _selected1 != null && _selected1 != 'Others (Specify)'
          ? _selected1
          : _rank1Controller.text,
      'rank2': _selected2 != null && _selected2 != 'Others (Specify)'
          ? _selected2
          : _rank2Controller.text,
      'rank3': _selected3 != null && _selected3 != 'Others (Specify)'
          ? _selected3
          : _rank3Controller.text,
      'rank1_category': _selected1,
      'rank2_category': _selected2,
      'rank3_category': _selected3,
      'gps_latitude': _gpsLatController.text,
      'gps_longitude': _gpsLngController.text,
      'gps_accuracy': _gpsAccuracyController.text,
      'gps_captured_at': _gpsCapturedAt,
      'photo_consent': _photoConsent,
      'photo_ref': _photoRef,
      'respondent_declaration': _respondentDeclaration,
      'enumerator_declaration': _enumeratorDeclaration,
      'completion_status': _completionStatus,
      'completion_correction_reason': _completionReasonController.text,
      'remarks': _remarksController.text,
      'verification_status': _verificationStatus,
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primary.withAlpha(15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withAlpha(40)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.assignment_outlined,
                  color: AppTheme.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Section X',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      'Enumerator Observation & Survey Closure',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Instruction card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F0FE),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFF1A73E8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.info_outline,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instruction',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A73E8),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'To be filled by the enumerator based on field observation',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // X1: Observed Priority 1
        _buildObservedCategoryField(
          theme: theme,
          rank: 1,
          selectedValue: _selected1,
          otherValues: [_selected2, _selected3],
          controller: _rank1Controller,
          hint: 'Specify first observed need',
          onCategoryChanged: (v) {
            setState(() {
              _selected1 = v;
              if (v != null && v != 'Others (Specify)') {
                _rank1Controller.text = v;
              } else if (v == 'Others (Specify)') {
                _rank1Controller.clear();
              }
            });
            _emitAnswer();
          },
        ),
        const SizedBox(height: 16),

        // X1: Observed Priority 2
        _buildObservedCategoryField(
          theme: theme,
          rank: 2,
          selectedValue: _selected2,
          otherValues: [_selected1, _selected3],
          controller: _rank2Controller,
          hint: 'Specify second observed need',
          onCategoryChanged: (v) {
            setState(() {
              _selected2 = v;
              if (v != null && v != 'Others (Specify)') {
                _rank2Controller.text = v;
              } else {
                _rank2Controller.clear();
              }
            });
            _emitAnswer();
          },
        ),
        const SizedBox(height: 16),

        // X1: Observed Priority 3
        _buildObservedCategoryField(
          theme: theme,
          rank: 3,
          selectedValue: _selected3,
          otherValues: [_selected1, _selected2],
          controller: _rank3Controller,
          hint: 'Specify third observed need',
          onCategoryChanged: (v) {
            setState(() {
              _selected3 = v;
              if (v != null && v != 'Others (Specify)') {
                _rank3Controller.text = v;
              } else {
                _rank3Controller.clear();
              }
            });
            _emitAnswer();
          },
        ),
        const SizedBox(height: 16),

        // X2–X3: GPS Coordinates & Household Photograph (Optional)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'X2. GPS Coordinates (Optional)',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                  if (!widget.isReadOnly)
                    OutlinedButton.icon(
                      onPressed: _isCapturingGps
                          ? null
                          : () async {
                              setState(() => _isCapturingGps = true);
                              final pos = await MediaCaptureHelper.captureCurrentGps(
                                context,
                              );
                              if (!mounted) return;
                              setState(() {
                                _isCapturingGps = false;
                                if (pos != null) {
                                  _gpsLatController.text =
                                      pos.latitude.toStringAsFixed(6);
                                  _gpsLngController.text =
                                      pos.longitude.toStringAsFixed(6);
                                  _gpsAccuracyController.text =
                                      pos.accuracy.toStringAsFixed(1);
                                  _gpsCapturedAt =
                                      DateTime.now().toIso8601String();
                                }
                              });
                              if (pos != null) _emitAnswer();
                            },
                      icon: _isCapturingGps
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_outlined, size: 16),
                      label: Text(
                        _isCapturingGps ? 'Capturing...' : 'Capture GPS',
                        style: GoogleFonts.manrope(fontSize: 12),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _gpsLatController,
                      readOnly: widget.isReadOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) {
                        _gpsCapturedAt = DateTime.now().toIso8601String();
                        _emitAnswer();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _gpsLngController,
                      readOnly: widget.isReadOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) {
                        _gpsCapturedAt = DateTime.now().toIso8601String();
                        _emitAnswer();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _gpsAccuracyController,
                      readOnly: widget.isReadOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Accuracy (m)',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => _emitAnswer(),
                    ),
                  ),
                ],
              ),
              if (_gpsCapturedAt.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Recorded at: $_gpsCapturedAt',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
              const Divider(height: 22),
              Text(
                'X3. Household Photograph with Respondent (Optional)',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
              Material(
                color: Colors.transparent,
                child: CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _photoConsent,
                  onChanged: widget.isReadOnly
                      ? null
                      : (val) {
                          setState(() => _photoConsent = val ?? false);
                          _emitAnswer();
                        },
                  title: Text(
                    'Respondent has been informed and consents to the household photograph.',
                    style: GoogleFonts.manrope(fontSize: 12),
                  ),
                ),
              ),
              if (_photoConsent && !widget.isReadOnly)
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final path = await MediaCaptureHelper.pickImagePath(
                          context,
                          fallbackPrefix: 'hh_photo',
                          existingRef: _photoRef,
                        );
                        if (!mounted || path == null) return;
                        setState(() => _photoRef = path);
                        _emitAnswer();
                      },
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: Text(
                        _photoRef.isEmpty
                            ? 'Capture Household Photo'
                            : 'Retake / Change Photo',
                      ),
                    ),
                    if (_photoRef.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _photoRef.split(RegExp(r'[/\\]')).last,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              if (_photoConsent && _photoRef.isNotEmpty)
                MediaCaptureHelper.buildPhotoPreview(
                  context,
                  path: _photoRef,
                  isReadOnly: widget.isReadOnly,
                  onRemove: () {
                    setState(() => _photoRef = '');
                    _emitAnswer();
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // X4–X5: Declarations
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'X4. Respondent declaration',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'I have been informed about the purpose of the survey, and the information provided by me is true and correct to the best of my knowledge. I understand that my information will be used for project planning and implementation in accordance with the stated data-use arrangements.',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: widget.isReadOnly
                    ? null
                    : () {
                        setState(
                          () => _respondentDeclaration =
                              !_respondentDeclaration,
                        );
                        _emitAnswer();
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        _respondentDeclaration
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color: _respondentDeclaration
                            ? AppTheme.primary
                            : Colors.grey.shade400,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Respondent confirms the declaration',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: _respondentDeclaration
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 24, color: Colors.grey.shade300),
              Text(
                'X5. Enumerator declaration',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: widget.isReadOnly
                    ? null
                    : () {
                        setState(
                          () => _enumeratorDeclaration =
                              !_enumeratorDeclaration,
                        );
                        _emitAnswer();
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          _enumeratorDeclaration
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          size: 20,
                          color: _enumeratorDeclaration
                              ? AppTheme.primary
                              : Colors.grey.shade400,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'I confirm that the household survey was conducted and the information has been recorded to the best of my knowledge.',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: _enumeratorDeclaration
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: theme.colorScheme.onSurface,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // X6–X8: Survey Completion Status, Remarks & Verification
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'X6. Survey completion status',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Auto-suggest status from completeness; allow authorised correction with reason.',
                style: GoogleFonts.manrope(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  'Completed',
                  'Partially completed',
                  'Requires revisit',
                  'Respondent unavailable',
                ].map((st) {
                  return ChoiceChip(
                    label: Text(st, style: GoogleFonts.manrope(fontSize: 12)),
                    selected: _completionStatus == st,
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: widget.isReadOnly
                        ? null
                        : (v) {
                            if (v) {
                              setState(() => _completionStatus = st);
                              _emitAnswer();
                            }
                          },
                  );
                }).toList(),
              ),
              if (_completionStatus != 'Completed') ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _completionReasonController,
                  readOnly: widget.isReadOnly,
                  style: GoogleFonts.manrope(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Reason for status / authorised correction',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onChanged: (_) => _emitAnswer(),
                ),
              ],
              Divider(height: 24, color: Colors.grey.shade300),
              Text(
                'X7. Enumerator remarks',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _remarksController,
                readOnly: widget.isReadOnly,
                maxLines: 3,
                style: GoogleFonts.manrope(fontSize: 13),
                decoration: InputDecoration(
                  hintText:
                      'Capture special observations, unresolved issues or revisit requirements',
                  hintStyle: GoogleFonts.manrope(fontSize: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (_) => _emitAnswer(),
              ),
              Divider(height: 24, color: Colors.grey.shade300),
              Text(
                'X8. Survey verification',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Controlled by submission and cluster-lead verification workflow.',
                style: GoogleFonts.manrope(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  'Pending',
                  'Submitted',
                  'Returned for correction',
                  'Verified',
                ].map((vs) {
                  final isSelected = _verificationStatus == vs;
                  return ChoiceChip(
                    label: Text(
                      vs,
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppTheme.primaryContainer,
                    onSelected: null,
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildObservedCategoryField({
    required ThemeData theme,
    required int rank,
    required String? selectedValue,
    required List<String?> otherValues,
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String?> onCategoryChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rank == 1
              ? 'X1. Observed priority $rank *'
              : 'Observed priority $rank (Optional)',
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: selectedValue,
          hint: Text(
            'Select observed need',
            style: GoogleFonts.manrope(fontSize: 13),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          items: [
            if (rank > 1)
              DropdownMenuItem<String>(
                value: null,
                child: Text(
                  '— None / Clear —',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ..._kObservedNeedCategories.map((cat) {
              final isDuplicate =
                  cat != 'Others (Specify)' && otherValues.contains(cat);
              return DropdownMenuItem<String>(
                value: cat,
                enabled: !isDuplicate,
                child: Text(
                  isDuplicate ? '$cat (Already selected)' : cat,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: isDuplicate ? Colors.grey : theme.colorScheme.onSurface,
                  ),
                ),
              );
            }),
          ],
          onChanged: widget.isReadOnly ? null : onCategoryChanged,
        ),
        if (selectedValue == 'Others (Specify)') ...[
          const SizedBox(height: 8),
          _buildRankField(
            theme: theme,
            rank: rank,
            controller: controller,
            hint: hint,
          ),
        ],
      ],
    );
  }

  Widget _buildRankField({
    required ThemeData theme,
    required int rank,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '$rank.',
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '*',
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          readOnly: widget.isReadOnly,
          maxLength: 200,
          maxLines: 2,
          minLines: 1,
          onChanged: (_) => _emitAnswer(),
          style: GoogleFonts.manrope(
            fontSize: 14,
            color: theme.colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.manrope(
              fontSize: 14,
              color: theme.colorScheme.onSurfaceVariant.withAlpha(150),
            ),
            filled: true,
            fillColor: theme.colorScheme.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
            ),
            counterStyle: GoogleFonts.manrope(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Review Widget ────────────────────────────────────────────────────────────

class EnumeratorObservationReviewWidget extends StatelessWidget {
  final dynamic answer;

  const EnumeratorObservationReviewWidget({super.key, required this.answer});

  Map<String, dynamic> _parseData(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return {};
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = _parseData(answer);
    final rank1 = (data['rank1'] as String?) ?? '';
    final rank2 = (data['rank2'] as String?) ?? '';
    final rank3 = (data['rank3'] as String?) ?? '';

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
                Expanded(
                  child: Text(
                    'Enumerator Observation',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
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
              children: [
                _buildReviewRow(theme, 'Rank 1', rank1, false),
                _buildReviewRow(theme, 'Rank 2', rank2, false),
                _buildReviewRow(theme, 'Rank 3', rank3, true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewRow(
    ThemeData theme,
    String label,
    String value,
    bool isLast,
  ) {
    final isAnswered = value.isNotEmpty;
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
                  color: isAnswered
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
                      label,
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    isAnswered
                        ? Text(
                            value,
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          )
                        : Text(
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
        if (!isLast)
          Divider(
            height: 1,
            indent: 32,
            color: theme.colorScheme.outlineVariant,
          ),
      ],
    );
  }
}
