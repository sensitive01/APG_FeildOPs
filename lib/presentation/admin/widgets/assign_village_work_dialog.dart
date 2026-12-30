import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';

/// Dialog for assigning all households in a selected village to a Field Agent (SAU).
/// Usable from both Admin Portal (any cluster) and Cluster Head Portal (locked cluster).
class AssignVillageWorkDialog extends StatefulWidget {
  final List<Map<String, dynamic>> clusters;
  final String? lockedClusterId;
  final VoidCallback onAssigned;

  const AssignVillageWorkDialog({
    super.key,
    required this.clusters,
    this.lockedClusterId,
    required this.onAssigned,
  });

  @override
  State<AssignVillageWorkDialog> createState() =>
      _AssignVillageWorkDialogState();
}

class _AssignVillageWorkDialogState extends State<AssignVillageWorkDialog> {
  String? _selectedClusterId;
  String? _selectedVillage;
  String? _selectedAgentId;
  bool _replaceExistingWork = true;

  bool _loadingOptions = false;
  bool _submitting = false;
  String? _error;

  // display village name -> household count
  Map<String, int> _villageCounts = {};
  // display village name -> raw DB village strings (e.g. 'Baghar' -> ['BAGHAR', 'Baghar'])
  Map<String, List<String>> _rawVillagesByDisplay = {};
  List<Map<String, dynamic>> _agents = [];

  @override
  void initState() {
    super.initState();
    _selectedClusterId =
        widget.lockedClusterId ??
        (widget.clusters.isNotEmpty
            ? widget.clusters.first['id'] as String?
            : null);
    if (_selectedClusterId != null) {
      _loadClusterDetails(_selectedClusterId!);
    }
  }

