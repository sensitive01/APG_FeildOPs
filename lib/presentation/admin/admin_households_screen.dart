import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state_widget.dart';
import './admin_shell.dart';
import './widgets/admin_data_table.dart';
import './widgets/assign_village_work_dialog.dart';
import './widgets/create_household_dialog.dart';
import './widgets/household_detail_panel.dart';

class AdminHouseholdsScreen extends StatefulWidget {
  const AdminHouseholdsScreen({super.key});

  @override
  State<AdminHouseholdsScreen> createState() => _AdminHouseholdsScreenState();
}

class _AdminHouseholdsScreenState extends State<AdminHouseholdsScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _households = [];
  List<Map<String, dynamic>> _clusters = [];
  List<Map<String, dynamic>> _fieldAgents = [];
  Map<String, dynamic>? _selectedHousehold;

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _filterCluster = 'All';
  String _filterVillage = 'All';
  String _filterAgent = 'All';

  int _currentPage = 0;
  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final client = SupabaseService.instance.client;
      Future<List<Map<String, dynamic>>> fetchAllHouseholds() async {
        const batchSize = 1000;
        final all = <Map<String, dynamic>>[];
        var offset = 0;
        while (true) {
          final batch = await client
              .from('households')
              .select(
                '*, user_profiles!assigned_agent_id(full_name), household_members(id)',
              )
              .order('hh_id')
              .range(offset, offset + batchSize - 1);
          final list = List<Map<String, dynamic>>.from(batch as List);
          all.addAll(list);
          if (list.length < batchSize) break;
          offset += batchSize;
        }
        return all;
      }

      final results = await Future.wait([
        fetchAllHouseholds(),
        client
            .from('clusters')
            .select('id, cluster_name, cluster_code, district, state')
            .eq('is_active', true)
            .order('cluster_name'),
        client
            .from('user_profiles')
            .select('id, full_name')
            .eq('role', 'FIELD_AGENT')
            .order('full_name'),
      ]);
      if (mounted) {
        setState(() {
          _households = results[0];
          _clusters = List<Map<String, dynamic>>.from(results[1]);
          _fieldAgents = List<Map<String, dynamic>>.from(results[2]);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load households: $e';
          _isLoading = false;
        });
      }
    }
  }

  String get _effectiveClusterFilter =>
      _clusters.any((c) => c['id'] == _filterCluster) ? _filterCluster : 'All';

  List<String> get _availableVillages {
    final clusterFilter = _effectiveClusterFilter;
    final byKey = <String, Set<String>>{};
    for (final h in _households) {
      if (clusterFilter != 'All' && h['cluster_id'] != clusterFilter) continue;
      final raw = (h['village'] as String?)?.trim() ?? '';
      if (raw.isEmpty) continue;
      final key = raw.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      byKey.putIfAbsent(key, () => <String>{}).add(raw);
    }
    final result = byKey.values.map((variants) {
      for (final v in variants) {
        if (v != v.toUpperCase() && v != v.toLowerCase()) {
          return v.replaceAll(RegExp(r'\s+'), ' ');
        }
      }
      final first = variants.first.replaceAll(RegExp(r'\s+'), ' ');
      return first
          .split(' ')
          .map(
            (w) => w.isEmpty
                ? ''
                : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
          )
          .join(' ');
    }).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return result;
  }

  String get _effectiveVillageFilter =>
      _availableVillages.contains(_filterVillage) ? _filterVillage : 'All';

  String get _effectiveAgentFilter =>
      _filterAgent == '__unassigned__' ||
          _fieldAgents.any((a) => a['id'] == _filterAgent)
      ? _filterAgent
      : 'All';

  List<Map<String, dynamic>> get _filtered {
    final clusterFilter = _effectiveClusterFilter;
    final villageFilter = _effectiveVillageFilter;
    final agentFilter = _effectiveAgentFilter;
    return _households.where((h) {
      if (clusterFilter != 'All') {
        if (h['cluster_id'] != clusterFilter) return false;
      }
      if (villageFilter != 'All') {
        final normVillage = (h['village'] as String? ?? '')
            .trim()
            .replaceAll(RegExp(r'\s+'), ' ')
            .toLowerCase();
        if (normVillage != villageFilter.toLowerCase()) return false;
      }
      if (agentFilter != 'All') {
        if (agentFilter == '__unassigned__') {
          if (h['assigned_agent_id'] != null) return false;
        } else if (h['assigned_agent_id'] != agentFilter) {
          return false;
        }
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final hhId = (h['hh_id'] as String? ?? '').toLowerCase();
        final name = (h['name'] as String? ?? '').toLowerCase();
        final respondent = (h['respondent_name'] as String? ?? '')
            .toLowerCase();
        final village = (h['village'] as String? ?? '').toLowerCase();
        final block = (h['block'] as String? ?? '').toLowerCase();
        if (!hhId.contains(q) &&
            !name.contains(q) &&
            !respondent.contains(q) &&
            !village.contains(q) &&
            !block.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  int get _safePage {
    final total = _filtered.length;
    if (total == 0) return 0;
    final totalPages = (total / _pageSize).ceil();
    return _currentPage.clamp(0, totalPages - 1);
  }

  List<Map<String, dynamic>> get _paginated {
    final f = _filtered;
    final start = _safePage * _pageSize;
    if (start >= f.length) return [];
    return f.sublist(start, (start + _pageSize).clamp(0, f.length));
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    return AdminShell(
      selectedIndex: 4,
      child: isMobile
          ? (_selectedHousehold != null
              ? HouseholdDetailPanel(
                  household: _selectedHousehold!,
                  fieldAgents: _fieldAgents,
                  onClose: () => setState(() => _selectedHousehold = null),
                  onUpdated: _loadData,
                )
              : _buildMainContent())
          : Row(
              children: [
                Expanded(child: _buildMainContent()),
                if (_selectedHousehold != null)
                  HouseholdDetailPanel(
                    household: _selectedHousehold!,
                    fieldAgents: _fieldAgents,
                    onClose: () => setState(() => _selectedHousehold = null),
                    onUpdated: _loadData,
                  ),
              ],
            ),
    );
  }

  Widget _buildMainContent() {
    return Column(
      children: [
        _buildTopBar(),
        _buildFilterBar(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                  child: Text(
                    _error!,
                    style: GoogleFonts.manrope(color: AppTheme.error),
                  ),
                )
              : _buildTable(),
        ),
        _buildPagination(),
      ],
    );
  }

  Widget _buildTopBar() {
    final isMobile = MediaQuery.of(context).size.width < 768;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 24,
        vertical: isMobile ? 12 : 16,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        border: Border(bottom: BorderSide(color: const Color(0xFFE2E8F0))),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Households',
                            style: GoogleFonts.manrope(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${_filtered.length} households',
                            style: GoogleFonts.manrope(
                              fontSize: 11,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _showAssignVillageDialog,
                      icon: const Icon(
                        Icons.location_city_rounded,
                        color: AppTheme.primary,
                      ),
                      tooltip: 'Assign Village Work',
                    ),
                    IconButton(
                      onPressed: _showCreateHouseholdDialog,
                      icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primary),
                      tooltip: 'Create Household',
                    ),
                    IconButton(
                      onPressed: _loadData,
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: 'Refresh',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() {
                    _searchQuery = v.toLowerCase();
                    _currentPage = 0;
                  }),
                  decoration: InputDecoration(
                    hintText: 'Search by HH_ID, name...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Households',
                      style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${_filtered.length} households',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: 260,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() {
                      _searchQuery = v.toLowerCase();
                      _currentPage = 0;
                    }),
                    decoration: InputDecoration(
                      hintText: 'Search by HH_ID, name...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _showAssignVillageDialog,
                  icon: const Icon(Icons.location_city_rounded, size: 18),
                  label: Text(
                    'Assign Village',
                    style: GoogleFonts.manrope(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _showCreateHouseholdDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    '+ Create Household',
                    style: GoogleFonts.manrope(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _loadData,
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: 'Refresh',
                ),
              ],
            ),
    );
  }

  void _showCreateHouseholdDialog() {
    showDialog(
      context: context,
      builder: (_) =>
          CreateHouseholdDialog(clusters: _clusters, onCreated: _loadData),
    );
  }

  void _showAssignVillageDialog() {
    showDialog(
      context: context,
      builder: (_) =>
          AssignVillageWorkDialog(clusters: _clusters, onAssigned: _loadData),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      color: AppTheme.surfaceVariantLight,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Text(
              'Filter by:',
              style: GoogleFonts.manrope(
                fontSize: 13,
                color: const Color(0xFF4A5568),
              ),
            ),
            const SizedBox(width: 12),
            _buildDropdown(
              'Cluster',
              [
                (value: 'All', label: 'All Clusters'),
                ..._clusters.map(
                  (c) => (
                    value: c['id'] as String,
                    label: (c['cluster_name'] as String?) ?? 'Cluster',
                  ),
                ),
              ],
              _effectiveClusterFilter,
              (v) => setState(() {
                _filterCluster = v ?? 'All';
                _filterVillage = 'All';
                _currentPage = 0;
              }),
            ),
            const SizedBox(width: 12),
            _buildDropdown(
              'Village',
              [
                (value: 'All', label: 'All Villages'),
                ..._availableVillages.map((v) => (value: v, label: v)),
              ],
              _effectiveVillageFilter,
              (v) => setState(() {
                _filterVillage = v ?? 'All';
                _currentPage = 0;
              }),
            ),
            const SizedBox(width: 12),
            _buildDropdown(
              'Field Agent',
              [
                (value: 'All', label: 'All Field Agents'),
                (value: '__unassigned__', label: 'Unassigned'),
                ..._fieldAgents.map(
                  (a) => (
                    value: a['id'] as String,
                    label: (a['full_name'] as String?) ?? 'Field Agent',
                  ),
                ),
              ],
              _effectiveAgentFilter,
              (v) => setState(() {
                _filterAgent = v ?? 'All';
                _currentPage = 0;
              }),
            ),
            if (_effectiveClusterFilter != 'All' ||
                _effectiveVillageFilter != 'All' ||
                _effectiveAgentFilter != 'All' ||
                _searchQuery.isNotEmpty) ...[
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: () => setState(() {
                  _filterCluster = 'All';
                  _filterVillage = 'All';
                  _filterAgent = 'All';
                  _searchController.clear();
                  _searchQuery = '';
                  _currentPage = 0;
                }),
                icon: const Icon(Icons.clear_rounded, size: 16),
                label: Text('Clear', style: GoogleFonts.manrope(fontSize: 12)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String hint,
    List<({String value, String label})> items,
    String value,
    ValueChanged<String?> onChanged,
  ) {
    final safeValue = items.any((i) => i.value == value) ? value : 'All';
    return DropdownButton<String>(
      value: safeValue,
      hint: Text(hint, style: GoogleFonts.manrope(fontSize: 13)),
      style: GoogleFonts.manrope(fontSize: 13, color: const Color(0xFF1A1A1A)),
      underline: const SizedBox(),
      items: items
          .map((i) => DropdownMenuItem(value: i.value, child: Text(i.label)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildTable() {
    final rows = _paginated;
    if (rows.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.home_work_outlined,
        title: 'No households found',
        subtitle: 'No households match your current search or filter criteria.',
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: AdminDataTable(
        columns: const [
          'S.No',
          'HH_ID',
          'Name',
          'Respondent',
          'Village',
          'Block',
          'District',
          'Members',
          'Field Agent',
          'Actions',
        ],
        rows: List.generate(rows.length, (index) {
          final h = rows[index];
          final agent = h['user_profiles'] as Map<String, dynamic>?;
          final members = h['household_members'] as List?;
          return [
            '${_safePage * _pageSize + index + 1}',
            h['hh_id'] ?? '—',
            h['name'] ?? '—',
            h['respondent_name'] ?? '—',
            h['village'] ?? '—',
            h['block'] ?? '—',
            h['district'] ?? '—',
            '${members?.length ?? 0}',
            agent?['full_name'] ?? 'Unassigned',
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => setState(() => _selectedHousehold = h),
                  icon: const Icon(Icons.visibility_rounded, size: 16),
                  tooltip: 'View Details',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                ),
              ],
            ),
          ];
        }),
        onRowTap: (i) => setState(() => _selectedHousehold = rows[i]),
      ),
    );
  }

  Widget _buildPagination() {
    final total = _filtered.length;
    final totalPages = (total / _pageSize).ceil();
    if (totalPages <= 1) return const SizedBox.shrink();
    final page = _safePage;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        border: Border(top: BorderSide(color: const Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: page > 0
                ? () => setState(() => _currentPage = page - 1)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            'Page ${page + 1} of $totalPages',
            style: GoogleFonts.manrope(fontSize: 13),
          ),
          IconButton(
            onPressed: page < totalPages - 1
                ? () => setState(() => _currentPage = page + 1)
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}
