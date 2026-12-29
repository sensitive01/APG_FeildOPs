import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';

/// Dialog for creating a new Household.
/// - Admin: can select any active cluster from the dropdown.
/// - Cluster Head: cluster is preselected and locked (cannot change).
class CreateHouseholdDialog extends StatefulWidget {
  /// List of active clusters to populate the dropdown.
  final List<Map<String, dynamic>> clusters;

  /// If non-null, the cluster is preselected and the dropdown is disabled.
  /// Used for Cluster Head role.
  final String? lockedClusterId;

  /// Called after successful creation so the parent can refresh its list.
  final VoidCallback onCreated;

  const CreateHouseholdDialog({
    super.key,
    required this.clusters,
    this.lockedClusterId,
    required this.onCreated,
  });

  @override
  State<CreateHouseholdDialog> createState() => _CreateHouseholdDialogState();
}

class _CreateHouseholdDialogState extends State<CreateHouseholdDialog> {
  final _formKey = GlobalKey<FormState>();
  final _hhIdCtrl = TextEditingController();
  final _villageCtrl = TextEditingController();
  String? _selectedClusterId;
  bool _isLoading = false;
  bool _isGeneratingId = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Preselect the locked cluster (Cluster Head) or leave null (Admin).
    _selectedClusterId = widget.lockedClusterId;
  }

  @override
  void dispose() {
    _hhIdCtrl.dispose();
    _villageCtrl.dispose();
    super.dispose();
  }

  Future<void> _autoGenerateVillageHhId() async {
    if (_selectedClusterId == null || _selectedClusterId!.isEmpty) {
      setState(() => _error = 'Please select a cluster first.');
      return;
    }
    setState(() {
      _isGeneratingId = true;
      _error = null;
    });
    try {
      final client = SupabaseService.instance.client;
      final rows = await client
          .from('households')
          .select('hh_id')
          .eq('cluster_id', _selectedClusterId!);
      int maxSeq = 0;
      for (final r in (rows as List)) {
        final rawId = (r['hh_id'] as String? ?? '').trim();
        final digits = RegExp(r'\d+$').firstMatch(rawId)?.group(0);
        final numVal = int.tryParse(digits ?? '') ?? 0;
        if (numVal > maxSeq) maxSeq = numVal;
      }
      final nextSeq = (maxSeq + 1).toString().padLeft(4, '0');
      setState(() {
        _hhIdCtrl.text = nextSeq;
        _isGeneratingId = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Could not auto-generate ID: $e';
        _isGeneratingId = false;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final client = SupabaseService.instance.client;

      // Resolve the selected cluster record from the provided list.
      final clusterRecord = widget.clusters.firstWhere(
        (c) => c['id'] == _selectedClusterId,
        orElse: () => {},
      );

      // Validate that all required legacy fields are present.
      final clusterCode = clusterRecord['cluster_code'] as String?;
      final clusterName = clusterRecord['cluster_name'] as String?;
      final district = clusterRecord['district'] as String?;
      final state = clusterRecord['state'] as String?;

      if (clusterCode == null ||
          clusterCode.isEmpty ||
          clusterName == null ||
          clusterName.isEmpty ||
          district == null ||
          district.isEmpty) {
        setState(() {
          _error =
              'The selected cluster is missing required information (cluster_code, cluster_name, or district). Please contact your administrator.';
          _isLoading = false;
        });
        return;
      }

      final hhSeq = _hhIdCtrl.text.trim();
      final villageName = _villageCtrl.text.trim();
      final cleanCluster = clusterName
          .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
          .toUpperCase();
      final prefix = cleanCluster.length >= 5
          ? cleanCluster.substring(0, 5)
          : (cleanCluster.isNotEmpty
              ? cleanCluster
              : clusterCode.toUpperCase());

      // Auto-generate primary key and hh_id using HH-<FIRST_5_LETTERS_OF_CLUSTER>-<HH_ID>
      final generatedId = 'HH-$prefix-$hhSeq';

      // Check for duplicate HH_ID (global unique constraint preserved)
      final existing = await client
          .from('households')
          .select('id')
          .eq('hh_id', generatedId)
          .maybeSingle();

      if (existing != null) {
        setState(() {
          _error =
              'HH_ID $generatedId already exists. Please use a unique number.';
          _isLoading = false;
        });
        return;
      }

      // Insert the new household with all required legacy fields populated.
      // household_user_id is intentionally omitted (stays NULL).
      // Respondent details will be entered later by the Field Agent.
      await client.from('households').insert({
        'id': generatedId,
        'hh_id': generatedId,
        'name': generatedId,
        'head_name': 'Pending Survey',
        'cluster_id': _selectedClusterId,
        'cluster': clusterName,
        if (villageName.isNotEmpty) 'village': villageName,
        'district': district,
        'state': state,
        'created_by': SupabaseService.instance.currentUser?.id,
      });

      if (mounted) {
        Navigator.pop(context);
        widget.onCreated();
      }
    } catch (e) {
      if (!mounted) return;
      final errStr = e.toString();
      // Handle duplicate primary-key error gracefully.
      if (errStr.contains('duplicate key') ||
          errStr.contains('unique constraint') ||
          errStr.contains('23505')) {
        setState(() {
          _error =
              'A household with this HH_ID and cluster combination already exists. Please use a different HH_ID.';
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = errStr;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 480,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Household',
                  style: GoogleFonts.manrope(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style: GoogleFonts.manrope(
                        color: AppTheme.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                // Village field for village-wise ID generation
                TextFormField(
                  controller: _villageCtrl,
                  decoration: InputDecoration(
                    labelText: 'Village Name *',
                    hintText: 'e.g. Tuibong',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  style: GoogleFonts.manrope(fontSize: 14),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Village Name is required'
                      : null,
                ),
                const SizedBox(height: 16),
                // HH_ID field — numeric only with village-wise auto-generator
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _hhIdCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          labelText: 'HH_ID *',
                          hintText: 'e.g. 0001',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        style: GoogleFonts.manrope(fontSize: 14),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'HH_ID is required';
                          }
                          if (v.trim().contains(RegExp(r'[^0-9]'))) {
                            return 'HH_ID must contain digits only';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: _isGeneratingId ? null : _autoGenerateVillageHhId,
                        icon: _isGeneratingId
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.auto_awesome, size: 16),
                        label: Text(
                          'Auto-ID',
                          style: GoogleFonts.manrope(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Assign to Cluster dropdown
                DropdownButtonFormField<String>(
                  initialValue: _selectedClusterId,
                  decoration: InputDecoration(
                    labelText: 'Assign to Cluster *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: widget.clusters
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c['id'] as String,
                          child: Text(
                            c['cluster_name'] as String,
                            style: GoogleFonts.manrope(fontSize: 14),
                          ),
                        ),
                      )
                      .toList(),
                  // Locked for Cluster Head — they cannot change the cluster.
                  onChanged: widget.lockedClusterId != null
                      ? null
                      : (v) => setState(() => _selectedClusterId = v),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Cluster is required' : null,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.pop(context),
                      child: Text('Cancel', style: GoogleFonts.manrope()),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Create Household',
                              style: GoogleFonts.manrope(),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