  Future<void> _loadClusterDetails(String clusterId) async {
    setState(() {
      _loadingOptions = true;
      _error = null;
      _selectedVillage = null;
      _selectedAgentId = null;
      _villageCounts = {};
      _rawVillagesByDisplay = {};
      _agents = [];
    });
    try {
      final client = SupabaseService.instance.client;
      final results = await Future.wait([
        _fetchAllClusterVillages(client, clusterId),
        client
            .from('field_agent_cluster_assignments')
            .select(
              'agent_id, user_profiles!agent_id(id, full_name, email, is_active)',
            )
            .eq('cluster_id', clusterId)
            .eq('is_active', true),
      ]);

      final countsByKey = <String, int>{};
      final rawVariantsByKey = <String, Set<String>>{};
      for (final row in results[0]) {
        final raw = (row['village'] as String?) ?? '';
        final trimmed = raw.trim();
        if (trimmed.isEmpty) continue;
        final key = trimmed.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
        countsByKey[key] = (countsByKey[key] ?? 0) + 1;
        rawVariantsByKey.putIfAbsent(key, () => <String>{}).add(raw);
      }

      final displayEntries = <MapEntry<String, int>>[];
      final rawByDisplay = <String, List<String>>{};
      for (final key in countsByKey.keys) {
        final variants = rawVariantsByKey[key]!;
        final display = _pickDisplayVillageName(variants);
        displayEntries.add(MapEntry(display, countsByKey[key]!));
        rawByDisplay[display] = variants.toList();
      }
      displayEntries.sort(
        (a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()),
      );
      final sortedCounts = {
        for (final e in displayEntries) e.key: e.value,
      };

      var agents = (results[1] as List)
          .map((a) => (a as Map)['user_profiles'] as Map<String, dynamic>?)
          .where((u) => u != null && (u['is_active'] as bool? ?? true))
          .cast<Map<String, dynamic>>()
          .toList();

      // In Admin mode, if no agents are linked to this cluster yet, list all active Field Agents.
      if (agents.isEmpty && widget.lockedClusterId == null) {
        final allAgents = await client
            .from('user_profiles')
            .select('id, full_name, email, is_active')
            .eq('role', 'FIELD_AGENT')
            .eq('is_active', true)
            .order('full_name');
        agents = List<Map<String, dynamic>>.from(allAgents as List);
      } else {
        agents.sort(
          (a, b) => ((a['full_name'] as String?) ?? '').compareTo(
            (b['full_name'] as String?) ?? '',
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _villageCounts = sortedCounts;
        _rawVillagesByDisplay = rawByDisplay;
        _agents = agents;
        _loadingOptions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load villages & agents: $e';
        _loadingOptions = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAllClusterVillages(
    dynamic client,
    String clusterId,
  ) async {
    const batchSize = 1000;
    final all = <Map<String, dynamic>>[];
    int from = 0;
    while (true) {
      final batch = await client
          .from('households')
          .select('village')
          .eq('cluster_id', clusterId)
          .order('id')
          .range(from, from + batchSize - 1);
      final list = List<Map<String, dynamic>>.from(batch as List);
      all.addAll(list);
      if (list.length < batchSize) break;
      from += batchSize;
    }
    return all;
  }

  String _pickDisplayVillageName(Set<String> variants) {
    final trimmed = variants.map((v) => v.trim()).where((v) => v.isNotEmpty);
    for (final v in trimmed) {
      final hasLower = v != v.toUpperCase();
      final hasUpper = v != v.toLowerCase();
      if (hasLower && hasUpper) return v;
    }
    final first = trimmed.first.replaceAll(RegExp(r'\s+'), ' ');
    return first
        .split(' ')
        .map(
          (w) => w.isEmpty
              ? ''
              : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  static const String _kUnassignSentinel = '__UNASSIGN__';

  Future<void> _assignVillage() async {
    if (_selectedClusterId == null ||
        _selectedVillage == null ||
        _selectedAgentId == null) {
      setState(() => _error = 'Please select Cluster, Village, and Field Agent.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final client = SupabaseService.instance.client;
      final clusterId = _selectedClusterId!;
      final village = _selectedVillage!;
      final agentId = _selectedAgentId!;
      final isUnassign = agentId == _kUnassignSentinel;
      final rawVariants = _rawVillagesByDisplay[village] ?? [village];

      // 1. Fetch all household IDs in the target village (all case variants)
      final hhRows = await client
          .from('households')
          .select('id')
          .eq('cluster_id', clusterId)
          .inFilter('village', rawVariants);
      final householdIds = (hhRows as List)
          .map((r) => (r as Map)['id'] as String)
          .toList();

      if (householdIds.isEmpty) {
        setState(() {
          _error = 'No households found in "$village".';
          _submitting = false;
        });
        return;
      }

      const chunkSize = 100;
      if (isUnassign) {
        // Unassign all households in the selected village (batched)
        for (var i = 0; i < householdIds.length; i += chunkSize) {
          final chunk = householdIds.sublist(
            i,
            (i + chunkSize) > householdIds.length
                ? householdIds.length
                : i + chunkSize,
          );

          await client
              .from('households')
              .update({'assigned_agent_id': null})
              .inFilter('id', chunk);

          await client
              .from('household_agent_assignments')
              .update({'is_active': false})
              .inFilter('household_id', chunk)
              .eq('is_active', true);
        }
      } else {
        // 2. If replacing previous assignments, clear other households assigned to this agent
        if (_replaceExistingWork) {
          await client
              .from('household_agent_assignments')
              .update({'is_active': false})
              .eq('agent_id', agentId)
              .eq('is_active', true);

          await client
              .from('households')
              .update({'assigned_agent_id': null})
              .eq('assigned_agent_id', agentId);
        }

        // 3. Assign all households in the selected village to this agent (batched)
        for (var i = 0; i < householdIds.length; i += chunkSize) {
          final chunk = householdIds.sublist(
            i,
            (i + chunkSize) > householdIds.length
                ? householdIds.length
                : i + chunkSize,
          );

          await client
              .from('households')
              .update({'assigned_agent_id': agentId})
              .inFilter('id', chunk);

          await client
              .from('household_agent_assignments')
              .update({'is_active': false})
              .inFilter('household_id', chunk)
              .eq('is_active', true);

          await client
              .from('household_agent_assignments')
              .insert(
                chunk
                    .map(
                      (hid) => {
                        'household_id': hid,
                        'agent_id': agentId,
                        'is_active': true,
                      },
                    )
                    .toList(),
              );
        }

        // 4. Ensure the agent is linked to the cluster in field_agent_cluster_assignments
        final existingClusterLink = await client
            .from('field_agent_cluster_assignments')
            .select('id')
            .eq('agent_id', agentId)
            .eq('cluster_id', clusterId)
            .eq('is_active', true)
            .maybeSingle();
        if (existingClusterLink == null) {
          await client.from('field_agent_cluster_assignments').insert({
            'agent_id': agentId,
            'cluster_id': clusterId,
            'is_active': true,
          });
        }
      }

      if (!mounted) return;
      Navigator.pop(context);
      widget.onAssigned();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Assigned ${householdIds.length} households in "$village" successfully.',
          ),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to assign village: $e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeClusters = widget.clusters
        .where((c) => c['is_active'] != false)
        .toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 480,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Assign Village Work',
                style: GoogleFonts.manrope(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Assign all households in a village to a Field Agent (SAU).',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _error!,
                    style: GoogleFonts.manrope(
                      color: AppTheme.error,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<String>(
                initialValue: _selectedClusterId,
                decoration: InputDecoration(
                  labelText: 'Cluster',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: activeClusters
                    .map(
                      (c) => DropdownMenuItem<String>(
                        value: c['id'] as String,
                        child: Text(
                          c['cluster_name'] as String? ?? 'Cluster',
                          style: GoogleFonts.manrope(fontSize: 14),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: widget.lockedClusterId != null || _submitting
                    ? null
                    : (val) {
                        if (val == null) return;
                        setState(() => _selectedClusterId = val);
                        _loadClusterDetails(val);
                      },
              ),
              const SizedBox(height: 12),
              if (_loadingOptions)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: _selectedVillage,
                  decoration: InputDecoration(
                    labelText: 'Village',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _villageCounts.entries
                      .map(
                        (e) => DropdownMenuItem<String>(
                          value: e.key,
                          child: Text(
                            '${e.key} (${e.value} households)',
                            style: GoogleFonts.manrope(fontSize: 14),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _submitting
                      ? null
                      : (val) => setState(() => _selectedVillage = val),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedAgentId,
                  decoration: InputDecoration(
                    labelText: 'Field Agent (SAU)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    DropdownMenuItem<String>(
                      value: _kUnassignSentinel,
                      child: Text(
                        'Unassigned — Clear all agents from this village',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.error,
                        ),
                      ),
                    ),
                    ..._agents.map(
                      (a) => DropdownMenuItem<String>(
                        value: a['id'] as String,
                        child: Text(
                          (a['full_name'] as String?) ??
                              (a['email'] as String?) ??
                              'Field Agent',
                          style: GoogleFonts.manrope(fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                  onChanged: _submitting
                      ? null
                      : (val) => setState(() => _selectedAgentId = val),
                ),
                const SizedBox(height: 12),
                if (_selectedAgentId == _kUnassignSentinel)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Removes Field Agent assignments for all households in this village.',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: AppTheme.error,
                      ),
                    ),
                  )
                else
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _replaceExistingWork,
                    onChanged: _submitting
                        ? null
                        : (v) => setState(() => _replaceExistingWork = v),
                    title: Text(
                      'Only show this village to the agent',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Clears any previous village assignments for this agent.',
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _submitting ? null : () => Navigator.pop(context),
                    child: Text('Cancel', style: GoogleFonts.manrope()),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    style: _selectedAgentId == _kUnassignSentinel
                        ? FilledButton.styleFrom(
                            backgroundColor: AppTheme.error,
                          )
                        : null,
                    onPressed: _submitting || _loadingOptions
                        ? null
                        : _assignVillage,
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _selectedAgentId == _kUnassignSentinel
                                ? 'Unassign Village'
                                : 'Assign Village',
                            style: GoogleFonts.manrope(),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
