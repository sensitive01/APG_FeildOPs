import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/indian_currency_formatter.dart';
import '../../../theme/app_theme.dart';

// ─── Response key ─────────────────────────────────────────────────────────────

const String kHouseholdExpenditureKey = 'S-HOUSEHOLD-EXPENDITURE';

// ─── Stable UUIDs for the 11 expenditure rows ────────────────────────────────
// These are fixed at compile time so edits never create duplicates.

const List<Map<String, String>> _kExpenditureCategories = [
  {
    'uuid': 'e1a00009-s001-4000-8000-000000000009',
    'code': 'food',
    'label': 'Food and household groceries',
  },
  {
    'uuid': 'e1a00010-s001-4000-8000-000000000010',
    'code': 'education',
    'label': "Children's education",
  },
  {
    'uuid': 'e1a00001-s001-4000-8000-000000000001',
    'code': 'health',
    'label': 'Health and medical expenses',
  },
  {
    'uuid': 'e1a00002-s001-4000-8000-000000000002',
    'code': 'agriculture_inputs',
    'label': 'Agricultural inputs and farm operations',
  },
  {
    'uuid': 'e1a00003-s001-4000-8000-000000000003',
    'code': 'livestock_expenses',
    'label': 'Livestock purchase and maintenance',
  },
  {
    'uuid': 'e1a00004-s001-4000-8000-000000000004',
    'code': 'household_items',
    'label': 'Household items, clothing, utilities and fuel',
  },
  {
    'uuid': 'e1a00005-s001-4000-8000-000000000005',
    'code': 'social_religious',
    'label': 'Social and religious functions',
  },
  {
    'uuid': 'e1a00006-s001-4000-8000-000000000006',
    'code': 'transport_communication',
    'label': 'Transport and communication',
  },
  {
    'uuid': 'e1a00007-s001-4000-8000-000000000007',
    'code': 'loan_repayment',
    'label': 'Loan repayment',
  },
  {
    'uuid': 'e1a00012-s001-4000-8000-000000000012',
    'code': 'savings_insurance',
    'label': 'Savings and insurance contributions',
  },
  {
    'uuid': 'e1a00008-s001-4000-8000-000000000008',
    'code': 'other',
    'label': 'Others (Specify)',
  },
];

// ─── R3 options ──────────────────────────────────────────────────────────────

const List<Map<String, String>> _kHigherExpenseMonthOptions = [
  {'value': 'jan_mar', 'label': 'January–March'},
  {'value': 'apr_jun', 'label': 'April–June'},
  {'value': 'jul_sep', 'label': 'July–September'},
  {'value': 'oct_dec', 'label': 'October–December'},
];

// ─── S-04 options ─────────────────────────────────────────────────────────────

const List<Map<String, String>> _kDifficultyOptions = [
  {'value': 'always', 'label': 'Always'},
  {'value': 'sometimes', 'label': 'Sometimes'},
  {'value': 'rarely', 'label': 'Rarely'},
  {'value': 'never', 'label': 'Never'},
];

// ─── S-05 options ─────────────────────────────────────────────────────────────

const List<Map<String, String>> _kManageOptions = [
  {'value': 'borrowing', 'label': 'Borrowing'},
  {'value': 'using_savings', 'label': 'Using savings'},
  {'value': 'selling_assets', 'label': 'Selling assets'},
  {'value': 'reducing_consumption', 'label': 'Reducing consumption'},
  {'value': 'other', 'label': 'Others (Specify)'},
];

const List<Map<String, String>> _kBorrowingSources = [
  {'value': 'from_people', 'label': 'From people / friends / relatives'},
  {'value': 'microfinance', 'label': 'Microfinance / SHG'},
  {'value': 'bank_loan', 'label': 'Bank loan'},
];

// ─── Data model for one expenditure row ──────────────────────────────────────

class _ExpenditureRow {
  final String id; // stable UUID
  final String code;
  final String label;
  String amount; // stored as string
  String rank; // auto-calculated rank (1 = highest)
  bool isUnusual;
  String unusualReason;

