import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/media_capture_helper.dart';
import '../../../services/supabase_service.dart';
import '../../../services/local_database_service.dart';
import '../../../services/connectivity_service.dart';
import '../../../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Data model for a single pests_diseases record (Section E)
// ─────────────────────────────────────────────────────────────────────────────
class PestDiseaseRecord {
  final String? id; // null = not yet saved to DB
  final String incidentType; // 'pest' | 'disease'
  final String cropName;
  final String pestDiseaseName;
  final String? cropStage;
  final List<String> insectTypes; // 33.1.3 pest only
  final String? infestationLevel; // pest only
  final String? attackFrequency; // pest only
  final String? symptoms;
  final String? severity; // disease only
  final String? diseaseType; // disease only
  final String? controlMethod; // 33.1.8 & 1.7
  final String? managementEffectiveness; // 33.1.9 & 1.8
  final String? photoRef; // D33.1.7 optional photo attachment

  const PestDiseaseRecord({
    this.id,
    required this.incidentType,
    required this.cropName,
    required this.pestDiseaseName,
    this.cropStage,
    this.insectTypes = const [],
    this.infestationLevel,
    this.attackFrequency,
    this.symptoms,
    this.severity,
    this.diseaseType,
    this.controlMethod,
    this.managementEffectiveness,
    this.photoRef,
  });

  PestDiseaseRecord copyWith({
    String? id,
    String? incidentType,
    String? cropName,
    String? pestDiseaseName,
    String? cropStage,
    List<String>? insectTypes,
    String? infestationLevel,
    String? attackFrequency,
    String? symptoms,
    String? severity,
    String? diseaseType,
    String? controlMethod,
    String? managementEffectiveness,
    String? photoRef,
  }) {
    return PestDiseaseRecord(
      id: id ?? this.id,
      incidentType: incidentType ?? this.incidentType,
      cropName: cropName ?? this.cropName,
      pestDiseaseName: pestDiseaseName ?? this.pestDiseaseName,
      cropStage: cropStage ?? this.cropStage,
      insectTypes: insectTypes ?? this.insectTypes,
      infestationLevel: infestationLevel ?? this.infestationLevel,
      attackFrequency: attackFrequency ?? this.attackFrequency,
      symptoms: symptoms ?? this.symptoms,
      severity: severity ?? this.severity,
      diseaseType: diseaseType ?? this.diseaseType,
      controlMethod: controlMethod ?? this.controlMethod,
      managementEffectiveness:
          managementEffectiveness ?? this.managementEffectiveness,
      photoRef: photoRef ?? this.photoRef,
    );
  }

  Map<String, dynamic> toDbMap(String householdId, String surveyId) {
    final packedControl = (controlMethod != null && controlMethod!.isNotEmpty)
        ? (managementEffectiveness != null &&
                  managementEffectiveness!.isNotEmpty &&
                  controlMethod != 'No control'
              ? '$controlMethod | Effectiveness: $managementEffectiveness'
              : controlMethod)
        : null;
    return {
      'household_id': householdId,
      'survey_id': surveyId,
      'incident_type': incidentType,
      'crop_name': cropName,
      'pest_disease_name': pestDiseaseName,
      'crop_stage': cropStage,
      'infestation_level': infestationLevel,
      'attack_frequency': attackFrequency,
      'symptoms': symptoms,
      'severity': severity,
      'disease_type': incidentType == 'pest'
          ? (insectTypes.isEmpty ? null : insectTypes.join(', '))
          : diseaseType,
      'control_method': packedControl,
    };
  }

