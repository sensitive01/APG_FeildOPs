import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/utils/file_export_helper.dart';
import '../../core/utils/privacy_mask_utils.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import './admin_shell.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _reportData = {};

  String? _selectedState;
  String? _selectedDistrict;
  String? _selectedBlock;
  String? _selectedClusterId;
  String? _selectedVillage;
  String? _selectedRound;
  String? _selectedStatus;
  int? _periodDays;
  String _aggregationLevel = 'Project';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<List<dynamic>> _fetchAllRows(
    Future<List<dynamic>> Function(int from, int to) fetchBatch,
  ) async {
    const batchSize = 1000;
    final all = <dynamic>[];
    int from = 0;
    while (true) {
      final batch = await fetchBatch(from, from + batchSize - 1);
      all.addAll(batch);
      if (batch.length < batchSize) break;
      from += batchSize;
    }
    return all;
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final client = SupabaseService.instance.client;
      List<dynamic> surveyRows;
      try {
        surveyRows = await _fetchAllRows(
          (from, to) => client
              .from('surveys')
              .select(
                'id, status, household_id, survey_round, submitted_at, responses, households(village, district, state, cluster_id)',
              )
              .order('id')
              .range(from, to),
        );
      } catch (_) {
        surveyRows = await _fetchAllRows(
          (from, to) => client
              .from('surveys')
              .select(
                'id, status, household_id, submitted_at, responses, households(village, district, state, cluster_id)',
              )
              .order('id')
              .range(from, to),
        );
      }
      final results = await Future.wait([
        client.from('clusters').select('id, cluster_name, is_active'),
        client
            .from('user_profiles')
            .select('id, full_name, role, is_active')
            .inFilter('role', ['FIELD_AGENT', 'CLUSTER_HEAD']),
        _fetchAllRows(
          (from, to) => client
              .from('households')
              .select('id, village, district, state, cluster_id, assigned_agent_id')
              .order('id')
              .range(from, to),
        ),
      ]);
      if (mounted) {
        setState(() {
          _reportData = {
            'clusters': results[0],
            'users': results[1],
            'surveys': surveyRows,
            'households': results[2],
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load reports: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _exportMaskedCsv() async {
    try {
      final client = SupabaseService.instance.client;
      List<dynamic> rows;
      try {
        rows = await _fetchAllRows(
          (from, to) => client
              .from('surveys')
              .select(
                'id, household_id, survey_round, status, submitted_at, responses, households(state, cluster_id, village, district)',
              )
              .order('id')
              .range(from, to),
        );
      } catch (_) {
        rows = await _fetchAllRows(
          (from, to) => client
              .from('surveys')
              .select(
                'id, household_id, status, submitted_at, responses, households(state, cluster_id, village, district)',
              )
              .order('id')
              .range(from, to),
        );
      }
      final allSurveys = rows.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final surveys = _filterSurveys(allSurveys);
      final csv = PrivacyMaskUtils.buildMaskedSurveysCsv(surveys);
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Masked Survey CSV Export'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${surveys.length} survey record(s) prepared. Aadhaar numbers are masked (XXXX-XXXX-1234).',
                  style: GoogleFonts.manrope(fontSize: 12, color: Colors.green.shade700, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 220,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      csv,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final res = await saveExportedFile(
                  'apg_masked_surveys_${DateTime.now().millisecondsSinceEpoch}.csv',
                  csv,
                );
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  messenger.showSnackBar(SnackBar(content: Text(res)));
                }
              },
              icon: const Icon(Icons.download_rounded, size: 16),
              label: const Text('Save .csv'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: csv));
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Masked CSV copied to clipboard')),
                  );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy CSV'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      selectedIndex: 9,
      child: Column(
        children: [
          _buildTopBar(),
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
                : _buildContent(),
          ),
        ],
      ),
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reports & Analytics',
                  style: GoogleFonts.manrope(
                    fontSize: isMobile ? 18 : 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'System-wide performance metrics',
                  style: GoogleFonts.manrope(
                    fontSize: isMobile ? 11 : 13,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            enabled: !_isLoading,
            onSelected: (fmt) {
              if (fmt == 'csv') {
                _exportMaskedCsv();
              } else if (fmt == 'excel') {
                _exportMaskedExcelOrHtml(isExcel: true);
              } else if (fmt == 'html') {
                _exportMaskedExcelOrHtml(isExcel: false);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'csv', child: Text('Masked CSV (.csv)')),
              PopupMenuItem(value: 'excel', child: Text('Excel Sheet (.xls XML)')),
              PopupMenuItem(value: 'html', child: Text('Printable PDF Report (.html)')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFCBD5E1)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.download_rounded, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    isMobile ? 'Export' : 'Export Report',
                    style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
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

  Widget _buildContent() {
    final rawSurveys = _reportData['surveys'] as List? ?? [];
    final surveys = _filterSurveys(rawSurveys);
    final households = _reportData['households'] as List? ?? [];
    final clusters = _reportData['clusters'] as List? ?? [];

    final totalSurveys = surveys.length;
    final approvedSurveys = surveys
        .where((s) => s['status'] == 'approved')
        .length;
    final submittedSurveys = surveys
        .where((s) => s['status'] == 'submitted')
        .length;
    final correctionSurveys = surveys
        .where((s) => s['status'] == 'correction_required')
        .length;
    final draftSurveys = surveys.where((s) => s['status'] == 'draft').length;
    final underReviewSurveys = surveys
        .where((s) => s['status'] == 'under_review')
        .length;

    final assignedHouseholds = households
        .where((h) => h['assigned_agent_id'] != null)
        .length;
    final unassignedHouseholds = households.length - assignedHouseholds;

    final completionRate = totalSurveys > 0
        ? (approvedSurveys / totalSurveys * 100)
        : 0.0;
    final correctionRate = totalSurveys > 0
        ? (correctionSurveys / totalSurveys * 100)
        : 0.0;

    final isMobile = MediaQuery.of(context).size.width < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Survey Performance',
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF4A5568),
            ),
          ),
          const SizedBox(height: 12),
          if (isMobile)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.05,
              children: [
                _metricCard(
                  'Completion Rate',
                  '${completionRate.toStringAsFixed(1)}%',
                  Icons.check_circle_rounded,
                  AppTheme.success,
                  'Approved / Total',
                ),
                _metricCard(
                  'Correction Rate',
                  '${correctionRate.toStringAsFixed(1)}%',
                  Icons.warning_rounded,
                  AppTheme.warning,
                  'Corrections / Total',
                ),
                _metricCard(
                  'Total Surveys',
                  '$totalSurveys',
                  Icons.assignment_rounded,
                  AppTheme.primary,
                  'All survey instances',
                ),
                _metricCard(
                  'HH Coverage',
                  '${households.isNotEmpty ? (assignedHouseholds / households.length * 100).toStringAsFixed(1) : 0}%',
                  Icons.home_work_rounded,
                  AppTheme.info,
                  'Assigned / Total HH',
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _metricCard(
                    'Completion Rate',
                    '${completionRate.toStringAsFixed(1)}%',
                    Icons.check_circle_rounded,
                    AppTheme.success,
                    'Approved / Total',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricCard(
                    'Correction Rate',
                    '${correctionRate.toStringAsFixed(1)}%',
                    Icons.warning_rounded,
                    AppTheme.warning,
                    'Corrections / Total',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricCard(
                    'Total Surveys',
                    '$totalSurveys',
                    Icons.assignment_rounded,
                    AppTheme.primary,
                    'All survey instances',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _metricCard(
                    'Household Coverage',
                    '${households.isNotEmpty ? (assignedHouseholds / households.length * 100).toStringAsFixed(1) : 0}%',
                    Icons.home_work_rounded,
                    AppTheme.info,
                    'Assigned / Total HH',
                  ),
                ),
              ],
            ),
          const SizedBox(height: 24),
          if (isMobile) ...[
            _buildSurveyStatusTable(
              draftSurveys,
              submittedSurveys,
              underReviewSurveys,
              correctionSurveys,
              approvedSurveys,
              totalSurveys,
            ),
            const SizedBox(height: 16),
            _buildHouseholdCoverageTable(
              assignedHouseholds,
              unassignedHouseholds,
              households.length,
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildSurveyStatusTable(
                    draftSurveys,
                    submittedSurveys,
                    underReviewSurveys,
                    correctionSurveys,
                    approvedSurveys,
                    totalSurveys,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildHouseholdCoverageTable(
                    assignedHouseholds,
                    unassignedHouseholds,
                    households.length,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          _buildFilterBar(clusters, households),
          const SizedBox(height: 16),
          _buildAnalyticsAndThematicSection(surveys, households),
          const SizedBox(height: 16),
          _buildClusterTable(clusters, surveys, households),
        ],
      ),
    );
  }

  Widget _metricCard(
    String label,
    String value,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withAlpha(31),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          SizedBox(height: isMobile ? 8 : 12),
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: isMobile ? 22 : 26,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A1A1A),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: isMobile ? 12 : 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF374151),
            ),
          ),
          Text(
            subtitle,
            style: GoogleFonts.manrope(
              fontSize: isMobile ? 10 : 11,
              color: const Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurveyStatusTable(
    int draft,
    int submitted,
    int underReview,
    int correction,
    int approved,
    int total,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Survey Status Distribution',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _statusRow('Draft', draft, total, AppTheme.statusDraft),
          _statusRow('Submitted', submitted, total, AppTheme.statusSubmitted),
          _statusRow(
            'Under Review',
            underReview,
            total,
            AppTheme.statusUnderReview,
          ),
          _statusRow(
            'Correction',
            correction,
            total,
            AppTheme.statusCorrection,
          ),
          _statusRow('Approved', approved, total, AppTheme.statusApproved),
        ],
      ),
    );
  }

  Widget _statusRow(String label, int count, int total, Color color) {
    final pct = total > 0 ? count / total : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 110,
                child: Text(label, style: GoogleFonts.manrope(fontSize: 13)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: color.withAlpha(26),
                    valueColor: AlwaysStoppedAnimation(color),
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 40,
                child: Text(
                  '$count',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHouseholdCoverageTable(int assigned, int unassigned, int total) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Household Coverage',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _statusRow('Assigned', assigned, total, AppTheme.success),
          _statusRow('Unassigned', unassigned, total, AppTheme.error),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Households',
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$total',
                style: GoogleFonts.manrope(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClusterTable(List clusters, List surveys, List households) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cluster Overview',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          if (clusters.isEmpty)
            Text(
              'No clusters created yet',
              style: GoogleFonts.manrope(
                fontSize: 13,
                color: const Color(0xFF9CA3AF),
              ),
            )
          else
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1),
                3: FlexColumnWidth(1),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceVariantLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  children: ['Cluster', 'Households', 'Surveys', 'Status']
                      .map(
                        (h) => Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Text(
                            h,
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF4A5568),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                ...clusters.map((c) {
                  final clusterId = c['id'];
                  final clusterHhIds = households
                      .where((h) => h['cluster_id'] == clusterId)
                      .map((h) => h['id'])
                      .toSet();
                  final clusterSurveyCount = surveys.where((s) {
                    if (s['cluster_id'] != null) {
                      return s['cluster_id'] == clusterId;
                    }
                    return clusterHhIds.contains(s['household_id']);
                  }).length;
                  return TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(
                          c['cluster_name'] as String? ?? '—',
                          style: GoogleFonts.manrope(fontSize: 13),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(
                          '${clusterHhIds.length}',
                          style: GoogleFonts.manrope(fontSize: 13),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(
                          '$clusterSurveyCount',
                          style: GoogleFonts.manrope(fontSize: 13),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(
                          c['is_active'] == true ? 'Active' : 'Inactive',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            color: c['is_active'] == true
                                ? AppTheme.success
                                : AppTheme.error,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _filterSurveys(List surveys) {
    final cutoff = _periodDays != null
        ? DateTime.now().subtract(Duration(days: _periodDays!))
        : null;
    return surveys.map((e) => Map<String, dynamic>.from(e as Map)).where((s) {
      final hh = s['households'] is Map
          ? Map<String, dynamic>.from(s['households'] as Map)
          : <String, dynamic>{};
      final resp = s['responses'] is Map
          ? Map<String, dynamic>.from(s['responses'] as Map)
          : <String, dynamic>{};
      final state = hh['state']?.toString() ?? resp['A5_state']?.toString() ?? '';
      final district = hh['district']?.toString() ?? resp['A5_district']?.toString() ?? '';
      final block = resp['A5_block']?.toString() ?? '';
      if (_selectedState != null && state != _selectedState) return false;
      if (_selectedDistrict != null && district != _selectedDistrict) return false;
      if (_selectedBlock != null && block != _selectedBlock) return false;
      if (_selectedClusterId != null &&
          hh['cluster_id']?.toString() != _selectedClusterId) {
        return false;
      }
      if (_selectedVillage != null &&
          (hh['village']?.toString() ?? '')
                  .trim()
                  .replaceAll(RegExp(r'\s+'), ' ')
                  .toLowerCase() !=
              _selectedVillage!.trim().toLowerCase()) {
        return false;
      }
      if (_selectedRound != null &&
          (s['survey_round']?.toString() ?? 'baseline') != _selectedRound) {
        return false;
      }
      if (_selectedStatus != null &&
          (s['status']?.toString() ?? '') != _selectedStatus) {
        return false;
      }
      if (cutoff != null) {
        final subAt = DateTime.tryParse(s['submitted_at']?.toString() ?? '');
        if (subAt == null || subAt.isBefore(cutoff)) return false;
      }
      return true;
    }).toList();
  }

  Map<String, int> _computeThematicCounts(List<Map<String, dynamic>> filtered) {
    final counts = <String, int>{
      '1. Cropping Patterns': 0,
      '2. Livestock': 0,
      '3. Allied Enterprises': 0,
      '4. Income': 0,
      '5. Marketing': 0,
      '6. Natural Farming & ITK': 0,
      '7. Gender & Decision Making': 0,
      '8. Youth & Skills': 0,
      '9. Govt. Schemes': 0,
      '10. Expenditure': 0,
      '11. Food Security': 0,
      '12. Border Constraints': 0,
      '13. Enumerator Observations': 0,
    };

    for (final s in filtered) {
      final r = s['responses'] is Map
          ? Map<String, dynamic>.from(s['responses'] as Map)
          : <String, dynamic>{};
      if (r.containsKey('D_SECTION_AGRICULTURE') || r.containsKey('D11_crops_repeatable')) {
        counts['1. Cropping Patterns'] = counts['1. Cropping Patterns']! + 1;
      }
      if (r.containsKey('E-LIVESTOCK-MGMT') || r.keys.any((k) => k.contains('livestock'))) {
        counts['2. Livestock'] = counts['2. Livestock']! + 1;
      }
      if (r.containsKey('D3b_enterprises') || r.containsKey('P2-TRAINING-NEEDS')) {
        counts['3. Allied Enterprises'] = counts['3. Allied Enterprises']! + 1;
      }
      if (r.containsKey('J-HOUSEHOLD-INCOME')) {
        counts['4. Income'] = counts['4. Income']! + 1;
      }
      if (r.containsKey('L-PRODUCE-MARKETING')) {
        counts['5. Marketing'] = counts['5. Marketing']! + 1;
      }
      if (r.containsKey('H-ITK-HOLDERS-DOCS') || r.keys.any((k) => k.startsWith('H-'))) {
        counts['6. Natural Farming & ITK'] = counts['6. Natural Farming & ITK']! + 1;
      }
      if (r.containsKey('R-GENDER-DECISION-MAKING') || r.containsKey('T-GENDER-WORK-DISTRIBUTION') || r.containsKey('Q-GENDER-PARTICIPATION')) {
        counts['7. Gender & Decision Making'] = counts['7. Gender & Decision Making']! + 1;
      }
      if (r.containsKey('b1_members')) {
        counts['8. Youth & Skills'] = counts['8. Youth & Skills']! + 1;
      }
      if (r.containsKey('O-SCHEME-MATRIX') || r.containsKey('M-SCHEME-MATRIX')) {
        counts['9. Govt. Schemes'] = counts['9. Govt. Schemes']! + 1;
      }
      if (r.containsKey('S-HOUSEHOLD-EXPENDITURE')) {
        counts['10. Expenditure'] = counts['10. Expenditure']! + 1;
      }
      if (r.containsKey('T-FOOD-SECURITY') || r.containsKey('U-FOOD-SECURITY')) {
        counts['11. Food Security'] = counts['11. Food Security']! + 1;
      }
      if (r.containsKey('X-BORDER-SPECIFIC-CONSTRAINTS') || r.containsKey('W-BORDER-CONSTRAINTS')) {
        counts['12. Border Constraints'] = counts['12. Border Constraints']! + 1;
      }
      if (r.containsKey('X-OBSERVATIONS')) {
        counts['13. Enumerator Observations'] = counts['13. Enumerator Observations']! + 1;
      }
    }
    return counts;
  }

  Future<void> _exportMaskedExcelOrHtml({required bool isExcel}) async {
    final surveys = _filterSurveys(_reportData['surveys'] as List? ?? []);
    final thematic = _computeThematicCounts(surveys);
    final scope = [
      if (_selectedClusterId != null) 'Cluster Filter',
      if (_selectedVillage != null) 'Village: $_selectedVillage',
      if (_selectedRound != null) 'Round: $_selectedRound',
      if (_selectedStatus != null) 'Status: $_selectedStatus',
    ].join(', ');
    final content = isExcel
        ? PrivacyMaskUtils.buildMaskedSurveysExcelXml(surveys)
        : PrivacyMaskUtils.buildPrintableReportHtml(
            scopeLabel: scope.isEmpty ? 'Entire APG Project' : scope,
            surveys: surveys,
            thematicCounts: thematic,
          );
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isExcel
              ? 'Excel Report (.xls SpreadsheetML)'
              : 'Printable PDF-Ready Report (.html)',
        ),
        content: SizedBox(
          width: 540,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${surveys.length} filtered survey(s) exported with Aadhaar masked.',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                height: 220,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    content,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final ext = isExcel ? 'xls' : 'html';
              final res = await saveExportedFile(
                'apg_report_${DateTime.now().millisecondsSinceEpoch}.$ext',
                content,
              );
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                messenger.showSnackBar(SnackBar(content: Text(res)));
              }
            },
            icon: const Icon(Icons.download_rounded, size: 16),
            label: Text(isExcel ? 'Save .xls' : 'Save .html'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: content));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      isExcel
                          ? 'Excel XML copied to clipboard (save as .xls)'
                          : 'HTML Report copied to clipboard (open in browser to Print/Save PDF)',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(isExcel ? 'Copy Excel XML' : 'Copy HTML'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(List clusters, List households) {
    final states = households
        .map((h) => h['state']?.toString() ?? '')
        .where((v) => v.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final districts = households
        .map((h) => h['district']?.toString() ?? '')
        .where((v) => v.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final surveys = _reportData['surveys'] as List? ?? [];
    final blocks = surveys
        .map((s) {
          final r = s['responses'];
          return r is Map ? (r['A5_block']?.toString() ?? '') : '';
        })
        .where((v) => v.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final villageVariants = <String, Set<String>>{};
    for (final h in households) {
      final raw = (h['village']?.toString() ?? '').trim();
      if (raw.isEmpty) continue;
      final key = raw.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      villageVariants.putIfAbsent(key, () => <String>{}).add(raw);
    }
    final villages = villageVariants.values.map((variants) {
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Multi-Level Filters:',
            style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          SizedBox(
            width: 170,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _aggregationLevel,
              decoration: const InputDecoration(
                labelText: 'Level',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Project', child: Text('Entire APG Project')),
                DropdownMenuItem(value: 'State', child: Text('State Level')),
                DropdownMenuItem(value: 'Cluster', child: Text('Cluster Level')),
                DropdownMenuItem(value: 'Village', child: Text('Village Level')),
                DropdownMenuItem(value: 'Household', child: Text('Household Level')),
              ],
              onChanged: (v) => setState(() => _aggregationLevel = v ?? 'Project'),
            ),
          ),
          SizedBox(
            width: 150,
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedState,
              decoration: const InputDecoration(
                labelText: 'State',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All States')),
                ...states.map((v) => DropdownMenuItem(value: v, child: Text(v))),
              ],
              onChanged: (v) => setState(() => _selectedState = v),
            ),
          ),
          SizedBox(
            width: 160,
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedDistrict,
              decoration: const InputDecoration(
                labelText: 'District',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Districts')),
                ...districts.map((v) => DropdownMenuItem(value: v, child: Text(v))),
              ],
              onChanged: (v) => setState(() => _selectedDistrict = v),
            ),
          ),
          if (blocks.isNotEmpty)
            SizedBox(
              width: 150,
              child: DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: _selectedBlock,
                decoration: const InputDecoration(
                  labelText: 'Block',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Blocks')),
                  ...blocks.map((v) => DropdownMenuItem(value: v, child: Text(v))),
                ],
                onChanged: (v) => setState(() => _selectedBlock = v),
              ),
            ),
          SizedBox(
            width: 190,
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedClusterId,
              decoration: const InputDecoration(
                labelText: 'Cluster',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Clusters')),
                ...clusters.map(
                  (c) => DropdownMenuItem(
                    value: c['id']?.toString(),
                    child: Text(c['cluster_name']?.toString() ?? '—'),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _selectedClusterId = v),
            ),
          ),
          SizedBox(
            width: 170,
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedVillage,
              decoration: const InputDecoration(
                labelText: 'Village',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Villages')),
                ...villages.map((v) => DropdownMenuItem(value: v, child: Text(v))),
              ],
              onChanged: (v) => setState(() => _selectedVillage = v),
            ),
          ),
          SizedBox(
            width: 150,
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedRound,
              decoration: const InputDecoration(
                labelText: 'Round',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('All Rounds')),
                DropdownMenuItem(value: 'baseline', child: Text('Baseline')),
                DropdownMenuItem(value: 'mid_term', child: Text('Mid-term')),
                DropdownMenuItem(value: 'end_line', child: Text('End-line')),
              ],
              onChanged: (v) => setState(() => _selectedRound = v),
            ),
          ),
          SizedBox(
            width: 160,
            child: DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('All Statuses')),
                DropdownMenuItem(value: 'draft', child: Text('Draft')),
                DropdownMenuItem(value: 'submitted', child: Text('Submitted')),
                DropdownMenuItem(value: 'approved', child: Text('Approved')),
              ],
              onChanged: (v) => setState(() => _selectedStatus = v),
            ),
          ),
          SizedBox(
            width: 150,
            child: DropdownButtonFormField<int?>(
              isExpanded: true,
              initialValue: _periodDays,
              decoration: const InputDecoration(
                labelText: 'Period',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('All Time')),
                DropdownMenuItem(value: 7, child: Text('Last 7 days')),
                DropdownMenuItem(value: 30, child: Text('Last 30 days')),
                DropdownMenuItem(value: 90, child: Text('Last 90 days')),
              ],
              onChanged: (v) => setState(() => _periodDays = v),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleSummaryTable(List<Map<String, dynamic>> filtered) {
    num totalIncome = 0;
    num totalExpenditure = 0;
    int memberCount = 0;
    int cropHh = 0;
    int borderConstrainedHh = 0;

    for (final s in filtered) {
      final resp = s['responses'] is Map
          ? Map<String, dynamic>.from(s['responses'] as Map)
          : <String, dynamic>{};
      final members = resp['b1_members'];
      if (members is List) memberCount += members.length;
      final crops = resp['D_crop_records'];
      if (crops is List && crops.isNotEmpty) cropHh++;
      final inc = resp['J-HOUSEHOLD-INCOME'] ?? resp['J_HOUSEHOLD_INCOME'];
      if (inc is Map && inc['total_annual_income'] != null) {
        totalIncome += num.tryParse(inc['total_annual_income'].toString()) ?? 0;
      }
      final exp = resp['S-HOUSEHOLD-EXPENDITURE'];
      if (exp is Map && exp['total_annual_expenditure'] != null) {
        totalExpenditure +=
            num.tryParse(exp['total_annual_expenditure'].toString()) ?? 0;
      }
      final border = resp['X-BORDER-SPECIFIC-CONSTRAINTS'];
      if (border is Map && border['q2'] == 'Yes') borderConstrainedHh++;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 10,
        children: [
          _summaryMetric('Recorded Members', '$memberCount'),
          _summaryMetric('Crop-Inventory HHs', '$cropHh'),
          _summaryMetric('Total Annual Income', '₹${totalIncome.round()}'),
          _summaryMetric('Total Annual Exp.', '₹${totalExpenditure.round()}'),
          _summaryMetric('Border-Affected HHs', '$borderConstrainedHh'),
        ],
      ),
    );
  }

  Widget _summaryMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: GoogleFonts.manrope(fontSize: 11, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: GoogleFonts.manrope(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppTheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsAndThematicSection(List surveys, List households) {
    final filtered = _filterSurveys(surveys);
    final thematic = _computeThematicCounts(filtered);
    final draftCount = filtered.where((s) => s['status'] == 'draft').length.toDouble();
    final subCount = filtered.where((s) => s['status'] == 'submitted').length.toDouble();
    final appCount = filtered.where((s) => s['status'] == 'approved').length.toDouble();
    final maxY = [draftCount, subCount, appCount, 1.0].reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$_aggregationLevel-Level Analytics & 13 Thematic Areas (${filtered.length} surveys)',
            style: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                maxY: maxY + 1,
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        const labels = ['Draft', 'Submitted', 'Approved'];
                        final idx = val.toInt();
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            idx >= 0 && idx < labels.length ? labels[idx] : '',
                            style: GoogleFonts.manrope(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: draftCount, color: Colors.grey, width: 22)]),
                  BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: subCount, color: AppTheme.warning, width: 22)]),
                  BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: appCount, color: AppTheme.success, width: 22)]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildModuleSummaryTable(filtered),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: thematic.entries.map((e) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer.withAlpha(45),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primary.withAlpha(50)),
                ),
                child: Text(
                  '${e.key}: ${e.value}',
                  style: GoogleFonts.manrope(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