  _ExpenditureRow({
    required this.id,
    required this.code,
    required this.label,
    this.amount = '',
    this.rank = '',
    this.isUnusual = false,
    this.unusualReason = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'label': label,
    'amount': amount,
    'rank': rank,
    'is_unusual': isUnusual,
    'unusual_reason': unusualReason,
  };

  factory _ExpenditureRow.fromJson(Map<String, dynamic> json) {
    return _ExpenditureRow(
      id: (json['id'] as String?) ?? const Uuid().v4(),
      code: (json['code'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      amount: (json['amount'] as String?) ?? '',
      rank: (json['rank'] as String?) ?? '',
      isUnusual: (json['is_unusual'] as bool?) ?? false,
      unusualReason: (json['unusual_reason'] as String?) ?? '',
    );
  }
}

// ─── Main Widget ──────────────────────────────────────────────────────────────

class HouseholdExpenditureSectionWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final bool isReadOnly;

  const HouseholdExpenditureSectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
  });

  @override
  State<HouseholdExpenditureSectionWidget> createState() =>
      _HouseholdExpenditureSectionWidgetState();
}

class _HouseholdExpenditureSectionWidgetState
    extends State<HouseholdExpenditureSectionWidget> {
  // ── S-01 rows ──────────────────────────────────────────────────────────────
  late List<_ExpenditureRow> _rows;
  late List<TextEditingController> _amountControllers;
  late List<TextEditingController> _rankControllers;
  late List<TextEditingController> _reasonControllers;

  // ── R2 (auto-derived) ───────────────────────────────────────────────────────
  String _s02 = '';

  // ── R3 (multi-select) ──────────────────────────────────────────────────────
  List<String> _s03 = [];

  // ── R4 ──────────────────────────────────────────────────────────────────────
  String _s04 = '';

  // ── R5 (multi-select) ──────────────────────────────────────────────────────
  List<String> _s05 = [];
  List<String> _s05BorrowingSources = [];
  String _s05Other = '';
  late TextEditingController _s05OtherController;

  @override
  void initState() {
    super.initState();
    _initRows();
    _loadFromAnswer(widget.answer);
    _amountControllers = List.generate(
      _rows.length,
      (i) => TextEditingController(text: formatIndianCommas(_rows[i].amount)),
    );
    _rankControllers = List.generate(
      _rows.length,
      (i) => TextEditingController(text: _rows[i].rank),
    );
    _reasonControllers = List.generate(
      _rows.length,
      (i) => TextEditingController(text: _rows[i].unusualReason),
    );
    _s05OtherController = TextEditingController(text: _s05Other);
    _recalculateRanksAndTotal(notify: false);
  }

  @override
  void didUpdateWidget(HouseholdExpenditureSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer) {
      _loadFromAnswer(widget.answer);
      for (int i = 0; i < _rows.length; i++) {
        final formattedAmt = formatIndianCommas(_rows[i].amount);
        if (_amountControllers[i].text != formattedAmt) {
          _amountControllers[i].text = formattedAmt;
        }
        if (_rankControllers[i].text != _rows[i].rank) {
          _rankControllers[i].text = _rows[i].rank;
        }
        if (_reasonControllers[i].text != _rows[i].unusualReason) {
          _reasonControllers[i].text = _rows[i].unusualReason;
        }
      }
      if (_s05OtherController.text != _s05Other) {
        _s05OtherController.text = _s05Other;
      }
      _recalculateRanksAndTotal(notify: false);
      setState(() {});
    }
  }

  @override
  void dispose() {
    for (final c in _amountControllers) {
      c.dispose();
    }
    for (final c in _rankControllers) {
      c.dispose();
    }
    for (final c in _reasonControllers) {
      c.dispose();
    }
    _s05OtherController.dispose();
    super.dispose();
  }

  void _initRows() {
    _rows = _kExpenditureCategories
        .map(
          (cat) => _ExpenditureRow(
            id: cat['uuid']!,
            code: cat['code']!,
            label: cat['label']!,
          ),
        )
        .toList();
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

    _s02 = (data['s02'] as String?) ?? '';
    final rawS03 = data['s03'];
    if (rawS03 is List) {
      _s03 = rawS03.map((e) => e.toString()).toList();
    } else if (rawS03 is String && rawS03.isNotEmpty) {
      _s03 = [rawS03];
    } else {
      _s03 = [];
    }
    _s04 = (data['s04'] as String?) ?? '';
    final rawS05 = data['s05'];
    if (rawS05 is List) {
      _s05 = rawS05.map((e) => e.toString()).toList();
    } else {
      _s05 = [];
    }
    final rawBorrow = data['s05_borrowing_sources'];
    if (rawBorrow is List) {
      _s05BorrowingSources = rawBorrow.map((e) => e.toString()).toList();
    } else {
      _s05BorrowingSources = [];
    }
    _s05Other = (data['s05_other'] as String?) ?? '';

    // Restore R1 rows by code, preserving stable UUIDs
    final rawRows = data['s01'];
    if (rawRows is List) {
      final loadedRows = rawRows
          .map((e) {
            if (e is Map) {
              return _ExpenditureRow.fromJson(Map<String, dynamic>.from(e));
            }
            return null;
          })
          .whereType<_ExpenditureRow>()
          .toList();

      // Legacy migration: fold deprecated 'fuel_energy' into 'household_items'
      final legacyFuel = loadedRows
          .where((r) => r.code == 'fuel_energy')
          .toList();

      for (int i = 0; i < _rows.length; i++) {
        final code = _rows[i].code;
        final loaded = loadedRows.firstWhere(
          (r) => r.code == code,
          orElse: () => _ExpenditureRow(
            id: _rows[i].id,
            code: code,
            label: _rows[i].label,
          ),
        );
        var amount = loaded.amount;
        var isUnusual = loaded.isUnusual;
        var unusualReason = loaded.unusualReason;

        if (code == 'household_items' && legacyFuel.isNotEmpty) {
          final fuelVal =
              double.tryParse(stripIndianCommas(legacyFuel.first.amount)) ?? 0;
          if (fuelVal > 0) {
            final baseVal =
                double.tryParse(stripIndianCommas(amount)) ?? 0;
            amount = (baseVal + fuelVal).toStringAsFixed(0);
          }
          if (!isUnusual && legacyFuel.first.isUnusual) {
            isUnusual = true;
            unusualReason = legacyFuel.first.unusualReason;
          }
        }

        _rows[i] = _ExpenditureRow(
          id: _rows[i].id, // always use the compile-time stable UUID
          code: code,
          label: _rows[i].label,
          amount: amount,
          rank: loaded.rank,
          isUnusual: isUnusual,
          unusualReason: unusualReason,
        );
      }
    }
  }

  double _totalExpenditure = 0;

  void _recalculateRanksAndTotal({bool notify = true}) {
    double total = 0;
    final scored = <MapEntry<int, double>>[];

    for (int i = 0; i < _rows.length; i++) {
      final val = double.tryParse(stripIndianCommas(_rows[i].amount)) ?? 0;
      total += val;
      if (val > 0) {
        scored.add(MapEntry(i, val));
      } else {
        _rows[i].rank = '';
        if (i < _rankControllers.length && _rankControllers[i].text.isNotEmpty) {
          _rankControllers[i].text = '';
        }
      }
    }

    scored.sort((a, b) => b.value.compareTo(a.value));

    int currentRank = 1;
    for (int j = 0; j < scored.length; j++) {
      if (j > 0 && scored[j].value < scored[j - 1].value) {
        currentRank = j + 1;
      }
      final idx = scored[j].key;
      final rStr = currentRank.toString();
      _rows[idx].rank = rStr;
      if (idx < _rankControllers.length && _rankControllers[idx].text != rStr) {
        _rankControllers[idx].text = rStr;
      }
    }

    _totalExpenditure = total;
    if (scored.isNotEmpty) {
      _s02 = _rows
          .where((r) => r.rank == '1')
          .map((r) => r.code)
          .join(',');
    } else {
      _s02 = '';
    }

    if (notify) {
      _notify();
    }
  }

  void _notify() {
    final map = <String, dynamic>{
      's01': _rows.map((r) => r.toJson()).toList(),
      's02': _s02,
      's03': _s03,
      's04': _s04,
      's05': _s05,
      's05_borrowing_sources':
          _s05.contains('borrowing') ? _s05BorrowingSources : <String>[],
      's05_other': _s05.contains('other') ? _s05Other : '',
      'total_annual_expenditure': _totalExpenditure,
    };
    widget.onAnswer(map);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(theme),
        const SizedBox(height: 16),
        _buildS01Card(theme),
        const SizedBox(height: 16),
        _buildS02Card(theme),
        const SizedBox(height: 16),
        _buildS03Card(theme),
        const SizedBox(height: 16),
        _buildS04Card(theme),
        const SizedBox(height: 16),
        _buildS05Card(theme),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildSectionHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withAlpha(31),
            AppTheme.primary.withAlpha(10),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withAlpha(51)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Section R',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Major Household Expenditure\n(Annual Estimate)',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── S-01 ──────────────────────────────────────────────────────────────────

  Widget _buildS01Card(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _questionBadge('R1'),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Annual expenditure by category',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enter approximate annual expenditure in ₹ for each category. Enter 0 if there is no expenditure. Leave blank only if the amount is not known or not reported.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withAlpha(153),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Info banner
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withAlpha(15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.primary.withAlpha(51)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ranking is automatic: highest expenditure = Rank 1. Equal amounts receive the same rank (competition ranking, e.g. 1, 2, 2, 4).',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Rows
          const Divider(height: 1),
          ...List.generate(_rows.length, (i) => _buildExpenditureRow(theme, i)),
        ],
      ),
    );
  }

  Widget _buildExpenditureRow(ThemeData theme, int i) {
    final row = _rows[i];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${i + 1}. ${row.label}',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Amount (Rs.)',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface.withAlpha(153),
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextFormField(
                          controller: _amountControllers[i],
                          readOnly: widget.isReadOnly,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            IndianCommaInputFormatter(),
                          ],
                          style: GoogleFonts.inter(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Enter amount',
                            hintStyle: GoogleFonts.inter(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.4,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: theme.colorScheme.outline.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: theme.colorScheme.outline.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: AppTheme.primary),
                            ),
                            filled: true,
                            fillColor: widget.isReadOnly
                                ? theme.colorScheme.surfaceContainerHighest
                                      .withAlpha(77)
                                : theme.colorScheme.surface,
                          ),
                          onChanged: (v) {
                            _rows[i].amount = stripIndianCommas(v);
                            setState(() {
                              _recalculateRanksAndTotal();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Auto Rank',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface.withAlpha(153),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _rows[i].rank == '1'
                                ? AppTheme.primary.withAlpha(25)
                                : theme.colorScheme.surfaceContainerHighest.withAlpha(90),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _rows[i].rank == '1'
                                  ? AppTheme.primary
                                  : theme.colorScheme.outline.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            _rows[i].rank.isNotEmpty ? 'Rank ${_rows[i].rank}' : '—',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _rows[i].rank == '1'
                                  ? AppTheme.primary
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      value: _rows[i].isUnusual,
                      onChanged: widget.isReadOnly
                          ? null
                          : (val) {
                              setState(() {
                                _rows[i].isUnusual = val ?? false;
                                if (!_rows[i].isUnusual) {
                                  _rows[i].unusualReason = '';
                                  _reasonControllers[i].text = '';
                                }
                                _notify();
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Unusually high / exceptional expense this year?',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: theme.colorScheme.onSurface.withAlpha(180),
                      ),
                    ),
                  ),
                ],
              ),
              if (_rows[i].isUnusual) ...[
                const SizedBox(height: 6),
                TextFormField(
                  controller: _reasonControllers[i],
                  readOnly: widget.isReadOnly,
                  style: GoogleFonts.inter(fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Specify reason for unusual expense (e.g. surgery, wedding)...',
                    hintStyle: GoogleFonts.inter(fontSize: 11),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: (v) {
                    _rows[i].unusualReason = v;
                    _notify();
                  },
                ),
              ],
            ],
          ),
        ),
        if (i < _rows.length - 1)
          Divider(height: 1, color: theme.colorScheme.outline.withAlpha(26)),
        if (i == _rows.length - 1)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(18),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total annual household expenditure',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      '₹${formatIndianCommas(_totalExpenditure.toStringAsFixed(0))}',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Automatically calculated from entered amounts',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withAlpha(153),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── R2 (Auto-derived from Rank 1; never asked separately) ─────────────────

  Widget _buildS02Card(ThemeData theme) {
    final topRow = _rows.where((r) => r.rank == '1').toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: topRow.isNotEmpty
              ? AppTheme.primary.withAlpha(80)
              : theme.colorScheme.outline.withAlpha(51),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _questionBadge('R2'),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Highest Expenditure Category (Auto-Derived)',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface.withAlpha(160),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  topRow.isNotEmpty
                      ? topRow.map((r) => r.label).join(', ')
                      : 'Derived automatically from R1 once amounts are entered.',
                  style: GoogleFonts.inter(
                    fontSize: topRow.isNotEmpty ? 14 : 12,
                    fontWeight:
                        topRow.isNotEmpty ? FontWeight.w700 : FontWeight.w400,
                    color: topRow.isNotEmpty
                        ? AppTheme.primary
                        : theme.colorScheme.onSurface.withAlpha(140),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── R3 (Multi-select) ─────────────────────────────────────────────────────

  Widget _buildS03Card(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _questionBadge('R3'),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'In which months do you have higher expenses?',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Select all applicable periods.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withAlpha(153),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _kHigherExpenseMonthOptions.map((opt) {
                final value = opt['value']!;
                final label = opt['label']!;
                final isSelected = _s03.contains(value);
                return GestureDetector(
                  onTap: widget.isReadOnly
                      ? null
                      : () {
                          setState(() {
                            if (isSelected) {
                              _s03.remove(value);
                            } else {
                              _s03.add(value);
                            }
                          });
                          _notify();
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withAlpha(26)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primary
                            : theme.colorScheme.outline.withAlpha(77),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primary
                                  : theme.colorScheme.outline.withAlpha(128),
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  size: 12,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? AppTheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ── S-04 ──────────────────────────────────────────────────────────────────

  Widget _buildS04Card(ThemeData theme) {
    return _buildChoiceCard(
      theme: theme,
      badge: 'R4',
      question: 'Do you face difficulty in meeting household expenses?',
      options: _kDifficultyOptions,
      selected: _s04,
      onChanged: (v) {
        setState(() => _s04 = v);
        _notify();
      },
      columns: 4,
    );
  }

  // ── S-05 ──────────────────────────────────────────────────────────────────

  Widget _buildS05Card(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _questionBadge('R5'),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How do you manage during high expenditure periods?',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Select all applicable.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withAlpha(153),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _kManageOptions.map((opt) {
                final value = opt['value']!;
                final label = opt['label']!;
                final isSelected = _s05.contains(value);
                return GestureDetector(
                  onTap: widget.isReadOnly
                      ? null
                      : () {
                          setState(() {
                            if (isSelected) {
                              _s05.remove(value);
                              if (value == 'borrowing') {
                                _s05BorrowingSources.clear();
                              }
                              if (value == 'other') {
                                _s05Other = '';
                                _s05OtherController.clear();
                              }
                            } else {
                              _s05.add(value);
                            }
                          });
                          _notify();
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withAlpha(26)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primary
                            : theme.colorScheme.outline.withAlpha(77),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primary
                                  : theme.colorScheme.outline.withAlpha(128),
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  size: 12,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? AppTheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            if (_s05.contains('borrowing')) ...[
              const SizedBox(height: 14),
              Text(
                'Borrowing Source(s) (Select all that apply)',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kBorrowingSources.map((src) {
                  final val = src['value']!;
                  final lbl = src['label']!;
                  final checked = _s05BorrowingSources.contains(val);
                  return FilterChip(
                    label: Text(lbl, style: GoogleFonts.inter(fontSize: 12)),
                    selected: checked,
                    selectedColor: AppTheme.primary.withAlpha(30),
                    checkmarkColor: AppTheme.primary,
                    onSelected: widget.isReadOnly
                        ? null
                        : (sel) {
                            setState(() {
                              if (sel) {
                                _s05BorrowingSources.add(val);
                              } else {
                                _s05BorrowingSources.remove(val);
                              }
                            });
                            _notify();
                          },
                  );
                }).toList(),
              ),
            ],
            if (_s05.contains('other')) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _s05OtherController,
                readOnly: widget.isReadOnly,
                style: GoogleFonts.inter(fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Specify other coping mechanism',
                  hintText: 'Enter details...',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onChanged: (v) {
                  _s05Other = v;
                  _notify();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────

  Widget _questionBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primary.withAlpha(31),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.primary,
        ),
      ),
    );
  }

  Widget _buildChoiceCard({
    required ThemeData theme,
    required String badge,
    required String question,
    required List<Map<String, String>> options,
    required String selected,
    required ValueChanged<String> onChanged,
    int columns = 3,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(51)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _questionBadge(badge),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    question,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: options.map((opt) {
                final value = opt['value']!;
                final label = opt['label']!;
                final isSelected = selected == value;
                return GestureDetector(
                  onTap: widget.isReadOnly
                      ? null
                      : () => onChanged(isSelected ? '' : value),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withAlpha(26)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primary
                            : theme.colorScheme.outline.withAlpha(77),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? AppTheme.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primary
                                  : theme.colorScheme.outline.withAlpha(128),
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? AppTheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Review Widget ────────────────────────────────────────────────────────────

class HouseholdExpenditureReviewWidget extends StatelessWidget {
  final dynamic answer;

  const HouseholdExpenditureReviewWidget({super.key, required this.answer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Map<String, dynamic>? data;
    if (answer is Map) {
      data = Map<String, dynamic>.from(answer as Map);
    } else if (answer is String && (answer as String).isNotEmpty) {
      try {
        final decoded = jsonDecode(answer as String);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    if (data == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withAlpha(77),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Section R not answered.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: theme.colorScheme.onSurface.withAlpha(128),
            ),
          ),
        ),
      );
    }

    final s02 = (data['s02'] as String?) ?? '';
    final rawS03 = data['s03'];
    final s03 = rawS03 is List
        ? rawS03.map((e) => e.toString()).toList()
        : (rawS03 is String && rawS03.isNotEmpty)
        ? <String>[rawS03]
        : <String>[];
    final s04 = (data['s04'] as String?) ?? '';
    final rawS05 = data['s05'];
    final s05 = rawS05 is List
        ? rawS05.map((e) => e.toString()).toList()
        : <String>[];
    final rawBorrow = data['s05_borrowing_sources'];
    final s05BorrowingSources = rawBorrow is List
        ? rawBorrow.map((e) => e.toString()).toList()
        : <String>[];
    final s05Other = (data['s05_other'] as String?) ?? '';

    // Restore rows
    final rows = <_ExpenditureRow>[];
    final rawRows = data['s01'];
    double totalExpenditure = 0;
    if (rawRows is List) {
      final legacyFuel = rawRows
          .whereType<Map>()
          .where((e) => e['code'] == 'fuel_energy')
          .toList();
      for (final cat in _kExpenditureCategories) {
        final loaded = rawRows.firstWhere(
          (e) => e is Map && e['code'] == cat['code'],
          orElse: () => null,
        );
        String amt = (loaded is Map ? loaded['amount'] as String? : null) ?? '';
        String rank = (loaded is Map ? loaded['rank'] as String? : null) ?? '';
        bool isUnusual =
            (loaded is Map ? loaded['is_unusual'] as bool? : null) ?? false;
        String unusualReason =
            (loaded is Map ? loaded['unusual_reason'] as String? : null) ?? '';

        if (cat['code'] == 'household_items' && legacyFuel.isNotEmpty) {
          final fuelAmt =
              double.tryParse(
                stripIndianCommas((legacyFuel.first['amount'] as String?) ?? ''),
              ) ??
              0;
          if (fuelAmt > 0) {
            final baseAmt = double.tryParse(stripIndianCommas(amt)) ?? 0;
            amt = (baseAmt + fuelAmt).toStringAsFixed(0);
          }
          if (!isUnusual && legacyFuel.first['is_unusual'] == true) {
            isUnusual = true;
            unusualReason =
                (legacyFuel.first['unusual_reason'] as String?) ?? '';
          }
        }

        totalExpenditure += double.tryParse(stripIndianCommas(amt)) ?? 0;
        rows.add(
          _ExpenditureRow(
            id: cat['uuid']!,
            code: cat['code']!,
            label: cat['label']!,
            amount: amt,
            rank: rank,
            isUnusual: isUnusual,
            unusualReason: unusualReason,
          ),
        );
      }
    } else {
      for (final cat in _kExpenditureCategories) {
        rows.add(
          _ExpenditureRow(
            id: cat['uuid']!,
            code: cat['code']!,
            label: cat['label']!,
          ),
        );
      }
    }

    String labelFor(List<Map<String, String>> opts, String value) {
      return opts.firstWhere(
        (o) => o['value'] == value,
        orElse: () => {'label': value},
      )['label']!;
    }

    String categoryLabelForCode(String code) {
      return _kExpenditureCategories.firstWhere(
        (c) => c['code'] == code,
        orElse: () => {'label': code},
      )['label']!;
    }

    final rank1Rows = rows.where((r) => r.rank == '1').toList();
    final r2Display = rank1Rows.isNotEmpty
        ? rank1Rows.map((r) => r.label).join(', ')
        : s02.isNotEmpty
        ? s02
              .split(',')
              .where((c) => c.trim().isNotEmpty)
              .map((c) => categoryLabelForCode(c.trim()))
              .join(', ')
        : '—';

    final s05DisplayParts = s05.map((v) {
      if (v == 'borrowing' && s05BorrowingSources.isNotEmpty) {
        final sources = s05BorrowingSources
            .map((s) => labelFor(_kBorrowingSources, s))
            .join(', ');
        return '${labelFor(_kManageOptions, v)} ($sources)';
      }
      if (v == 'other' && s05Other.isNotEmpty) {
        return '${labelFor(_kManageOptions, v)}: $s05Other';
      }
      return labelFor(_kManageOptions, v);
    }).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Section R: Major Household Expenditure (Annual Estimate)',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // R1 table
          Text(
            'R1. Annual expenditure by category',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: theme.colorScheme.outline.withAlpha(51),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                ...List.generate(rows.length, (i) {
                  final row = rows[i];
                  final hasData = row.amount.isNotEmpty || row.rank.isNotEmpty;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    '${i + 1}. ${row.label}',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    row.amount.isNotEmpty
                                        ? '₹${formatIndianCommas(row.amount)}'
                                        : '—',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: hasData
                                          ? theme.colorScheme.onSurface
                                          : theme.colorScheme.onSurface
                                                .withValues(alpha: 0.4),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 40,
                                  child: Text(
                                    row.rank.isNotEmpty ? '#${row.rank}' : '—',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: row.rank.isNotEmpty
                                          ? AppTheme.primary
                                          : theme.colorScheme.onSurface
                                                .withValues(alpha: 0.4),
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                            if (row.isUnusual) ...[
                              const SizedBox(height: 4),
                              Text(
                                row.unusualReason.isNotEmpty
                                    ? 'Unusually high: ${row.unusualReason}'
                                    : 'Flagged as unusually high expenditure',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: theme.colorScheme.outline.withAlpha(26),
                      ),
                    ],
                  );
                }),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withAlpha(15),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total annual household expenditure',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      Text(
                        '₹${formatIndianCommas(totalExpenditure.toStringAsFixed(0))}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // R2 (Auto-derived)
          _reviewRow(
            theme,
            'R2',
            'Highest expenditure category (auto-derived)',
            r2Display,
          ),
          const SizedBox(height: 8),

          // R3
          _reviewRow(
            theme,
            'R3',
            'Higher-expense months',
            s03.isNotEmpty
                ? s03.map((v) => labelFor(_kHigherExpenseMonthOptions, v)).join(', ')
                : '—',
          ),
          const SizedBox(height: 8),

          // R4
          _reviewRow(
            theme,
            'R4',
            'Difficulty meeting expenses',
            s04.isNotEmpty ? labelFor(_kDifficultyOptions, s04) : '—',
          ),
          const SizedBox(height: 8),

          // R5
          _reviewRow(
            theme,
            'R5',
            'How household manages high-expenditure periods',
            s05DisplayParts.isNotEmpty ? s05DisplayParts.join(', ') : '—',
          ),
        ],
      ),
    );
  }

  Widget _reviewRow(
    ThemeData theme,
    String badge,
    String question,
    String answer,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.primary.withAlpha(26),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            badge,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withAlpha(153),
                ),
              ),
              Text(
                answer,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