  factory PestDiseaseRecord.fromDbRow(Map<String, dynamic> row) {
    final type = (row['incident_type'] as String?) ?? 'pest';
    final rawDiseaseType = row['disease_type'] as String?;
    final parsedInsectTypes =
        (type == 'pest' &&
            rawDiseaseType != null &&
            rawDiseaseType.trim().isNotEmpty)
        ? rawDiseaseType
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];
    final rawControl = row['control_method'] as String?;
    String? parsedControl = rawControl;
    String? parsedEff;
    if (rawControl != null && rawControl.contains(' | Effectiveness: ')) {
      final parts = rawControl.split(' | Effectiveness: ');
      parsedControl = parts.first.trim();
      parsedEff = parts.length > 1 ? parts[1].trim() : null;
    }
    return PestDiseaseRecord(
      id: row['id'] as String?,
      incidentType: type,
      cropName: (row['crop_name'] as String?) ?? '',
      pestDiseaseName: (row['pest_disease_name'] as String?) ?? '',
      cropStage: row['crop_stage'] as String?,
      insectTypes: parsedInsectTypes,
      infestationLevel: row['infestation_level'] as String?,
      attackFrequency: row['attack_frequency'] as String?,
      symptoms: row['symptoms'] as String?,
      severity: row['severity'] as String?,
      diseaseType: type == 'pest' ? null : rawDiseaseType,
      controlMethod: parsedControl,
      managementEffectiveness: parsedEff,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section E Widget
// ─────────────────────────────────────────────────────────────────────────────
class PestDiseaseSectionWidget extends StatefulWidget {
  final String householdId;
  final String surveyId;
  final bool isReadOnly;
  final List<String> availableCrops;
  final Map<String, dynamic>? initialAnswers;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;

  const PestDiseaseSectionWidget({
    super.key,
    required this.householdId,
    required this.surveyId,
    this.isReadOnly = false,
    this.availableCrops = const [],
    this.initialAnswers,
    this.onDataChanged,
  });

  @override
  State<PestDiseaseSectionWidget> createState() =>
      _PestDiseaseSectionWidgetState();
}

class _PestDiseaseSectionWidgetState extends State<PestDiseaseSectionWidget> {
  List<PestDiseaseRecord> _records = [];
  bool _isLoading = true;
  bool _isSaving = false;

  // D34: Who advises/recommends pest management?
  List<String> _d34Advisors = [];
  late final TextEditingController _d34OtherCtrl;
  // D35: Major constraints in managing crop pests & diseases
  List<String> _d35Constraints = [];
  late final TextEditingController _d35OtherCtrl;
  // D36: Interested in IPM training?
  String? _d36IpmTraining;

  static const List<String> _kD34AdvisorOptions = [
    'Agriculture officer',
    'KVK/University',
    'Input dealer',
    'Fellow farmer',
    'Traditional knowledge holder',
    'Self',
    'Others (Specify)',
  ];

  static const List<String> _kD35ConstraintOptions = [
    'Lack of identification knowledge',
    'High cost',
    'Inputs unavailable',
    'Lack of timely advisory',
    'Lack of equipment',
    'Labour shortage',
    'Poor control/effectiveness',
    'Others (Specify)',
  ];

  @override
  void initState() {
    super.initState();
    final ans = widget.initialAnswers ?? const {};
    _d34Advisors = _parseStringList(ans['D34_pest_advisors']);
    _d34OtherCtrl = TextEditingController(
      text: ans['D34_pest_advisors_other']?.toString() ?? '',
    );
    _d35Constraints = _parseStringList(ans['D35_pest_constraints']);
    _d35OtherCtrl = TextEditingController(
      text: ans['D35_pest_constraints_other']?.toString() ?? '',
    );
    final d36 = ans['D36_ipm_training']?.toString().trim();
    _d36IpmTraining = (d36 == 'Yes' || d36 == 'No') ? d36 : null;
    _loadRecords();
  }

  @override
  void dispose() {
    _d34OtherCtrl.dispose();
    _d35OtherCtrl.dispose();
    super.dispose();
  }

  List<String> _parseStringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return [];
  }

  void _emitD34ToD36() {
    widget.onDataChanged?.call({
      'D34_pest_advisors': List<String>.from(_d34Advisors),
      'D34_pest_advisors_other': _d34OtherCtrl.text.trim(),
      'D35_pest_constraints': List<String>.from(_d35Constraints),
      'D35_pest_constraints_other': _d35OtherCtrl.text.trim(),
      'D36_ipm_training': _d36IpmTraining,
    });
  }

  Future<void> _loadRecords() async {
    if (widget.surveyId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final isOnline = ConnectivityService.instance.isOnline;
      final pendingOperations = await LocalDatabaseService.instance
          .getPendingSyncOperations();

      final pendingDeletionIds = pendingOperations
          .where(
            (op) =>
                op['target_table'] == 'pests_diseases' &&
                op['operation_type'] == 'delete' &&
                op['survey_id']?.toString() == widget.surveyId &&
                op['household_id']?.toString() == widget.householdId,
          )
          .map((op) => op['record_id']?.toString())
          .whereType<String>()
          .toSet();
      if (isOnline) {
        final client = SupabaseService.instance.client;
        final rows = await client
            .from('pests_diseases')
            .select()
            .eq('household_id', widget.householdId)
            .eq('survey_id', widget.surveyId)
            .order('created_at', ascending: true);
        if (mounted) {
          setState(() {
            _records = (rows as List)
                .map(
                  (r) =>
                      PestDiseaseRecord.fromDbRow(Map<String, dynamic>.from(r)),
                )
                .where((record) => !pendingDeletionIds.contains(record.id))
                .toList();
            _isLoading = false;
          });
        }
      } else {
        // Offline: load from local DB
        await _loadRecordsFromLocal();
      }
    } catch (e) {
      debugPrint(
        'PestDiseaseSectionWidget load error (Supabase): $e — trying local DB',
      );
      if (mounted) {
        await _loadRecordsFromLocal();
      }
    }
  }

  /// Loads pest/disease records from local SQLite (offline fallback).
  Future<void> _loadRecordsFromLocal() async {
    try {
      final localRows = await LocalDatabaseService.instance.getPestsDiseases(
        surveyId: widget.surveyId,
        householdId: widget.householdId,
      );
      if (mounted) {
        setState(() {
          _records = localRows.map((r) {
            final decoded = <String, dynamic>{};
            try {
              final json = r['pest_data_json'] as String? ?? '{}';
              decoded.addAll(
                Map<String, dynamic>.from((jsonDecode(json) as Map? ?? {})),
              );
            } catch (_) {}
            decoded['id'] = r['id'];
            decoded['incident_type'] = r['incident_type'];
            return PestDiseaseRecord.fromDbRow(decoded);
          }).toList();
          _isLoading = false;
        });
      }
    } catch (localErr) {
      debugPrint('PestDiseaseSectionWidget local fallback error: $localErr');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveRecord(PestDiseaseRecord record) async {
    setState(() => _isSaving = true);
    final payload = record.toDbMap(widget.householdId, widget.surveyId);
    final isOnline = ConnectivityService.instance.isOnline;
    try {
      // ── Local DB dual-write (always) ──────────────────────────────────────
      if (LocalDatabaseService.instance.isAvailable) {
        try {
          final localId = record.id ?? const Uuid().v4();
          await LocalDatabaseService.instance.upsertPestDisease({
            'id': localId,
            'survey_id': widget.surveyId,
            'household_id': widget.householdId,
            'incident_type': record.incidentType,
            'pest_data_json': jsonEncode(payload),
            'created_at': DateTime.now().toIso8601String(),
          });
          final opId = 'pest_${widget.surveyId}_$localId';
          final opPayload = jsonEncode({...payload, 'id': localId});
          await LocalDatabaseService.instance.enqueueSyncOperation(
            operationId: opId,
            targetTable: 'pests_diseases',
            operationType: 'upsert',
            surveyId: widget.surveyId,
            householdId: widget.householdId,
            recordId: localId,
            payloadJson: opPayload,
          );
          // Fix 2: refresh payload on repeated saves
          await LocalDatabaseService.instance.updatePendingSyncPayload(
            operationId: opId,
            payloadJson: opPayload,
          );
        } catch (localErr) {
          debugPrint(
            '[LocalDB] PestDisease dual-write error (non-fatal): $localErr',
          );
        }
      }

      // ── Supabase write (online only) ──────────────────────────────────────
      if (isOnline) {
        final client = SupabaseService.instance.client;
        if (record.id != null) {
          await client
              .from('pests_diseases')
              .update(payload)
              .eq('id', record.id!);
          if (mounted) {
            setState(() {
              final idx = _records.indexWhere((r) => r.id == record.id);
              if (idx >= 0) _records[idx] = record;
            });
          }
        } else {
          final inserted = await client
              .from('pests_diseases')
              .insert(payload)
              .select()
              .single();
          final saved = PestDiseaseRecord.fromDbRow(
            Map<String, dynamic>.from(inserted),
          );
          if (mounted) {
            setState(() => _records.add(saved));
          }
        }
      } else {
        // Offline: add to in-memory list with a temporary ID
        if (record.id == null) {
          final tempRecord = record.copyWith(id: const Uuid().v4());
          if (mounted) setState(() => _records.add(tempRecord));
        } else {
          if (mounted) {
            setState(() {
              final idx = _records.indexWhere((r) => r.id == record.id);
              if (idx >= 0) _records[idx] = record;
            });
          }
        }
      }

      Fluttertoast.showToast(
        msg: isOnline
            ? (record.id != null ? 'Record updated' : 'Record saved')
            : 'Record saved locally',
        backgroundColor: AppTheme.success,
        textColor: Colors.white,
      );
    } catch (e) {
      if (e is PostgrestException) {
        debugPrint(
          'PestDiseaseSectionWidget INSERT failed (PostgrestException):',
        );
        debugPrint('  code:    ${(e).code}');
        debugPrint('  message: ${(e).message}');
        debugPrint('  details: ${(e).details}');
        debugPrint('  hint:    ${(e).hint}');
        debugPrint('  payload: $payload');
      } else {
        debugPrint('PestDiseaseSectionWidget save error (non-Postgrest): $e');
      }
      Fluttertoast.showToast(
        msg: 'Failed to save record. Please try again.',
        backgroundColor: AppTheme.error,
        textColor: Colors.white,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteRecord(PestDiseaseRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Delete Record',
          style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Delete "${record.pestDiseaseName}" (${record.cropName})?',
          style: GoogleFonts.manrope(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.manrope()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: Text(
              'Delete',
              style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final recordId = record.id;
    if (recordId == null || recordId.isEmpty) {
      if (mounted) {
        setState(() {
          _records.removeWhere((r) => identical(r, record));
        });
      }
      return;
    }

    try {
      final db = LocalDatabaseService.instance;

      if (!db.isAvailable) {
        throw StateError('Local database is unavailable');
      }

      await db.queuePestDiseaseDeletion(
        surveyId: widget.surveyId,
        householdId: widget.householdId,
        recordId: recordId,
      );

      await db.deletePestDisease(recordId);

      if (mounted) {
        setState(() {
          _records.removeWhere((r) => r.id == recordId);
        });
      }

      Fluttertoast.showToast(
        msg: ConnectivityService.instance.isOnline
            ? 'Record deleted locally; server deletion queued'
            : 'Record deleted locally; will sync when online',
        backgroundColor: AppTheme.warning,
        textColor: Colors.white,
      );
    } catch (e) {
      debugPrint('Crop pest/disease delete error: $e');

      Fluttertoast.showToast(
        msg: 'Failed to delete record. Please try again.',
        backgroundColor: AppTheme.error,
        textColor: Colors.white,
      );
    }
  }

  void _openAddEditDialog({PestDiseaseRecord? existing, required String type}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PestDiseaseFormDialog(
        incidentType: type,
        existing: existing,
        availableCrops: widget.availableCrops,
        onSave: (record) {
          Navigator.pop(ctx);
          _saveRecord(record);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pestRecords = _records
        .where((r) => r.incidentType == 'pest')
        .toList();
    final diseaseRecords = _records
        .where((r) => r.incidentType == 'disease')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.primary.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.primary.withAlpha(60)),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 20,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'D33–D36: Crop Pest & Disease Inventory & Management',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          // ── D33a Pest Incidence ──────────────────────────────────
          _buildSubsectionHeader(
            context,
            'D33a. Crop Insect Pest Inventory',
            Icons.bug_report_outlined,
            Colors.orange,
          ),
          if (pestRecords.isEmpty)
            _buildEmptyState('No pest records added yet.')
          else
            ...pestRecords.map(
              (r) => _buildRecordCard(context, record: r, theme: theme),
            ),
          if (!widget.isReadOnly)
            _buildAddButton(
              label: 'Add Pest Record',
              color: Colors.orange,
              onTap: () => _openAddEditDialog(type: 'pest'),
            ),

          const SizedBox(height: 8),

          // ── D33b Disease Incidence ───────────────────────────────
          _buildSubsectionHeader(
            context,
            'D33b. Crop Disease Inventory',
            Icons.coronavirus_outlined,
            Colors.red,
          ),
          if (diseaseRecords.isEmpty)
            _buildEmptyState('No disease records added yet.')
          else
            ...diseaseRecords.map(
              (r) => _buildRecordCard(context, record: r, theme: theme),
            ),
          if (!widget.isReadOnly)
            _buildAddButton(
              label: 'Add Disease Record',
              color: Colors.red,
              onTap: () => _openAddEditDialog(type: 'disease'),
            ),

          const SizedBox(height: 16),

          // ── D34–D36 Advisory, Constraints & IPM Training ─────────
          _buildD34ToD36Section(),

          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildD34ToD36Section() {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outline.withAlpha(60)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'D34. Who advises / recommends pest & disease management?',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kD34AdvisorOptions.map((opt) {
              final selected = _d34Advisors.contains(opt);
              return FilterChip(
                label: Text(
                  opt,
                  style: GoogleFonts.manrope(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                  ),
                ),
                selected: selected,
                onSelected: widget.isReadOnly
                    ? null
                    : (val) {
                        setState(() {
                          if (val) {
                            if (!_d34Advisors.contains(opt)) {
                              _d34Advisors.add(opt);
                            }
                          } else {
                            _d34Advisors.remove(opt);
                          }
                        });
                        _emitD34ToD36();
                      },
              );
            }).toList(),
          ),
          if (_d34Advisors.contains('Others (Specify)')) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _d34OtherCtrl,
              enabled: !widget.isReadOnly,
              decoration: InputDecoration(
                labelText: 'Specify other advisor',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _emitD34ToD36(),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'D35. Major constraints in managing crop pests & diseases',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kD35ConstraintOptions.map((opt) {
              final selected = _d35Constraints.contains(opt);
              return FilterChip(
                label: Text(
                  opt,
                  style: GoogleFonts.manrope(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                  ),
                ),
                selected: selected,
                onSelected: widget.isReadOnly
                    ? null
                    : (val) {
                        setState(() {
                          if (val) {
                            if (!_d35Constraints.contains(opt)) {
                              _d35Constraints.add(opt);
                            }
                          } else {
                            _d35Constraints.remove(opt);
                          }
                        });
                        _emitD34ToD36();
                      },
              );
            }).toList(),
          ),
          if (_d35Constraints.contains('Others (Specify)')) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _d35OtherCtrl,
              enabled: !widget.isReadOnly,
              decoration: InputDecoration(
                labelText: 'Specify other constraint',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _emitD34ToD36(),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'D36. Interested in Integrated Pest Management (IPM) training?',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Selecting "Yes" automatically links IPM & Pest Management to Section U (Training Needs).',
            style: GoogleFonts.manrope(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['Yes', 'No'].map((opt) {
              final selected = _d36IpmTraining == opt;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: ChoiceChip(
                  label: Text(
                    opt,
                    style: GoogleFonts.manrope(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
                  ),
                  selected: selected,
                  onSelected: widget.isReadOnly
                      ? null
                      : (val) {
                          if (!val) return;
                          setState(() => _d36IpmTraining = opt);
                          _emitD34ToD36();
                        },
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSubsectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Text(
        message,
        style: GoogleFonts.manrope(
          fontSize: 12,
          color: Colors.grey.shade500,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _buildAddButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: OutlinedButton.icon(
        onPressed: _isSaving ? null : onTap,
        icon: Icon(Icons.add_circle_outline, size: 16, color: color),
        label: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color.withAlpha(150)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        ),
      ),
    );
  }

  Widget _buildRecordCard(
    BuildContext context, {
    required PestDiseaseRecord record,
    required ThemeData theme,
  }) {
    final isPest = record.incidentType == 'pest';
    final accentColor = isPest ? Colors.orange : Colors.red;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accentColor.withAlpha(80)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.pestDiseaseName.isNotEmpty
                          ? record.pestDiseaseName
                          : '(unnamed)',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'Crop: ${record.cropName.isNotEmpty ? record.cropName : "—"}',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.isReadOnly) ...[
                IconButton(
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppTheme.primary,
                  ),
                  onPressed: () => _openAddEditDialog(
                    existing: record,
                    type: record.incidentType,
                  ),
                  tooltip: 'Edit',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppTheme.error,
                  ),
                  onPressed: () => _deleteRecord(record),
                  tooltip: 'Delete',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (record.cropStage != null && record.cropStage!.isNotEmpty)
                _chip('Stage: ${record.cropStage!}', accentColor),
              if (isPest) ...[
                if (record.infestationLevel != null &&
                    record.infestationLevel!.isNotEmpty)
                  _chip(
                    'Infestation: ${record.infestationLevel!}',
                    accentColor,
                  ),
                if (record.attackFrequency != null &&
                    record.attackFrequency!.isNotEmpty)
                  _chip('Frequency: ${record.attackFrequency!}', accentColor),
              ] else ...[
                if (record.diseaseType != null &&
                    record.diseaseType!.isNotEmpty)
                  _chip('Type: ${record.diseaseType!}', accentColor),
                if (record.severity != null && record.severity!.isNotEmpty)
                  _chip('Severity: ${record.severity!}', accentColor),
              ],
            ],
          ),
          if (record.symptoms != null && record.symptoms!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Symptoms: ${record.symptoms!}',
              style: GoogleFonts.manrope(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (record.controlMethod != null &&
              record.controlMethod!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Control: ${record.controlMethod!}${record.managementEffectiveness != null && record.managementEffectiveness!.isNotEmpty ? ' (${record.managementEffectiveness!})' : ''}',
              style: GoogleFonts.manrope(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add / Edit Form Dialog
// ─────────────────────────────────────────────────────────────────────────────
class _PestDiseaseFormDialog extends StatefulWidget {
  final String incidentType;
  final PestDiseaseRecord? existing;
  final List<String> availableCrops;
  final ValueChanged<PestDiseaseRecord> onSave;

  const _PestDiseaseFormDialog({
    required this.incidentType,
    this.existing,
    this.availableCrops = const [],
    required this.onSave,
  });

  @override
  State<_PestDiseaseFormDialog> createState() => _PestDiseaseFormDialogState();
}

class _PestDiseaseFormDialogState extends State<_PestDiseaseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cropNameCtrl;
  late final TextEditingController _pestDiseaseNameCtrl;
  late final TextEditingController _symptomsCtrl;
  late final TextEditingController _controlMethodOtherCtrl;
  late final TextEditingController _insectTypeOtherCtrl;

  String? _selectedCropOption;
  static const String _kOtherCropOption = 'Others (Specify)';

  final Set<String> _selectedCropStages = {};
  final Set<String> _selectedInsectTypes = {};
  String? _infestationLevel;
  String? _attackFrequency;
  String? _severity;
  String? _diseaseType;
  String? _selectedControlMethod;
  String? _managementEffectiveness;
  String? _photoRef;

  static const _cropStages = [
    'Seedling',
    'Vegetative',
    'Flowering',
    'Fruiting',
  ];
  static const _insectTypes = ['Larvae', 'Adult', 'Not Known', 'Others (Specify)'];
  static const _infestationLevels = ['Low', 'Medium', 'High'];
  static const _attackFrequencies = ['Rare', 'Seasonal', 'Frequent'];
  static const _severities = ['Mild', 'Moderate', 'Severe'];
  static const _diseaseTypes = [
    'Fungal',
    'Bacterial',
    'Viral',
    'Other / Not known',
  ];
  static const _controlMethods = [
    'Cultural',
    'Mechanical',
    'Biological',
    'Botanical/ITK',
    'Chemical',
    'Integrated',
    'No control',
    'Others (Specify)',
  ];
  static const _effectivenessLevels = [
    'Very effective',
    'Effective',
    'Partially effective',
    'Not effective',
    'Not assessed',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final existingCrop = e?.cropName.trim() ?? '';
    _cropNameCtrl = TextEditingController(text: existingCrop);
    if (widget.availableCrops.isNotEmpty) {
      if (existingCrop.isNotEmpty &&
          widget.availableCrops.contains(existingCrop)) {
        _selectedCropOption = existingCrop;
      } else if (existingCrop.isNotEmpty) {
        _selectedCropOption = _kOtherCropOption;
      } else {
        _selectedCropOption = widget.availableCrops.first;
        _cropNameCtrl.text = widget.availableCrops.first;
      }
    }
    _pestDiseaseNameCtrl = TextEditingController(
      text: e?.pestDiseaseName ?? '',
    );
    _symptomsCtrl = TextEditingController(text: e?.symptoms ?? '');
    String insectOtherInit = '';
    for (final t in (e?.insectTypes ?? const <String>[])) {
      if (t.startsWith('Other:')) {
        _selectedInsectTypes.add('Others (Specify)');
        insectOtherInit = t.substring('Other:'.length).trim();
      } else {
        _selectedInsectTypes.add(t);
      }
    }
    _insectTypeOtherCtrl = TextEditingController(text: insectOtherInit);
    if (e?.cropStage != null && e!.cropStage!.trim().isNotEmpty) {
      _selectedCropStages.addAll(
        e.cropStage!.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
      );
    }
    final rawCtrl = e?.controlMethod?.trim() ?? '';
    String controlOtherInit = '';
    if (rawCtrl.isNotEmpty) {
      if (rawCtrl.startsWith('Other:')) {
        _selectedControlMethod = 'Others (Specify)';
        controlOtherInit = rawCtrl.substring('Other:'.length).trim();
      } else if (_controlMethods.contains(rawCtrl)) {
        _selectedControlMethod = rawCtrl;
      } else {
        _selectedControlMethod = 'Others (Specify)';
        controlOtherInit = rawCtrl;
      }
    }
    _controlMethodOtherCtrl = TextEditingController(text: controlOtherInit);
    _managementEffectiveness = e?.managementEffectiveness;
    _infestationLevel = e?.infestationLevel;
    _attackFrequency = e?.attackFrequency;
    _severity = e?.severity;
    _diseaseType = e?.diseaseType;
    _photoRef = e?.photoRef;
  }

  @override
  void dispose() {
    _cropNameCtrl.dispose();
    _pestDiseaseNameCtrl.dispose();
    _symptomsCtrl.dispose();
    _controlMethodOtherCtrl.dispose();
    _insectTypeOtherCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final isPest = widget.incidentType == 'pest';
    final insectList = _selectedInsectTypes.map((t) {
      if (t == 'Others (Specify)' && _insectTypeOtherCtrl.text.trim().isNotEmpty) {
        return 'Other: ${_insectTypeOtherCtrl.text.trim()}';
      }
      return t;
    }).toList();
    String? finalControl = _selectedControlMethod;
    if (finalControl == 'Others (Specify)' &&
        _controlMethodOtherCtrl.text.trim().isNotEmpty) {
      finalControl = 'Other: ${_controlMethodOtherCtrl.text.trim()}';
    }
    final record = PestDiseaseRecord(
      id: widget.existing?.id,
      incidentType: widget.incidentType,
      cropName: _cropNameCtrl.text.trim(),
      pestDiseaseName: _pestDiseaseNameCtrl.text.trim(),
      cropStage: _selectedCropStages.isEmpty
          ? null
          : _selectedCropStages.join(', '),
      insectTypes: isPest ? insectList : const [],
      infestationLevel: isPest ? _infestationLevel : null,
      attackFrequency: isPest ? _attackFrequency : null,
      symptoms: _symptomsCtrl.text.trim().isEmpty
          ? null
          : _symptomsCtrl.text.trim(),
      severity: isPest ? null : _severity,
      diseaseType: isPest ? null : _diseaseType,
      controlMethod: finalControl,
      managementEffectiveness:
          (finalControl != null && finalControl != 'No control')
          ? _managementEffectiveness
          : null,
      photoRef: _photoRef,
    );
    widget.onSave(record);
  }

  @override
  Widget build(BuildContext context) {
    final isPest = widget.incidentType == 'pest';
    final title = isPest
        ? 'D33a — Add Pest Record'
        : 'D33b — Add Disease Record';
    final editTitle = isPest
        ? 'D33a — Edit Pest Record'
        : 'D33b — Edit Disease Record';
    final accentColor = isPest ? Colors.orange : Colors.red;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              decoration: BoxDecoration(
                color: accentColor.withAlpha(25),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPest
                        ? Icons.bug_report_outlined
                        : Icons.coronavirus_outlined,
                    color: accentColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.existing != null ? editTitle : title,
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ],
              ),
            ),

            // Form body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Crop name (linked to D11/D_crop_records with Other fallback)
                      if (widget.availableCrops.isNotEmpty) ...[
                        _buildDropdown(
                          label: 'Name of Crop (from Section D) *',
                          value: _selectedCropOption,
                          items: [...widget.availableCrops, _kOtherCropOption],
                          onChanged: (v) {
                            setState(() {
                              _selectedCropOption = v;
                              if (v != null && v != _kOtherCropOption) {
                                _cropNameCtrl.text = v;
                              } else if (v == _kOtherCropOption &&
                                  widget.availableCrops.contains(
                                    _cropNameCtrl.text.trim(),
                                  )) {
                                _cropNameCtrl.clear();
                              }
                            });
                          },
                        ),
                        if (_selectedCropOption == _kOtherCropOption) ...[
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: _cropNameCtrl,
                            label: 'Specify Crop Name *',
                            hint: 'e.g. Rice, Maize, Tomato',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Crop name is required'
                                : null,
                          ),
                        ],
                      ] else
                        _buildTextField(
                          controller: _cropNameCtrl,
                          label: 'Name of Crop *',
                          hint: 'e.g. Rice, Maize, Tomato',
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Crop name is required'
                              : null,
                        ),
                      const SizedBox(height: 12),

                      // Pest / Disease name
                      _buildTextField(
                        controller: _pestDiseaseNameCtrl,
                        label: isPest
                            ? 'Major Insect Pest Observed *'
                            : 'Major Disease Observed *',
                        hint: isPest
                            ? 'e.g. Stem borer, Aphids'
                            : 'e.g. Blast, Blight',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'This field is required'
                            : null,
                      ),
                      const SizedBox(height: 12),

                      // Type of Insect (pest only - 33.1.3 multi-select)
                      if (isPest) ...[
                        Text(
                          'Type of Insect',
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _insectTypes.map((t) {
                            final sel = _selectedInsectTypes.contains(t);
                            return FilterChip(
                              label: Text(
                                t,
                                style: GoogleFonts.manrope(fontSize: 12),
                              ),
                              selected: sel,
                              selectedColor: const Color(0xFFD8F3DC),
                              onSelected: (v) => setState(() {
                                if (v) {
                                  _selectedInsectTypes.add(t);
                                } else {
                                  _selectedInsectTypes.remove(t);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                        if (_selectedInsectTypes.contains('Others (Specify)')) ...[
                          const SizedBox(height: 8),
                          _buildTextField(
                            controller: _insectTypeOtherCtrl,
                            label: 'Specify other insect type',
                            hint: 'Enter insect type',
                          ),
                        ],
                        const SizedBox(height: 12),
                      ],

                      // Disease type (disease only)
                      if (!isPest) ...[
                        _buildDropdown(
                          label: 'Type of Disease',
                          value: _diseaseType,
                          items: _diseaseTypes,
                          onChanged: (v) => setState(() => _diseaseType = v),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Crop stage (33.1.4 / 1.4 multi-select)
                      Text(
                        'Stage of Crop Affected',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _cropStages.map((s) {
                          final sel = _selectedCropStages.contains(s);
                          return FilterChip(
                            label: Text(
                              s,
                              style: GoogleFonts.manrope(fontSize: 12),
                            ),
                            selected: sel,
                            selectedColor: const Color(0xFFD8F3DC),
                            onSelected: (v) => setState(() {
                              if (v) {
                                _selectedCropStages.add(s);
                              } else {
                                _selectedCropStages.remove(s);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      // Pest-specific fields
                      if (isPest) ...[
                        _buildDropdown(
                          label: 'Level of Pest Infestation',
                          value: _infestationLevel,
                          items: _infestationLevels,
                          onChanged: (v) =>
                              setState(() => _infestationLevel = v),
                        ),
                        const SizedBox(height: 12),
                        _buildDropdown(
                          label: 'Frequency of Pest Attack',
                          value: _attackFrequency,
                          items: _attackFrequencies,
                          onChanged: (v) =>
                              setState(() => _attackFrequency = v),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Disease severity (disease only)
                      if (!isPest) ...[
                        _buildDropdown(
                          label: 'Severity',
                          value: _severity,
                          items: _severities,
                          onChanged: (v) => setState(() => _severity = v),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Symptoms
                      _buildTextField(
                        controller: _symptomsCtrl,
                        label: 'Symptoms Observed',
                        hint: 'Describe visible symptoms',
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),

                      // Methods Used to Control (33.1.8 & 1.7 single-select)
                      _buildDropdown(
                        label: 'Methods Used to Control',
                        value: _selectedControlMethod,
                        items: _controlMethods,
                        onChanged: (v) =>
                            setState(() => _selectedControlMethod = v),
                      ),
                      if (_selectedControlMethod == 'Others (Specify)') ...[
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _controlMethodOtherCtrl,
                          label: 'Specify other control method',
                          hint: 'Enter control method',
                        ),
                      ],
                      if (_selectedControlMethod != null &&
                          _selectedControlMethod != 'No control') ...[
                        const SizedBox(height: 12),
                        _buildDropdown(
                          label: 'Effectiveness of Management Method',
                          value: _managementEffectiveness,
                          items: _effectivenessLevels,
                          onChanged: (v) =>
                              setState(() => _managementEffectiveness = v),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // D33.1.7 Optional Photo Attachment
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final path =
                                  await MediaCaptureHelper.pickImagePath(
                                    context,
                                    fallbackPrefix: 'pest_photo',
                                    existingRef: _photoRef,
                                  );
                              if (!mounted || path == null) return;
                              setState(() => _photoRef = path);
                            },
                            icon: Icon(
                              _photoRef != null
                                  ? Icons.check_circle_outline
                                  : Icons.camera_alt_outlined,
                              size: 16,
                            ),
                            label: Text(
                              _photoRef != null
                                  ? 'Photo Attached (Tap to Retake)'
                                  : 'Attach Pest/Disease Photo (Optional)',
                              style: GoogleFonts.manrope(fontSize: 12),
                            ),
                          ),
                          if (_photoRef != null)
                            IconButton(
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () => setState(() => _photoRef = null),
                            ),
                        ],
                      ),
                      if (_photoRef != null)
                        MediaCaptureHelper.buildPhotoPreview(
                          context,
                          path: _photoRef,
                          onRemove: () => setState(() => _photoRef = null),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        widget.existing != null ? 'Update' : 'Save',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.manrope(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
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
              borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
            ),
            isDense: true,
          ),
          style: GoogleFonts.manrope(fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    style: GoogleFonts.manrope(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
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
              borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
            ),
            isDense: true,
          ),
          hint: Text(
            'Select...',
            style: GoogleFonts.manrope(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
          ),
          isExpanded: true,
          style: GoogleFonts.manrope(fontSize: 13, color: Colors.grey.shade800),
          dropdownColor: Colors.white,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Data model for a single pests_diseases record (Section F — Livestock)
// Uses the same pests_diseases table but with incident_type = 'livestock_pest'
// or 'livestock_disease'. crop_name stores the livestock name.
// Section E records (incident_type = 'pest' | 'disease') are never touched.
//
// OFFLINE-SYNC CONTRACT (F.1 / F.2):
//   • Every record carries a stable client-generated UUID in [id].
//   • The UUID is assigned before the record is first persisted and never
//     changes through UI state, local persistence, or Supabase sync.
//   • [toDbMap] always includes the id so that upsert is idempotent.
//   • Retrying the same save will update the same DB row (no duplicates).
//   • Editing preserves the UUID via [copyWith].
//   • Deletion uses the same UUID to target the exact DB row.
// ─────────────────────────────────────────────────────────────────────────────
class LivestockPestDiseaseRecord {
  /// Stable client-generated UUID. Never null — assigned before first save.
  final String id;
  final String incidentType; // 'livestock_pest' | 'livestock_disease'
  final String livestockName; // stored in crop_name column
  final String pestDiseaseName;
  final String? animalStage; // Young / Adult / Pregnancy / Old / All time
  final String? infestationLevel; // livestock_pest only: Low / Medium / High
  final String?
  attackFrequency; // livestock_pest only: Rare / Seasonal / Frequent
  final String? symptoms;
  final String?
  diseaseType; // livestock_disease only: Fungal / Bacterial / Viral
  final String? severity; // livestock_disease only: Mild / Moderate / Severe
  final String? controlMethod; // livestock_disease only
  final String? photoRef; // E3.6 optional photo attachment

  const LivestockPestDiseaseRecord({
    required this.id,
    required this.incidentType,
    required this.livestockName,
    required this.pestDiseaseName,
    this.animalStage,
    this.infestationLevel,
    this.attackFrequency,
    this.symptoms,
    this.diseaseType,
    this.severity,
    this.controlMethod,
    this.photoRef,
  });

  LivestockPestDiseaseRecord copyWith({
    String? id,
    String? incidentType,
    String? livestockName,
    String? pestDiseaseName,
    String? animalStage,
    String? infestationLevel,
    String? attackFrequency,
    String? symptoms,
    String? diseaseType,
    String? severity,
    String? controlMethod,
    String? photoRef,
  }) {
    return LivestockPestDiseaseRecord(
      id: id ?? this.id,
      incidentType: incidentType ?? this.incidentType,
      livestockName: livestockName ?? this.livestockName,
      pestDiseaseName: pestDiseaseName ?? this.pestDiseaseName,
      animalStage: animalStage ?? this.animalStage,
      infestationLevel: infestationLevel ?? this.infestationLevel,
      attackFrequency: attackFrequency ?? this.attackFrequency,
      symptoms: symptoms ?? this.symptoms,
      diseaseType: diseaseType ?? this.diseaseType,
      severity: severity ?? this.severity,
      controlMethod: controlMethod ?? this.controlMethod,
      photoRef: photoRef ?? this.photoRef,
    );
  }

  /// Produces the DB payload including the stable [id].
  /// Always used for upsert so the same UUID targets the same row.
  Map<String, dynamic> toDbMap(String householdId, String surveyId) => {
    'id': id,
    'household_id': householdId,
    'survey_id': surveyId,
    'incident_type': incidentType,
    'crop_name': livestockName, // repurposed column
    'pest_disease_name': pestDiseaseName,
    'animal_stage': animalStage,
    'infestation_level': infestationLevel,
    'attack_frequency': attackFrequency,
    'symptoms': symptoms,
    'disease_type': diseaseType,
    'severity': severity,
    'control_method': controlMethod,
  };

  factory LivestockPestDiseaseRecord.fromDbRow(Map<String, dynamic> row) {
    return LivestockPestDiseaseRecord(
      id: row['id'] as String,
      incidentType: (row['incident_type'] as String?) ?? 'livestock_pest',
      livestockName: (row['crop_name'] as String?) ?? '',
      pestDiseaseName: (row['pest_disease_name'] as String?) ?? '',
      animalStage: row['animal_stage'] as String?,
      infestationLevel: row['infestation_level'] as String?,
      attackFrequency: row['attack_frequency'] as String?,
      symptoms: row['symptoms'] as String?,
      diseaseType: row['disease_type'] as String?,
      severity: row['severity'] as String?,
      controlMethod: row['control_method'] as String?,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section F Widget — Livestock Pest & Disease Management
// Completely separate from PestDiseaseSectionWidget (Section E).
// Only loads/saves records with incident_type IN ('livestock_pest','livestock_disease').
// ─────────────────────────────────────────────────────────────────────────────
class LivestockPestDiseaseSectionWidget extends StatefulWidget {
  final String householdId;
  final String surveyId;
  final bool isReadOnly;
  final Map<String, dynamic>? initialAnswers;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;

  const LivestockPestDiseaseSectionWidget({
    super.key,
    required this.householdId,
    required this.surveyId,
    this.isReadOnly = false,
    this.initialAnswers,
    this.onDataChanged,
  });

  @override
  State<LivestockPestDiseaseSectionWidget> createState() =>
      _LivestockPestDiseaseSectionWidgetState();
}

class _LivestockPestDiseaseSectionWidgetState
    extends State<LivestockPestDiseaseSectionWidget> {
  List<LivestockPestDiseaseRecord> _records = [];
  bool _isLoading = true;
  bool _isSaving = false;

  // E5–E13 state
  final Set<String> _e5ExternalParasites = {};
  late final TextEditingController _e5OtherCtrl;
  final Set<String> _e6VetAdvice = {};
  late final TextEditingController _e6OtherCtrl;
  String? _e7VaccinationDeworming;
  String? _e8Mortality12m;
  late final TextEditingController _e8SpeciesCtrl;
  late final TextEditingController _e8CountCtrl;
  late final TextEditingController _e8MonthCtrl;
  String? _e9TrainingInterest;
  final Set<String> _e10FeedingFodder = {};
  late final TextEditingController _e10OtherCtrl;
  final Set<String> _e11Difficulties = {};
  late final TextEditingController _e11OtherCtrl;
  final Set<String> _e12Breeding = {};
  late final TextEditingController _e12OtherCtrl;
  String? _e13PrimarySupport;
  late final TextEditingController _e13OtherCtrl;

  static const _uuid = Uuid();

  static const List<String> _kE5Options = [
    'Spraying',
    'Dipping',
    'Dusting',
    'Veterinary medicines',
    'Traditional/ITK',
    'Shed sanitation',
    'Others (Specify)',
    'Not controlled',
  ];
  static const List<String> _kE6Options = [
    'Veterinary doctor',
    'Para-veterinarian',
    'Livestock department',
    'Local healer/ITK',
    'Input/medicine seller',
    'Self',
    'Others (Specify)',
    'No advice received',
  ];
  static const List<String> _kE7Options = [
    'Regularly',
    'Occasionally',
    'Never',
    'Not aware',
    'Not applicable',
  ];
  static const List<String> _kE10Options = [
    'Grazing',
    'Stall feeding',
    'Cut-and-carry green fodder',
    'Crop residues',
    'Purchased feed',
    'Tree leaves and forest fodder',
    'Combination',
    'Others (Specify)',
  ];
  static const List<String> _kE11Options = [
    'Shortage of green fodder',
    'Seasonal shortage of feed',
    'High feed cost',
    'Lack of grazing land',
    'Poor housing facilities',
    'Breeding difficulties',
    'Veterinary services unavailable',
    'Labour shortage',
    'Lack of improved breeds',
    'Marketing difficulties',
    'Lack of awareness',
    'Others (Specify)',
  ];
  static const List<String> _kE12Options = [
    'Natural mating',
    'Controlled mating',
    'Artificial insemination',
    'Purchase of breeding animals',
    'Own-reared replacement',
    'Not followed',
    'Others (Specify)',
  ];
  static const List<String> _kE13Options = [
    'Improved breeds',
    'Quality animals or chicks',
    'Fodder development',
    'Feed and nutrition support',
    'Housing improvement',
    'Veterinary and vaccination services',
    'Breeding services',
    'Training',
    'Processing and value addition',
    'Marketing and market linkages',
    'Credit or financial assistance',
    'Others (Specify)',
  ];

  @override
  void initState() {
    super.initState();
    final ans = widget.initialAnswers ?? const {};
    void loadSet(String k, Set<String> target) {
      if (ans[k] is List) {
        target.addAll(
          (ans[k] as List).map((e) {
            final s = e.toString();
            return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
          }),
        );
      }
    }

    loadSet('E5_external_parasites', _e5ExternalParasites);
    _e5OtherCtrl = TextEditingController(
      text: ans['E5_external_parasites_other']?.toString() ?? '',
    );
    loadSet('E6_vet_advice', _e6VetAdvice);
    _e6OtherCtrl = TextEditingController(
      text: ans['E6_vet_advice_other']?.toString() ?? '',
    );
    _e7VaccinationDeworming = ans['E7_vaccination_deworming']?.toString();
    _e8Mortality12m = ans['E8_mortality_12m']?.toString();
    _e8SpeciesCtrl = TextEditingController(
      text: ans['E8_mortality_species']?.toString() ?? '',
    );
    _e8CountCtrl = TextEditingController(
      text: ans['E8_mortality_count']?.toString() ?? '',
    );
    _e8MonthCtrl = TextEditingController(
      text: ans['E8_mortality_month']?.toString() ?? '',
    );
    _e9TrainingInterest = ans['E9_training_interest']?.toString();
    loadSet('E10_feeding_fodder', _e10FeedingFodder);
    _e10OtherCtrl = TextEditingController(
      text: ans['E10_feeding_fodder_other']?.toString() ?? '',
    );
    loadSet('E11_livestock_difficulties', _e11Difficulties);
    _e11OtherCtrl = TextEditingController(
      text: ans['E11_livestock_difficulties_other']?.toString() ?? '',
    );
    loadSet('E12_breeding_replacement', _e12Breeding);
    _e12OtherCtrl = TextEditingController(
      text: ans['E12_breeding_replacement_other']?.toString() ?? '',
    );
    _e13PrimarySupport = ans['E13_primary_support']?.toString();
    _e13OtherCtrl = TextEditingController(
      text: ans['E13_primary_support_other']?.toString() ?? '',
    );
    _loadRecords();
  }

  @override
  void dispose() {
    _e5OtherCtrl.dispose();
    _e6OtherCtrl.dispose();
    _e8SpeciesCtrl.dispose();
    _e8CountCtrl.dispose();
    _e8MonthCtrl.dispose();
    _e10OtherCtrl.dispose();
    _e11OtherCtrl.dispose();
    _e12OtherCtrl.dispose();
    _e13OtherCtrl.dispose();
    super.dispose();
  }

  void _emitE5ToE13() {
    widget.onDataChanged?.call({
      'E5_external_parasites': _e5ExternalParasites.toList(),
      'E5_external_parasites_other': _e5OtherCtrl.text.trim(),
      'E6_vet_advice': _e6VetAdvice.toList(),
      'E6_vet_advice_other': _e6OtherCtrl.text.trim(),
      'E7_vaccination_deworming': _e7VaccinationDeworming,
      'E8_mortality_12m': _e8Mortality12m,
      'E8_mortality_species': _e8SpeciesCtrl.text.trim(),
      'E8_mortality_count': _e8CountCtrl.text.trim(),
      'E8_mortality_month': _e8MonthCtrl.text.trim(),
      'E9_training_interest': _e9TrainingInterest,
      'E10_feeding_fodder': _e10FeedingFodder.toList(),
      'E10_feeding_fodder_other': _e10OtherCtrl.text.trim(),
      'E11_livestock_difficulties': _e11Difficulties.toList(),
      'E11_livestock_difficulties_other': _e11OtherCtrl.text.trim(),
      'E12_breeding_replacement': _e12Breeding.toList(),
      'E12_breeding_replacement_other': _e12OtherCtrl.text.trim(),
      'E13_primary_support': _e13PrimarySupport,
      'E13_primary_support_other': _e13OtherCtrl.text.trim(),
    });
  }

  List<String> _getPractisedLivestock() {
    final ans = widget.initialAnswers ?? const {};
    final list = <String>[];
    final raw = ans['C10-LIVESTOCK'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map && item['is_practised'] == true) {
          final name = item['name']?.toString().trim() ?? '';
          if (name.isNotEmpty && !list.contains(name)) list.add(name);
        }
      }
    }
    if (list.isEmpty && ans['D3b_enterprises'] is Map) {
      final d3b = ans['D3b_enterprises'] as Map;
      for (final cat in ['Livestock', 'Poultry', 'Fishery', 'Apiculture']) {
        final entry = d3b[cat];
        if (entry is Map &&
            entry['status'] != 'Not practised' &&
            entry['selected'] is List) {
          for (final s in (entry['selected'] as List)) {
            final name = s.toString().trim();
            if (name.isNotEmpty && !list.contains(name)) list.add(name);
          }
        }
      }
    }
    return list;
  }

  Future<void> _loadRecords() async {
    if (widget.surveyId.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final db = LocalDatabaseService.instance;
    final recordsById = <String, LivestockPestDiseaseRecord>{};
    final pendingOperations = await db.getPendingSyncOperations();

    final pendingDeletionIds = pendingOperations
        .where(
          (op) =>
              op['target_table'] == 'pests_diseases' &&
              op['operation_type'] == 'delete' &&
              op['survey_id']?.toString() == widget.surveyId &&
              op['household_id']?.toString() == widget.householdId,
        )
        .map((op) => op['record_id']?.toString())
        .whereType<String>()
        .toSet();
    try {
      // Load locally saved records first, including offline saves.
      if (db.isAvailable) {
        final localRows = await db.getPestsDiseases(
          surveyId: widget.surveyId,
          householdId: widget.householdId,
        );

        for (final row in localRows) {
          final incidentType = row['incident_type']?.toString() ?? '';
          if (incidentType != 'livestock_pest' &&
              incidentType != 'livestock_disease') {
            continue;
          }

          try {
            final rawJson = row['pest_data_json']?.toString();
            if (rawJson == null || rawJson.isEmpty) continue;

            final decoded = jsonDecode(rawJson);
            if (decoded is! Map) continue;

            final payload = Map<String, dynamic>.from(decoded);
            payload['id'] ??= row['id'];
            payload['household_id'] ??= widget.householdId;
            payload['survey_id'] ??= widget.surveyId;
            payload['incident_type'] ??= incidentType;

            final record = LivestockPestDiseaseRecord.fromDbRow(payload);
            recordsById[record.id] = record;
          } catch (e) {
            debugPrint('Could not parse local livestock record: $e');
          }
        }
      }

      // Merge server records when online. Local values take precedence.
      if (ConnectivityService.instance.isOnline) {
        try {
          final rows = await SupabaseService.instance.client
              .from('pests_diseases')
              .select()
              .eq('household_id', widget.householdId)
              .eq('survey_id', widget.surveyId)
              .inFilter('incident_type', [
                'livestock_pest',
                'livestock_disease',
              ])
              .order('created_at', ascending: true);

          for (final row in rows as List) {
            final record = LivestockPestDiseaseRecord.fromDbRow(
              Map<String, dynamic>.from(row),
            );

            if (pendingDeletionIds.contains(record.id)) {
              continue;
            }

            recordsById.putIfAbsent(record.id, () => record);
          }
        } catch (e) {
          debugPrint('Livestock server load failed; using local data: $e');
        }
      }

      if (mounted) {
        setState(() {
          _records = recordsById.values.toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Livestock local load error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Persists a record using idempotent upsert keyed on the record's stable UUID.
  /// Retrying the same record updates the same DB row and never creates a duplicate.
  Future<void> _saveRecord(LivestockPestDiseaseRecord record) async {
    if (!mounted) return;

    setState(() => _isSaving = true);

    final payload = record.toDbMap(widget.householdId, widget.surveyId);
    final db = LocalDatabaseService.instance;
    final isOnline = ConnectivityService.instance.isOnline;

    try {
      // 1. Save locally first. Keep the record's stable UUID.
      if (!db.isAvailable) {
        throw StateError('Local database is unavailable.');
      }

      await db.upsertPestDisease({
        'id': record.id,
        'survey_id': widget.surveyId,
        'household_id': widget.householdId,
        'incident_type': record.incidentType,
        'pest_data_json': jsonEncode(payload),
        'created_at': DateTime.now().toIso8601String(),
      });

      // 2. Queue an idempotent upsert for synchronization.
      final operationId = 'pest_${widget.surveyId}_${record.id}';
      final payloadJson = jsonEncode(payload);

      await db.enqueueSyncOperation(
        operationId: operationId,
        targetTable: 'pests_diseases',
        operationType: 'upsert',
        surveyId: widget.surveyId,
        householdId: widget.householdId,
        recordId: record.id,
        payloadJson: payloadJson,
      );

      await db.updatePendingSyncPayload(
        operationId: operationId,
        payloadJson: payloadJson,
      );

      // 3. Update the screen immediately after the local save.
      if (mounted) {
        setState(() {
          final index = _records.indexWhere((r) => r.id == record.id);
          if (index >= 0) {
            _records[index] = record;
          } else {
            _records.add(record);
          }
        });
      }

      // 4. Online sync is best-effort; local data remains saved on failure.
      if (isOnline) {
        try {
          await SupabaseService.instance.client
              .from('pests_diseases')
              .upsert(payload, onConflict: 'id');

          await db.markSyncOperationComplete(operationId);
        } catch (syncError) {
          debugPrint(
            'Livestock record saved locally; sync pending: $syncError',
          );
        }
      }

      Fluttertoast.showToast(
        msg: isOnline
            ? 'Record saved locally; sync queued if needed'
            : 'Record saved locally',
        backgroundColor: AppTheme.success,
        textColor: Colors.white,
      );
    } catch (e) {
      debugPrint('Livestock local save failed: $e');

      Fluttertoast.showToast(
        msg: 'Local save failed: ${e.toString()}',
        backgroundColor: AppTheme.error,
        textColor: Colors.white,
        toastLength: Toast.LENGTH_LONG,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteRecord(LivestockPestDiseaseRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Delete Record',
          style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Delete "${record.pestDiseaseName}" (${record.livestockName})?',
          style: GoogleFonts.manrope(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.manrope()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.error),
            child: Text(
              'Delete',
              style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final db = LocalDatabaseService.instance;

      if (!db.isAvailable) {
        throw StateError('Local database is unavailable');
      }

      await db.queuePestDiseaseDeletion(
        surveyId: widget.surveyId,
        householdId: widget.householdId,
        recordId: record.id,
      );

      await db.deletePestDisease(record.id);

      if (mounted) {
        setState(() {
          _records.removeWhere((r) => r.id == record.id);
        });
      }

      Fluttertoast.showToast(
        msg: ConnectivityService.instance.isOnline
            ? 'Record deleted locally; server deletion queued'
            : 'Record deleted locally; will sync when online',
        backgroundColor: AppTheme.warning,
        textColor: Colors.white,
      );
    } catch (e) {
      debugPrint('Livestock pest/disease delete error: $e');

      Fluttertoast.showToast(
        msg: 'Failed to delete record. Please try again.',
        backgroundColor: AppTheme.error,
        textColor: Colors.white,
      );
    }
  }

  void _openAddEditDialog({
    LivestockPestDiseaseRecord? existing,
    required String type,
  }) {
    // For new records: assign a stable client-generated UUID now, before the
    // dialog opens. This UUID travels with the record through UI state and
    // into the DB upsert — it is never replaced.
    // For existing records: the UUID is preserved from the loaded/saved record.
    final recordForDialog =
        existing ??
        LivestockPestDiseaseRecord(
          id: _uuid.v4(),
          incidentType: type,
          livestockName: '',
          pestDiseaseName: '',
        );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _LivestockFormDialog(
        incidentType: type,
        existing: recordForDialog,
        availableLivestock: _getPractisedLivestock(),
        onSave: (record) {
          Navigator.pop(ctx);
          _saveRecord(record);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pestRecords = _records
        .where((r) => r.incidentType == 'livestock_pest')
        .toList();
    final diseaseRecords = _records
        .where((r) => r.incidentType == 'livestock_disease')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.teal.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.teal.withAlpha(60)),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.teal,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'E: Livestock Health, Management & Support (E3–E13)',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.teal.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          // ── E3 Livestock Pest Incidence ────────────────────────
          _buildSubsectionHeader(
            context,
            'E3. Livestock Pest Management',
            Icons.pest_control_outlined,
            Colors.orange.shade700,
          ),
          if (pestRecords.isEmpty)
            _buildEmptyState('No livestock pest records added yet.')
          else
            ...pestRecords.map(
              (r) => _buildRecordCard(context, record: r, theme: theme),
            ),
          if (!widget.isReadOnly)
            _buildAddButton(
              label: 'Add Livestock Pest Record',
              color: Colors.orange.shade700,
              onTap: () => _openAddEditDialog(type: 'livestock_pest'),
            ),

          const SizedBox(height: 8),

          // ── E4 Livestock Disease Incidence ─────────────────────
          _buildSubsectionHeader(
            context,
            'E4. Livestock Disease Management',
            Icons.vaccines_outlined,
            Colors.red.shade700,
          ),
          if (diseaseRecords.isEmpty)
            _buildEmptyState('No livestock disease records added yet.')
          else
            ...diseaseRecords.map(
              (r) => _buildRecordCard(context, record: r, theme: theme),
            ),
          if (!widget.isReadOnly)
            _buildAddButton(
              label: 'Add Livestock Disease Record',
              color: Colors.red.shade700,
              onTap: () => _openAddEditDialog(type: 'livestock_disease'),
            ),

          const SizedBox(height: 16),
          _buildE5ToE13Section(theme),
        ],
      ],
    );
  }

  Widget _buildE5ToE13Section(ThemeData theme) {
    Widget multiChips(
      String title,
      List<String> options,
      Set<String> target, {
      String? exclusiveOption,
      TextEditingController? otherCtrl,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: options.map((opt) {
              final sel = target.contains(opt);
              return FilterChip(
                label: Text(
                  opt,
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                    color: sel
                        ? const Color(0xFF1B4332)
                        : const Color(0xFF1E293B),
                  ),
                ),
                selected: sel,
                selectedColor: const Color(0xFFD8F3DC),
                onSelected: widget.isReadOnly
                    ? null
                    : (v) {
                        setState(() {
                          if (v) {
                            if (exclusiveOption != null) {
                              if (opt == exclusiveOption) {
                                target.clear();
                              } else {
                                target.remove(exclusiveOption);
                              }
                            }
                            target.add(opt);
                          } else {
                            target.remove(opt);
                          }
                        });
                        _emitE5ToE13();
                      },
              );
            }).toList(),
          ),
          if (otherCtrl != null && target.contains('Others (Specify)')) ...[
            const SizedBox(height: 8),
            TextFormField(
              controller: otherCtrl,
              readOnly: widget.isReadOnly,
              decoration: InputDecoration(
                hintText: 'Specify other',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _emitE5ToE13(),
            ),
          ],
          const SizedBox(height: 14),
        ],
      );
    }

    Widget singleChips(
      String title,
      List<String> options,
      String? current,
      ValueChanged<String?> onChanged, {
      TextEditingController? otherCtrl,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: options.map((opt) {
              final sel = current == opt;
              return ChoiceChip(
                label: Text(
                  opt,
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                    color: sel
                        ? const Color(0xFF1B4332)
                        : const Color(0xFF1E293B),
                  ),
                ),
                selected: sel,
                selectedColor: const Color(0xFFD8F3DC),
                onSelected: widget.isReadOnly
                    ? null
                    : (v) {
                        setState(() => onChanged(v ? opt : null));
                        _emitE5ToE13();
                      },
              );
            }).toList(),
          ),
          if (otherCtrl != null && current == 'Others (Specify)') ...[
            const SizedBox(height: 8),
            TextFormField(
              controller: otherCtrl,
              readOnly: widget.isReadOnly,
              decoration: InputDecoration(
                hintText: 'Specify other',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _emitE5ToE13(),
            ),
          ],
          const SizedBox(height: 14),
        ],
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          multiChips(
            'E5. Methods followed to control external parasites',
            _kE5Options,
            _e5ExternalParasites,
            exclusiveOption: 'Not controlled',
            otherCtrl: _e5OtherCtrl,
          ),
          multiChips(
            'E6. Who provides treatment or veterinary advice?',
            _kE6Options,
            _e6VetAdvice,
            exclusiveOption: 'No advice received',
            otherCtrl: _e6OtherCtrl,
          ),
          singleChips(
            'E7. Are animals/birds vaccination / deworming followed?',
            _kE7Options,
            _e7VaccinationDeworming,
            (v) => _e7VaccinationDeworming = v,
          ),
          singleChips(
            'E8. Any livestock/poultry mortality due to disease in the last 12 months?',
            const ['Yes', 'No', "Don't know"],
            _e8Mortality12m,
            (v) => _e8Mortality12m = v,
          ),
          if (_e8Mortality12m == 'Yes') ...[
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _e8SpeciesCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: InputDecoration(
                      labelText: 'Species',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onChanged: (_) => _emitE5ToE13(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _e8CountCtrl,
                    readOnly: widget.isReadOnly,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Number died',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onChanged: (_) => _emitE5ToE13(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _e8MonthCtrl,
              readOnly: widget.isReadOnly,
              decoration: InputDecoration(
                labelText: 'Approximate month',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => _emitE5ToE13(),
            ),
            const SizedBox(height: 14),
          ],
          singleChips(
            'E9. Are you interested in training/campaign on livestock health, feed management and disease prevention?',
            const ['Yes', 'No'],
            _e9TrainingInterest,
            (v) => _e9TrainingInterest = v,
          ),
          multiChips(
            'E10. How do you manage feeding and fodder requirements for your livestock?',
            _kE10Options,
            _e10FeedingFodder,
            otherCtrl: _e10OtherCtrl,
          ),
          multiChips(
            'E11. What are the major difficulties you face in livestock rearing?',
            _kE11Options,
            _e11Difficulties,
            otherCtrl: _e11OtherCtrl,
          ),
          multiChips(
            'E12. How do you manage breeding/insemination and replacement of livestock?',
            _kE12Options,
            _e12Breeding,
            exclusiveOption: 'Not followed',
            otherCtrl: _e12OtherCtrl,
          ),
          singleChips(
            'E13. What primary support would you require to improve and sustain your livestock-based livelihood?',
            _kE13Options,
            _e13PrimarySupport,
            (v) => _e13PrimarySupport = v,
            otherCtrl: _e13OtherCtrl,
          ),
        ],
      ),
    );
  }

  Widget _buildSubsectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Text(
        message,
        style: GoogleFonts.manrope(
          fontSize: 12,
          color: Colors.grey.shade500,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _buildAddButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: OutlinedButton.icon(
        onPressed: _isSaving ? null : onTap,
        icon: Icon(Icons.add_circle_outline, size: 16, color: color),
        label: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color.withAlpha(150)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        ),
      ),
    );
  }

  Widget _buildRecordCard(
    BuildContext context, {
    required LivestockPestDiseaseRecord record,
    required ThemeData theme,
  }) {
    final isPest = record.incidentType == 'livestock_pest';
    final accentColor = isPest ? Colors.orange.shade700 : Colors.red.shade700;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accentColor.withAlpha(80)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.pestDiseaseName.isNotEmpty
                          ? record.pestDiseaseName
                          : '(unnamed)',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'Livestock: ${record.livestockName.isNotEmpty ? record.livestockName : "—"}',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.isReadOnly) ...[
                IconButton(
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppTheme.primary,
                  ),
                  onPressed: () => _openAddEditDialog(
                    existing: record,
                    type: record.incidentType,
                  ),
                  tooltip: 'Edit',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppTheme.error,
                  ),
                  onPressed: () => _deleteRecord(record),
                  tooltip: 'Delete',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (record.animalStage != null && record.animalStage!.isNotEmpty)
                _chip('Stage: ${record.animalStage!}', accentColor),
              if (isPest) ...[
                if (record.infestationLevel != null &&
                    record.infestationLevel!.isNotEmpty)
                  _chip(
                    'Infestation: ${record.infestationLevel!}',
                    accentColor,
                  ),
                if (record.attackFrequency != null &&
                    record.attackFrequency!.isNotEmpty)
                  _chip('Frequency: ${record.attackFrequency!}', accentColor),
              ] else ...[
                if (record.diseaseType != null &&
                    record.diseaseType!.isNotEmpty)
                  _chip('Type: ${record.diseaseType!}', accentColor),
                if (record.severity != null && record.severity!.isNotEmpty)
                  _chip('Severity: ${record.severity!}', accentColor),
              ],
            ],
          ),
          if (record.symptoms != null && record.symptoms!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Symptoms: ${record.symptoms!}',
              style: GoogleFonts.manrope(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (!isPest &&
              record.controlMethod != null &&
              record.controlMethod!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Control: ${record.controlMethod!}',
              style: GoogleFonts.manrope(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add / Edit Form Dialog for Livestock Pest / Disease (Section F)
// ─────────────────────────────────────────────────────────────────────────────
class _LivestockFormDialog extends StatefulWidget {
  final String incidentType; // 'livestock_pest' | 'livestock_disease'
  /// Always non-null: caller pre-assigns a UUID for new records.
  final LivestockPestDiseaseRecord existing;
  final List<String> availableLivestock;
  final ValueChanged<LivestockPestDiseaseRecord> onSave;

  const _LivestockFormDialog({
    required this.incidentType,
    required this.existing,
    this.availableLivestock = const [],
    required this.onSave,
  });

  @override
  State<_LivestockFormDialog> createState() => _LivestockFormDialogState();
}

class _LivestockFormDialogState extends State<_LivestockFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _livestockNameCtrl;
  late final TextEditingController _pestDiseaseNameCtrl;
  late final TextEditingController _symptomsCtrl;
  late final TextEditingController _controlMethodCtrl;

  String? _selectedLivestockOption;
  static const String _kOtherLivestockOption = 'Others (Specify)';

  final Set<String> _selectedAnimalStages = {};
  final Set<String> _selectedControlMethods = {};
  String? _infestationLevel;
  String? _attackFrequency;
  String? _severity;
  String? _diseaseType;
  String? _photoRef;

  static const _animalStages = [
    'Young',
    'Adult',
    'Pregnancy',
    'Old',
    'All stages',
  ];
  static const _infestationLevels = ['Low', 'Medium', 'High'];
  static const _attackFrequencies = ['Rare', 'Seasonal', 'Frequent'];
  static const _severities = ['Mild', 'Moderate', 'Severe'];
  static const _diseaseTypes = [
    'Fungal',
    'Bacterial',
    'Viral',
    'Others (Specify)',
    'Not known',
  ];
  static const _diseaseControlOptions = [
    'Veterinary treatment',
    'Vaccination',
    'Traditional/ITK',
    'Isolation',
    'Biosecurity',
    'Others (Specify)',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final existingName = e.livestockName.trim();
    _livestockNameCtrl = TextEditingController(text: existingName);
    if (widget.availableLivestock.isNotEmpty) {
      if (existingName.isNotEmpty &&
          widget.availableLivestock.contains(existingName)) {
        _selectedLivestockOption = existingName;
      } else if (existingName.isNotEmpty) {
        _selectedLivestockOption = _kOtherLivestockOption;
      } else {
        _selectedLivestockOption = widget.availableLivestock.first;
        _livestockNameCtrl.text = widget.availableLivestock.first;
      }
    }
    _pestDiseaseNameCtrl = TextEditingController(text: e.pestDiseaseName);
    _symptomsCtrl = TextEditingController(text: e.symptoms ?? '');
    final rawCtrl = e.controlMethod ?? '';
    final extraParts = <String>[];
    for (final part
        in rawCtrl.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty)) {
      if (_diseaseControlOptions.contains(part)) {
        _selectedControlMethods.add(part);
      } else {
        extraParts.add(part);
      }
    }
    _controlMethodCtrl = TextEditingController(text: extraParts.join(', '));
    if (e.animalStage != null && e.animalStage!.trim().isNotEmpty) {
      _selectedAnimalStages.addAll(
        e.animalStage!
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty),
      );
    }
    _infestationLevel = e.infestationLevel;
    _attackFrequency = e.attackFrequency;
    _severity = e.severity;
    _diseaseType = e.diseaseType;
    _photoRef = e.photoRef;
  }

  @override
  void dispose() {
    _livestockNameCtrl.dispose();
    _pestDiseaseNameCtrl.dispose();
    _symptomsCtrl.dispose();
    _controlMethodCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final isPest = widget.incidentType == 'livestock_pest';
    final controlParts = <String>[..._selectedControlMethods];
    if (_controlMethodCtrl.text.trim().isNotEmpty) {
      controlParts.add(_controlMethodCtrl.text.trim());
    }
    final record = LivestockPestDiseaseRecord(
      id: widget.existing.id,
      incidentType: widget.incidentType,
      livestockName: _livestockNameCtrl.text.trim(),
      pestDiseaseName: _pestDiseaseNameCtrl.text.trim(),
      animalStage: _selectedAnimalStages.isEmpty
          ? null
          : _selectedAnimalStages.join(', '),
      infestationLevel: isPest ? _infestationLevel : null,
      attackFrequency: isPest ? _attackFrequency : null,
      symptoms: _symptomsCtrl.text.trim().isEmpty
          ? null
          : _symptomsCtrl.text.trim(),
      diseaseType: isPest ? null : _diseaseType,
      severity: isPest ? null : _severity,
      controlMethod: isPest
          ? null
          : (controlParts.isEmpty ? null : controlParts.join(', ')),
      photoRef: _photoRef,
    );
    widget.onSave(record);
  }

  @override
  Widget build(BuildContext context) {
    final isPest = widget.incidentType == 'livestock_pest';
    final title = isPest
        ? 'E3 — Add Livestock Pest Record'
        : 'E4 — Add Livestock Disease Record';
    final editTitle = isPest
        ? 'E3 — Edit Livestock Pest Record'
        : 'E4 — Edit Livestock Disease Record';
    final accentColor = isPest ? Colors.orange.shade700 : Colors.red.shade700;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              decoration: BoxDecoration(
                color: accentColor.withAlpha(25),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPest
                        ? Icons.pest_control_outlined
                        : Icons.vaccines_outlined,
                    color: accentColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.existing.livestockName.isNotEmpty
                          ? editTitle
                          : title,
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ],
              ),
            ),

            // Form body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Livestock name (linked to E1/D3b practised species with Other fallback)
                      if (widget.availableLivestock.isNotEmpty) ...[
                        _buildDropdown(
                          label: 'Name of the livestock *',
                          value: _selectedLivestockOption,
                          items: [
                            ...widget.availableLivestock,
                            _kOtherLivestockOption,
                          ],
                          onChanged: (v) {
                            setState(() {
                              _selectedLivestockOption = v;
                              if (v != null && v != _kOtherLivestockOption) {
                                _livestockNameCtrl.text = v;
                              } else if (v == _kOtherLivestockOption &&
                                  widget.availableLivestock.contains(
                                    _livestockNameCtrl.text.trim(),
                                  )) {
                                _livestockNameCtrl.clear();
                              }
                            });
                          },
                        ),
                        if (_selectedLivestockOption ==
                            _kOtherLivestockOption) ...[
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: _livestockNameCtrl,
                            label: 'Specify livestock name *',
                            hint: 'e.g. Cattle, Pig, Poultry',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Livestock name is required'
                                : null,
                          ),
                        ],
                      ] else
                        _buildTextField(
                          controller: _livestockNameCtrl,
                          label: 'Name of the livestock *',
                          hint: 'e.g. Cattle, Pig, Poultry',
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Livestock name is required'
                              : null,
                        ),
                      const SizedBox(height: 12),

                      // Pest / Disease name
                      _buildTextField(
                        controller: _pestDiseaseNameCtrl,
                        label: isPest
                            ? 'Name of major insect pests observed in livestock *'
                            : 'Name of major diseases observed in livestock *',
                        hint: isPest
                            ? 'e.g. Ticks, Lice, Mites'
                            : 'e.g. FMD, Swine fever, Newcastle disease',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'This field is required'
                            : null,
                      ),
                      const SizedBox(height: 12),

                      // Animal stage (multi-select; 'All stages' exclusive)
                      Text(
                        'Stage when animal affected',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _animalStages.map((s) {
                          final sel = _selectedAnimalStages.contains(s);
                          return FilterChip(
                            label: Text(
                              s,
                              style: GoogleFonts.manrope(fontSize: 12),
                            ),
                            selected: sel,
                            selectedColor: const Color(0xFFD8F3DC),
                            onSelected: (v) => setState(() {
                              if (v) {
                                if (s == 'All stages') {
                                  _selectedAnimalStages.clear();
                                } else {
                                  _selectedAnimalStages.remove('All stages');
                                }
                                _selectedAnimalStages.add(s);
                              } else {
                                _selectedAnimalStages.remove(s);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      // Pest-specific fields
                      if (isPest) ...[
                        _buildDropdown(
                          label: 'Level of pest infestation',
                          value: _infestationLevel,
                          items: _infestationLevels,
                          onChanged: (v) =>
                              setState(() => _infestationLevel = v),
                        ),
                        const SizedBox(height: 12),
                        _buildDropdown(
                          label: 'Frequency of pest attack',
                          value: _attackFrequency,
                          items: _attackFrequencies,
                          onChanged: (v) =>
                              setState(() => _attackFrequency = v),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Disease-specific fields
                      if (!isPest) ...[
                        _buildDropdown(
                          label: 'Type of disease',
                          value: _diseaseType,
                          items: _diseaseTypes,
                          onChanged: (v) => setState(() => _diseaseType = v),
                        ),
                        const SizedBox(height: 12),
                        _buildDropdown(
                          label: 'Severity of disease',
                          value: _severity,
                          items: _severities,
                          onChanged: (v) => setState(() => _severity = v),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Symptoms
                      _buildTextField(
                        controller: _symptomsCtrl,
                        label: 'Symptoms observed',
                        hint: 'Describe visible symptoms',
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),

                      // E3.6 Optional photo attachment
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final path =
                                  await MediaCaptureHelper.pickImagePath(
                                    context,
                                    fallbackPrefix: 'livestock_pest_photo',
                                    existingRef: _photoRef,
                                  );
                              if (!mounted || path == null) return;
                              setState(() => _photoRef = path);
                            },
                            icon: Icon(
                              _photoRef != null
                                  ? Icons.check_circle_outline
                                  : Icons.camera_alt_outlined,
                              size: 16,
                            ),
                            label: Text(
                              _photoRef != null
                                  ? 'Photo Attached (Tap to Retake)'
                                  : 'Attach Photo (Optional)',
                              style: GoogleFonts.manrope(fontSize: 12),
                            ),
                          ),
                          if (_photoRef != null)
                            IconButton(
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () => setState(() => _photoRef = null),
                            ),
                        ],
                      ),
                      if (_photoRef != null)
                        MediaCaptureHelper.buildPhotoPreview(
                          context,
                          path: _photoRef,
                          onRemove: () => setState(() => _photoRef = null),
                        ),
                      const SizedBox(height: 12),

                      // Control method (disease only - structured multi-select + open text)
                      if (!isPest) ...[
                        Text(
                          'Methods used to control',
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _diseaseControlOptions.map((m) {
                            final sel = _selectedControlMethods.contains(m);
                            return FilterChip(
                              label: Text(
                                m,
                                style: GoogleFonts.manrope(fontSize: 12),
                              ),
                              selected: sel,
                              selectedColor: const Color(0xFFD8F3DC),
                              onSelected: (v) => setState(() {
                                if (v) {
                                  _selectedControlMethods.add(m);
                                } else {
                                  _selectedControlMethods.remove(m);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _controlMethodCtrl,
                          label: 'Additional control details / Other',
                          hint: 'e.g. Specific medicine, ITK practice',
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Update',
                        style: GoogleFonts.manrope(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.manrope(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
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
              borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
            ),
            isDense: true,
          ),
          style: GoogleFonts.manrope(fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    style: GoogleFonts.manrope(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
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
              borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
            ),
            isDense: true,
          ),
          hint: Text(
            'Select...',
            style: GoogleFonts.manrope(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
          ),
          isExpanded: true,
          style: GoogleFonts.manrope(fontSize: 13, color: Colors.grey.shade800),
          dropdownColor: Colors.white,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
        ),
      ],
    );
  }
}
