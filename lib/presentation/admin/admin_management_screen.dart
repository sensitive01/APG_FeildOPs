import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state_widget.dart';
import './admin_shell.dart';
import './widgets/admin_confirm_dialog.dart';
import './widgets/admin_create_user_dialog.dart';
import './widgets/admin_data_table.dart';

/// Combined management screen for Clusters, Cluster Heads, and Field Agents.
/// Tab index: 0=Clusters, 1=Cluster Heads, 2=Field Agents
class AdminManagementScreen extends StatefulWidget {
  final int initialTab;
  const AdminManagementScreen({super.key, this.initialTab = 0});

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> _clusters = [];
  List<Map<String, dynamic>> _clusterHeads = [];
  List<Map<String, dynamic>> _fieldAgents = [];
  Map<String, List<String>> _villagesByClusterId = {};
  Map<String, List<String>> _villagesByAgentId = {};

  final _searchController = TextEditingController();
  String _searchQuery = '';

  // Shell nav index: Clusters=1, ClusterHeads=2, FieldAgents=3
  int get _shellIndex => widget.initialTab + 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _tabController.addListener(() => setState(() {}));
    _loadAll();
  }

  @override
  void didUpdateWidget(covariant AdminManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab &&
        _tabController.index != widget.initialTab) {
      _tabController.animateTo(widget.initialTab);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final client = SupabaseService.instance.client;
      final results = await Future.wait([
        client
            .from('clusters')
            .select(
              '*, cluster_heads(user_id, is_active, user_profiles!cluster_heads_user_id_fkey(full_name))',
            )
            .order('cluster_name'),
        client
            .from('user_profiles')
            .select(
              '*, cluster_heads!cluster_heads_user_id_fkey(cluster_id, is_active, clusters(cluster_name))',
            )
            .eq('role', 'CLUSTER_HEAD')
            .order('full_name'),
        client
            .from('user_profiles')
            .select(
              '*, field_agent_cluster_assignments!field_agent_cluster_assignments_agent_id_fkey(cluster_id, is_active, clusters(cluster_name))',
            )
            .eq('role', 'FIELD_AGENT')
            .order('full_name'),
        _fetchAllHouseholdVillages(client),
      ]);
      final clusterVillageVariants = <String, Map<String, Set<String>>>{};
      final agentVillageVariants = <String, Map<String, Set<String>>>{};
      for (final row in results[3]) {
        final hh = row as Map;
        final rawVillage = (hh['village'] as String?)?.trim() ?? '';
        if (rawVillage.isEmpty) continue;
        final normKey =
            rawVillage.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
        final cid = hh['cluster_id'] as String?;
        if (cid != null && cid.isNotEmpty) {
          clusterVillageVariants
              .putIfAbsent(cid, () => <String, Set<String>>{})
              .putIfAbsent(normKey, () => <String>{})
              .add(rawVillage);
        }
        final aid = hh['assigned_agent_id'] as String?;
        if (aid != null && aid.isNotEmpty) {
          agentVillageVariants
              .putIfAbsent(aid, () => <String, Set<String>>{})
              .putIfAbsent(normKey, () => <String>{})
              .add(rawVillage);
        }
      }
      if (mounted) {
        setState(() {
          _clusters = List<Map<String, dynamic>>.from(results[0]);
          _clusterHeads = List<Map<String, dynamic>>.from(results[1]);
          _fieldAgents = List<Map<String, dynamic>>.from(results[2]);
          _villagesByClusterId = {
            for (final e in clusterVillageVariants.entries)
              e.key: _dedupedSortedVillages(e.value),
          };
          _villagesByAgentId = {
            for (final e in agentVillageVariants.entries)
              e.key: _dedupedSortedVillages(e.value),
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load data: $e';
          _isLoading = false;
        });
      }
    }
  }

  List<String> _dedupedSortedVillages(Map<String, Set<String>> byKey) {
    final result = <String>[];
    for (final variants in byKey.values) {
      String? mixed;
      for (final v in variants) {
        if (v != v.toUpperCase() && v != v.toLowerCase()) {
          mixed = v;
          break;
        }
      }
      if (mixed != null) {
        result.add(mixed.replaceAll(RegExp(r'\s+'), ' '));
      } else {
        final first = variants.first.replaceAll(RegExp(r'\s+'), ' ');
        result.add(
          first
              .split(' ')
              .map(
                (w) => w.isEmpty
                    ? ''
                    : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
              )
              .join(' '),
        );
      }
    }
    result.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return result;
  }

  Future<List<dynamic>> _fetchAllHouseholdVillages(dynamic client) async {
    const batchSize = 1000;
    final all = <dynamic>[];
    int from = 0;
    while (true) {
      final batch = await client
          .from('households')
          .select('cluster_id, assigned_agent_id, village')
          .order('id')
          .range(from, from + batchSize - 1);
      final list = batch as List;
      all.addAll(list);
      if (list.length < batchSize) break;
      from += batchSize;
    }
    return all;
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      selectedIndex: _shellIndex,
      child: Column(
        children: [
          _buildTopBar(),
          _buildTabBar(),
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
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildClustersTab(),
                      _buildClusterHeadsTab(),
                      _buildFieldAgentsTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final titles = ['Clusters', 'Cluster Heads', 'Field Agents'];
    final subtitles = [
      'Manage organisational clusters',
      'Manage cluster head assignments',
      'Manage field agent accounts',
    ];
    final idx = _tabController.index;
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
                            titles[idx],
                            style: GoogleFonts.manrope(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            subtitles[idx],
                            style: GoogleFonts.manrope(
                              fontSize: 11,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _showCreateDialog(idx),
                      icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primary),
                      tooltip: 'Create ${['Cluster', 'Cluster Head', 'Field Agent'][idx]}',
                    ),
                    IconButton(
                      onPressed: _loadAll,
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: 'Refresh',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search ${titles[idx]}...',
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
                      titles[idx],
                      style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitles[idx],
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) =>
                        setState(() => _searchQuery = v.toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search...',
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
                FilledButton.icon(
                  onPressed: () => _showCreateDialog(idx),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    'Create ${['Cluster', 'Cluster Head', 'Field Agent'][idx]}',
                    style: GoogleFonts.manrope(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _loadAll,
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: 'Refresh',
                ),
              ],
            ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppTheme.surfaceLight,
      child: TabBar(
        controller: _tabController,
        labelStyle: GoogleFonts.manrope(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.manrope(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        labelColor: AppTheme.primary,
        unselectedLabelColor: const Color(0xFF6B7280),
        indicatorColor: AppTheme.primary,
        tabs: const [
          Tab(text: 'Clusters'),
          Tab(text: 'Cluster Heads'),
          Tab(text: 'Field Agents'),
        ],
      ),
    );
  }

  // ─── CLUSTERS TAB ────────────────────────────────────────────────────────

  Widget _buildClustersTab() {
    final filtered = _clusters.where((c) {
      if (_searchQuery.isEmpty) return true;
      return (c['cluster_name'] as String? ?? '').toLowerCase().contains(
            _searchQuery,
          ) ||
          (c['cluster_code'] as String? ?? '').toLowerCase().contains(
            _searchQuery,
          );
    }).toList();

    if (filtered.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.device_hub_rounded,
        title: 'No clusters found',
        subtitle: 'No clusters match your search criteria.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: AdminDataTable(
          columns: const [
            'S.No',
            'Code',
            'Name',
            'District',
            'State',
            'Village',
            'Cluster Head',
            'Status',
            'Actions',
          ],
          rows: List.generate(filtered.length, (index) {
            final c = filtered[index];
            final heads = c['cluster_heads'] as List?;
            final activeHead = heads?.firstWhere(
              (h) => h['is_active'] == true,
              orElse: () => null,
            );
            final headName =
                activeHead?['user_profiles']?['full_name'] as String? ?? '—';
            final villages = _buildVillageCell(_villagesByClusterId[c['id']]);
            return [
              '${index + 1}',
              c['cluster_code'] ?? '—',
              c['cluster_name'] ?? '—',
              c['district'] ?? '—',
              c['state'] ?? '—',
              villages,
              headName,
              c['is_active'] == true ? 'Active' : 'Inactive',
              _buildActionButtons(
                onAddAgent: () => _showCreateFieldAgentForClusterDialog(c),
                onEdit: () => _showEditClusterDialog(c),
                onToggle: () => _toggleClusterStatus(c),
                onDelete: () => _deleteCluster(c),
                isActive: c['is_active'] == true,
              ),
            ];
          }),
        ),
      ),
    );
  }

  // ─── CLUSTER HEADS TAB ───────────────────────────────────────────────────

  Widget _buildClusterHeadsTab() {
    final filtered = _clusterHeads.where((ch) {
      if (_searchQuery.isEmpty) return true;
      final name = (ch['full_name'] as String? ?? '').toLowerCase();
      final email = (ch['email'] as String? ?? '').toLowerCase();
      return name.contains(_searchQuery) || email.contains(_searchQuery);
    }).toList();

    if (filtered.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.person_off_rounded,
        title: 'No cluster heads found',
        subtitle: 'No cluster heads match your search criteria.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: AdminDataTable(
          columns: const [
            'S.No',
            'Name',
            'Email',
            'Cluster',
            'Village',
            'Status',
            'Actions',
          ],
          rows: List.generate(filtered.length, (index) {
            final ch = filtered[index];
            final assignments = ch['cluster_heads'] as List?;
            final activeAssign = assignments?.firstWhere(
              (a) => a['is_active'] == true,
              orElse: () => null,
            );
            final clusterId = activeAssign?['cluster_id'] as String?;
            final clusterName =
                activeAssign?['clusters']?['cluster_name'] as String? ?? '—';
            final villages = _buildVillageCell(
              clusterId != null ? _villagesByClusterId[clusterId] : null,
            );
            return [
              '${index + 1}',
              ch['full_name'] ?? '—',
              ch['email'] ?? '—',
              clusterName,
              villages,
              ch['is_active'] == true ? 'Active' : 'Inactive',
              _buildActionButtons(
                onEdit: () => _showEditClusterHeadDialog(ch),
                onToggle: () => _toggleUserStatus(
                  ch['id'] as String?,
                  ch['is_active'] == true,
                ),
                onDelete: () => _deleteUser(ch, roleLabel: 'Cluster Head'),
                isActive: ch['is_active'] == true,
              ),
            ];
          }),
        ),
      ),
    );
  }

  // ─── FIELD AGENTS TAB ────────────────────────────────────────────────────

  Widget _buildFieldAgentsTab() {
    final filtered = _fieldAgents.where((fa) {
      if (_searchQuery.isEmpty) return true;
      return (fa['full_name'] as String? ?? '').toLowerCase().contains(
            _searchQuery,
          ) ||
          (fa['email'] as String? ?? '').toLowerCase().contains(_searchQuery);
    }).toList();

    if (filtered.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.person_search_rounded,
        title: 'No field agents found',
        subtitle: 'No field agents match your search criteria.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: AdminDataTable(
          columns: const [
            'S.No',
            'Name',
            'Email',
            'Username',
            'Cluster',
            'Village',
            'Status',
            'Actions',
          ],
          rows: List.generate(filtered.length, (index) {
            final fa = filtered[index];
            final assignments = fa['field_agent_cluster_assignments'] as List?;
            final activeAssign = assignments?.firstWhere(
              (a) => a['is_active'] == true,
              orElse: () => null,
            );
            final clusterId = activeAssign?['cluster_id'] as String?;
            final clusterName =
                activeAssign?['clusters']?['cluster_name'] as String? ?? '—';
            final agentVillages = _villagesByAgentId[fa['id']];
            final villages = _buildVillageCell(
              (agentVillages != null && agentVillages.isNotEmpty)
                  ? agentVillages
                  : (clusterId != null ? _villagesByClusterId[clusterId] : null),
            );
            return [
              '${index + 1}',
              fa['full_name'] ?? '—',
              fa['email'] ?? '—',
              fa['username'] ?? '—',
              clusterName,
              villages,
              fa['is_active'] == true ? 'Active' : 'Inactive',
              _buildActionButtons(
                onEdit: () => _showEditFieldAgentDialog(fa),
                onToggle: () => _toggleUserStatus(
                  fa['id'] as String?,
                  fa['is_active'] == true,
                ),
                onDelete: () => _deleteUser(fa, roleLabel: 'Field Agent'),
                isActive: fa['is_active'] == true,
              ),
            ];
          }),
        ),
      ),
    );
  }

  dynamic _buildVillageCell(List<String>? villages) {
    if (villages == null || villages.isEmpty) return '—';
    if (villages.length == 1) return villages.first;
    return PopupMenuButton<String>(
      tooltip: 'View all ${villages.length} villages',
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      itemBuilder: (_) => List.generate(
        villages.length,
        (i) => PopupMenuItem<String>(
          value: villages[i],
          height: 36,
          child: Text(
            '${i + 1}. ${villages[i]}',
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1F2937),
            ),
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariantLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${villages.first} (+${villages.length - 1})',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: Color(0xFF6B7280),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons({
    VoidCallback? onAddAgent,
    required VoidCallback onEdit,
    required VoidCallback onToggle,
    VoidCallback? onDelete,
    required bool isActive,
  }) {
    return PopupMenuButton<String>(
      tooltip: 'Actions',
      icon: const Icon(
        Icons.more_vert_rounded,
        size: 18,
        color: Color(0xFF4B5563),
      ),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onSelected: (value) {
        switch (value) {
          case 'add_agent':
            onAddAgent?.call();
            break;
          case 'edit':
            onEdit();
            break;
          case 'toggle':
            onToggle();
            break;
          case 'delete':
            onDelete?.call();
            break;
        }
      },
      itemBuilder: (_) => [
        if (onAddAgent != null)
          PopupMenuItem<String>(
            value: 'add_agent',
            child: Row(
              children: [
                const Icon(
                  Icons.person_add_alt_1_rounded,
                  size: 16,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Add Field Agent (SAU)',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'edit',
          child: Row(
            children: [
              const Icon(
                Icons.edit_rounded,
                size: 16,
                color: Color(0xFF374151),
              ),
              const SizedBox(width: 10),
              Text(
                'Edit',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'toggle',
          child: Row(
            children: [
              Icon(
                isActive ? Icons.block_rounded : Icons.check_circle_rounded,
                size: 16,
                color: isActive ? AppTheme.error : AppTheme.success,
              ),
              const SizedBox(width: 10),
              Text(
                isActive ? 'Deactivate' : 'Activate',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: isActive ? AppTheme.error : AppTheme.success,
                ),
              ),
            ],
          ),
        ),
        if (onDelete != null)
          PopupMenuItem<String>(
            value: 'delete',
            child: Row(
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: AppTheme.error,
                ),
                const SizedBox(width: 10),
                Text(
                  'Delete',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.error,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ─── DIALOGS ─────────────────────────────────────────────────────────────

  void _showCreateDialog(int tabIndex) {
    final types = ['cluster', 'cluster_head', 'field_agent'];
    showDialog(
      context: context,
      builder: (_) => AdminCreateUserDialog(
        type: types[tabIndex],
        clusters: _clusters,
        onCreated: _loadAll,
      ),
    );
  }

  void _showCreateFieldAgentForClusterDialog(Map<String, dynamic> cluster) {
    showDialog(
      context: context,
      builder: (_) => AdminCreateUserDialog(
        type: 'field_agent',
        clusters: _clusters,
        initialClusterId: cluster['id'] as String?,
        onCreated: _loadAll,
      ),
    );
  }

  void _showEditClusterDialog(Map<String, dynamic> cluster) {
    showDialog(
      context: context,
      builder: (_) => AdminCreateUserDialog(
        type: 'cluster',
        clusters: _clusters,
        existingData: cluster,
        onCreated: _loadAll,
      ),
    );
  }

  void _showEditClusterHeadDialog(Map<String, dynamic> ch) {
    showDialog(
      context: context,
      builder: (_) => AdminCreateUserDialog(
        type: 'cluster_head',
        clusters: _clusters,
        existingData: ch,
        onCreated: _loadAll,
      ),
    );
  }

  void _showEditFieldAgentDialog(Map<String, dynamic> fa) {
    showDialog(
      context: context,
      builder: (_) => AdminCreateUserDialog(
        type: 'field_agent',
        clusters: _clusters,
        existingData: fa,
        onCreated: _loadAll,
      ),
    );
  }

  Future<void> _toggleClusterStatus(Map<String, dynamic> cluster) async {
    final isActive = cluster['is_active'] == true;
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: isActive ? 'Deactivate Cluster' : 'Activate Cluster',
      message:
          'Are you sure you want to ${isActive ? 'deactivate' : 'activate'} "${cluster['cluster_name']}"?',
    );
    if (confirmed != true) return;
    try {
      await SupabaseService.instance.client
          .from('clusters')
          .update({'is_active': !isActive})
          .eq('id', cluster['id'] as String);
      if (mounted) _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }

  Future<void> _deleteCluster(Map<String, dynamic> cluster) async {
    final clusterId = cluster['id'] as String?;
    if (clusterId == null) return;
    final name = cluster['cluster_name'] as String? ?? 'this cluster';
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Delete Cluster',
      message:
          'Are you sure you want to permanently delete "$name"? Linked households and user accounts will be preserved (unlinked from this cluster).',
      confirmLabel: 'Delete',
      isDangerous: true,
    );
    if (confirmed != true) return;
    try {
      await SupabaseService.instance.client.rpc(
        'admin_delete_cluster',
        params: {'p_cluster_id': clusterId},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted "$name" successfully.')),
        );
        _loadAll();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
      }
    }
  }

  Future<void> _deleteUser(
    Map<String, dynamic> user, {
    required String roleLabel,
  }) async {
    final userId = user['id'] as String?;
    if (userId == null) return;
    final name = user['full_name'] as String? ?? 'this $roleLabel';
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: 'Delete $roleLabel',
      message:
          'Are you sure you want to permanently delete "$name"? Their login and assignments will be removed, while submitted surveys are preserved.',
      confirmLabel: 'Delete',
      isDangerous: true,
    );
    if (confirmed != true) return;
    try {
      await SupabaseService.instance.client.rpc(
        'admin_delete_user',
        params: {'p_user_id': userId},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted "$name" successfully.')),
        );
        _loadAll();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
      }
    }
  }

  Future<void> _toggleUserStatus(String? userId, bool isActive) async {
    if (userId == null) return;
    final confirmed = await AdminConfirmDialog.show(
      context,
      title: isActive ? 'Deactivate User' : 'Activate User',
      message:
          'Are you sure you want to ${isActive ? 'deactivate' : 'activate'} this user?',
    );
    if (confirmed != true) return;
    try {
      await SupabaseService.instance.client
          .from('user_profiles')
          .update({'is_active': !isActive})
          .eq('id', userId);
      _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}
