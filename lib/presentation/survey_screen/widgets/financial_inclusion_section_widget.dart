import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';

const String kFinancialInclusionKey = 'P-FINANCIAL-INCLUSION';

class _InsuranceClaimItem {
  String insuranceType;
  String claimStatus;
  String amount;
  String year;

  _InsuranceClaimItem({
    this.insuranceType = '',
    this.claimStatus = 'Pending',
    this.amount = '',
    this.year = '',
  });

  factory _InsuranceClaimItem.fromJson(Map<String, dynamic> m) =>
      _InsuranceClaimItem(
        insuranceType: m['insurance_type']?.toString() ?? '',
        claimStatus: m['claim_status']?.toString() ?? 'Pending',
        amount: m['amount']?.toString() ?? '',
        year: m['year']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
    'insurance_type': insuranceType,
    'claim_status': claimStatus,
    'amount': amount,
    'year': year,
  };
}

class FinancialInclusionSectionWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<Map<String, dynamic>> onAnswer;
  final bool isReadOnly;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  const FinancialInclusionSectionWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
    this.onNext,
    this.onPrevious,
  });

  @override
  State<FinancialInclusionSectionWidget> createState() =>
      _FinancialInclusionSectionWidgetState();
}

class _FinancialInclusionSectionWidgetState
    extends State<FinancialInclusionSectionWidget> {
  String _p1BankAccount = '';
  final List<String> _p11AccountTypes = [];
  String _p11Other = '';
  String _p12DbtUsed = '';

  String _p2LoanAvailed = '';
  final List<String> _p21Sources = [];
  String _p21Other = '';
  final List<String> _p22Purposes = [];
  String _p22Other = '';
  String _p23RepaymentStatus = '';
  String _p24RequireCredit = '';

  String _p3KccStatus = '';
  String _p31KccUsed = '';

  final List<String> _p4InsuranceTypes = [];
  String _p4Other = '';
  final Map<String, String> _p41InsuranceStatus = {};

  String _p5DigitalPayments = '';
  String _p6BankDistance = '';
  final List<String> _p7Difficulties = [];
  String _p7Other = '';

  String _p8LoanSufficient = '';
  String _p9LivelihoodImpact = '';
  final List<String> _p10SupportRequired = [];
  String _p10Other = '';

  String _p11RepayDifficulty = '';
  final List<String> _p111RepayReasons = [];
  String _p111Other = '';

  String _p12ClaimReceived = '';
  final List<_InsuranceClaimItem> _p121Claims = [];
  final List<String> _p122NotReceivedReasons = [];
  String _p122Other = '';

  final _p11OtherCtrl = TextEditingController();
  final _p21OtherCtrl = TextEditingController();
  final _p22OtherCtrl = TextEditingController();
  final _p4OtherCtrl = TextEditingController();
  final _p7OtherCtrl = TextEditingController();
  final _p10OtherCtrl = TextEditingController();
  final _p111OtherCtrl = TextEditingController();
  final _p122OtherCtrl = TextEditingController();
  Map<String, dynamic>? _lastEmittedPayload;

  @override
  void initState() {
    super.initState();
    _loadFromAnswer(widget.answer);
  }

  @override
  void didUpdateWidget(covariant FinancialInclusionSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.answer != widget.answer &&
        !identical(widget.answer, _lastEmittedPayload)) {
      _loadFromAnswer(widget.answer);
    }
  }

  @override
  void dispose() {
    _p11OtherCtrl.dispose();
    _p21OtherCtrl.dispose();
    _p22OtherCtrl.dispose();
    _p7OtherCtrl.dispose();
    _p10OtherCtrl.dispose();
    _p111OtherCtrl.dispose();
    _p122OtherCtrl.dispose();
    super.dispose();
  }

  void _loadFromAnswer(dynamic raw) {
    if (raw is! Map) return;
    final m = Map<String, dynamic>.from(raw);
    List<String> normOtherList(dynamic rawList) => (rawList as List? ?? [])
        .map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        })
        .toList();

    _p1BankAccount = m['p1_bank_account']?.toString() ?? '';
    _p11AccountTypes
      ..clear()
      ..addAll(normOtherList(m['p1_1_account_types']));
    _p11Other = m['p1_1_other']?.toString() ?? '';
    _p11OtherCtrl.text = _p11Other;
    _p12DbtUsed = m['p1_2_dbt_used']?.toString() ?? '';

    _p2LoanAvailed = m['p2_loan_availed']?.toString() ?? '';
    _p21Sources
      ..clear()
      ..addAll(normOtherList(m['p2_1_sources']));
    _p21Other = m['p2_1_other']?.toString() ?? '';
    _p21OtherCtrl.text = _p21Other;
    _p22Purposes
      ..clear()
      ..addAll(normOtherList(m['p2_2_purposes']));
    _p22Other = m['p2_2_other']?.toString() ?? '';
    _p22OtherCtrl.text = _p22Other;
    _p23RepaymentStatus = m['p2_3_repayment_status']?.toString() ?? '';
    _p24RequireCredit = m['p2_4_require_credit']?.toString() ?? '';

    _p3KccStatus = m['p3_kcc_status']?.toString() ?? '';
    _p31KccUsed = m['p3_1_kcc_used']?.toString() ?? '';

    _p4InsuranceTypes
      ..clear()
      ..addAll(normOtherList(m['p4_insurance_types']));
    _p4Other = m['p4_other']?.toString() ?? '';
    _p4OtherCtrl.text = _p4Other;
    _p41InsuranceStatus.clear();
    if (m['p4_1_insurance_status'] is Map) {
      (m['p4_1_insurance_status'] as Map).forEach((k, v) {
        final keyStr = k.toString().toLowerCase().startsWith('other')
            ? 'Others (Specify)'
            : k.toString();
        _p41InsuranceStatus[keyStr] = v.toString();
      });
    }

    _p5DigitalPayments = m['p5_digital_payments']?.toString() ?? '';
    _p6BankDistance = m['p6_bank_distance']?.toString() ?? '';
    _p7Difficulties
      ..clear()
      ..addAll(normOtherList(m['p7_difficulties']));
    _p7Other = m['p7_other']?.toString() ?? '';
    _p7OtherCtrl.text = _p7Other;

    _p8LoanSufficient = m['p8_loan_sufficient']?.toString() ?? '';
    _p9LivelihoodImpact = m['p9_livelihood_impact']?.toString() ?? '';
    _p10SupportRequired
      ..clear()
      ..addAll(normOtherList(m['p10_support_required']));
    _p10Other = m['p10_other']?.toString() ?? '';
    _p10OtherCtrl.text = _p10Other;

    _p11RepayDifficulty = m['p11_repay_difficulty']?.toString() ?? '';
    _p111RepayReasons
      ..clear()
      ..addAll(normOtherList(m['p11_1_repay_reasons']));
    _p111Other = m['p11_1_other']?.toString() ?? '';
    _p111OtherCtrl.text = _p111Other;

    _p12ClaimReceived = m['p12_claim_received']?.toString() ?? '';
    _p121Claims.clear();
    for (final item in (m['p12_1_claims'] as List? ?? [])) {
      if (item is Map) {
        _p121Claims.add(_InsuranceClaimItem.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    _p122NotReceivedReasons
      ..clear()
      ..addAll(normOtherList(m['p12_2_not_received_reasons']));
    _p122Other = m['p12_2_other']?.toString() ?? '';
    _p122OtherCtrl.text = _p122Other;
  }

  void _emit() {
    final payload = {
      'p1_bank_account': _p1BankAccount,
      if (_p1BankAccount == 'Yes') ...{
        'p1_1_account_types': List<String>.from(_p11AccountTypes),
        if (_p11AccountTypes.contains('Others (Specify)'))
          'p1_1_other': _p11Other,
        'p1_2_dbt_used': _p12DbtUsed,
      },
      'p2_loan_availed': _p2LoanAvailed,
      if (_p2LoanAvailed == 'Yes') ...{
        'p2_1_sources': List<String>.from(_p21Sources),
        if (_p21Sources.contains('Others (Specify)')) 'p2_1_other': _p21Other,
        'p2_2_purposes': List<String>.from(_p22Purposes),
        if (_p22Purposes.contains('Others (Specify)')) 'p2_2_other': _p22Other,
        'p2_3_repayment_status': _p23RepaymentStatus,
        'p8_loan_sufficient': _p8LoanSufficient,
        'p9_livelihood_impact': _p9LivelihoodImpact,
        'p11_repay_difficulty': _p11RepayDifficulty,
        if (_p11RepayDifficulty == 'Yes') ...{
          'p11_1_repay_reasons': List<String>.from(_p111RepayReasons),
          if (_p111RepayReasons.contains('Others (Specify)'))
            'p11_1_other': _p111Other,
        },
      },
      if (_p2LoanAvailed == 'No') 'p2_4_require_credit': _p24RequireCredit,
      'p3_kcc_status': _p3KccStatus,
      if (_p3KccStatus == 'Have KCC') 'p3_1_kcc_used': _p31KccUsed,
      'p4_insurance_types': List<String>.from(_p4InsuranceTypes),
      if (_p4InsuranceTypes.contains('Others (Specify)')) 'p4_other': _p4Other,
      'p4_1_insurance_status': Map<String, String>.from(_p41InsuranceStatus),
      'p5_digital_payments': _p5DigitalPayments,
      'p6_bank_distance': _p6BankDistance,
      'p7_difficulties': List<String>.from(_p7Difficulties),
      if (_p7Difficulties.contains('Others (Specify)')) 'p7_other': _p7Other,
      'p10_support_required': List<String>.from(_p10SupportRequired),
      if (_p10SupportRequired.contains('Others (Specify)'))
        'p10_other': _p10Other,
      'p12_claim_received': _p12ClaimReceived,
      if (_p12ClaimReceived == 'Yes')
        'p12_1_claims': _p121Claims.map((c) => c.toJson()).toList(),
      'p12_2_not_received_reasons': List<String>.from(_p122NotReceivedReasons),
      if (_p122NotReceivedReasons.contains('Others (Specify)'))
        'p12_2_other': _p122Other,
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
    int? maxSelect,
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
                      if (exclusiveOption != null && opt == exclusiveOption) {
                        selectedList
                          ..clear()
                          ..add(opt);
                      } else {
                        if (exclusiveOption != null) {
                          selectedList.remove(exclusiveOption);
                        }
                        if (maxSelect != null && selectedList.length >= maxSelect) {
                          return;
                        }
                        if (!selectedList.contains(opt)) selectedList.add(opt);
                      }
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

  Widget _card(String code, String title, Widget child, {String? hint}) {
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
    final activeInsTypes =
        _p4InsuranceTypes.where((t) => t != 'None').toList();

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
          child: Text(
            'Section P: Financial Inclusion & Access',
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
        ),
        _card(
          'P1',
          'Does any household member have a bank account?',
          _singleChips(['Yes', 'No'], _p1BankAccount, (v) => _p1BankAccount = v),
        ),
        if (_p1BankAccount == 'Yes') ...[
          _card(
            'P1.1',
            'Type of bank account',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _multiChips(
                  ['Savings', 'Jan-Dhan', 'Current', 'Joint', 'Others (Specify)'],
                  _p11AccountTypes,
                ),
                if (_p11AccountTypes.contains('Others (Specify)')) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _p11OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(
                      labelText: 'Specify account type',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) {
                      _p11Other = v;
                      _emit();
                    },
                  ),
                ],
              ],
            ),
          ),
          _card(
            'P1.2',
            'Is the bank account used to receive government benefits (DBT)?',
            _singleChips(
              ['Yes', 'No', "Don't know"],
              _p12DbtUsed,
              (v) => _p12DbtUsed = v,
            ),
          ),
        ],
        _card(
          'P2',
          'Has any household member availed a loan or credit during the last 3 years?',
          _singleChips(['Yes', 'No'], _p2LoanAvailed, (v) => _p2LoanAvailed = v),
        ),
        if (_p2LoanAvailed == 'Yes') ...[
          _card(
            'P2.1',
            'Main source(s) of credit',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _multiChips([
                  'Commercial Bank',
                  'Regional Rural Bank (RRB)',
                  'Cooperative Bank',
                  'SHG',
                  'Microfinance Institution (MFI)',
                  'KCC',
                  'Moneylender',
                  'Family/Friends',
                  'Others (Specify)',
                ], _p21Sources),
                if (_p21Sources.contains('Others (Specify)')) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _p21OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(
                      labelText: 'Specify other credit source',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) {
                      _p21Other = v;
                      _emit();
                    },
                  ),
                ],
              ],
            ),
          ),
          _card(
            'P2.2',
            'Purpose of latest loan',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _multiChips([
                  'Crop production',
                  'Horticulture',
                  'Livestock',
                  'Fishery',
                  'Farm machinery/equipment',
                  'Irrigation',
                  'Processing/value addition',
                  'Agri-enterprise/business',
                  'Housing',
                  'Education',
                  'Health',
                  'Household consumption',
                  'Others (Specify)',
                ], _p22Purposes),
                if (_p22Purposes.contains('Others (Specify)')) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _p22OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(
                      labelText: 'Specify other loan purpose',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) {
                      _p22Other = v;
                      _emit();
                    },
                  ),
                ],
              ],
            ),
          ),
          _card(
            'P2.3',
            'Repayment status of latest loan',
            _singleChips([
              'Fully repaid',
              'Repaying on time',
              'Delayed/Overdue',
              'Unable to repay/Defaulted',
              'Repayment not yet due',
            ], _p23RepaymentStatus, (v) => _p23RepaymentStatus = v),
          ),
          _card(
            'P8',
            'Was the loan amount sufficient for the intended activity?',
            _singleChips(
              ['Fully sufficient', 'Partly sufficient', 'Not sufficient'],
              _p8LoanSufficient,
              (v) => _p8LoanSufficient = v,
            ),
          ),
          _card(
            'P9',
            'Has access to credit helped improve household livelihood or income?',
            _singleChips([
              'Significantly improved',
              'Improved to some extent',
              'No improvement',
              'Livelihood/income declined',
              'Not sure',
            ], _p9LivelihoodImpact, (v) => _p9LivelihoodImpact = v),
          ),
          _card(
            'P11',
            'Has the household faced difficulty in repaying any loan during the last 3 years?',
            _singleChips(
              ['Yes', 'No', 'Not applicable'],
              _p11RepayDifficulty,
              (v) => _p11RepayDifficulty = v,
            ),
          ),
          if (_p11RepayDifficulty == 'Yes')
            _card(
              'P11.1',
              'Main reasons for difficulty in loan repayment',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _multiChips([
                    'Crop failure',
                    'Low market price',
                    'Livestock loss/disease',
                    'Low household income',
                    'High interest burden',
                    'Natural calamity',
                    'Others (Specify)',
                  ], _p111RepayReasons),
                  if (_p111RepayReasons.contains('Others (Specify)')) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _p111OtherCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(
                        labelText: 'Specify other reason',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) {
                        _p111Other = v;
                        _emit();
                      },
                    ),
                  ],
                ],
              ),
            ),
        ],
        if (_p2LoanAvailed == 'No')
          _card(
            'P2.4',
            'Does the household require credit for agriculture or other livelihood activities?',
            _singleChips(
              ['Yes', 'No', 'Maybe'],
              _p24RequireCredit,
              (v) => _p24RequireCredit = v,
            ),
          ),
        _card(
          'P3',
          "What is the household's Kisan Credit Card (KCC) status?",
          _singleChips([
            'Have KCC',
            'Applied - awaiting decision',
            'Application rejected',
            'Not applied',
            'Not aware of KCC',
            'Not applicable',
          ], _p3KccStatus, (v) => _p3KccStatus = v),
        ),
        if (_p3KccStatus == 'Have KCC')
          _card(
            'P3.1',
            'Is the KCC currently being used?',
            _singleChips(
              ['Yes', 'No', 'Occasionally'],
              _p31KccUsed,
              (v) => _p31KccUsed = v,
            ),
          ),
        _card(
          'P4',
          'Which types of insurance coverage are available to household members?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips(
                ['Crop', 'Livestock', 'Health', 'Life', 'Accident', 'Others (Specify)', 'None'],
                _p4InsuranceTypes,
                exclusiveOption: 'None',
              ),
              if (_p4InsuranceTypes.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _p4OtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify other insurance type',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _p4Other = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
          hint: 'None is exclusive.',
        ),
        if (activeInsTypes.isNotEmpty)
          _card(
            'P4.1',
            'Current status of insurance coverage',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: activeInsTypes.map((ins) {
                final curr = _p41InsuranceStatus[ins] ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ins,
                        style: GoogleFonts.manrope(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _singleChips(
                        ['Active', 'Expired', 'Previously covered', "Don't know"],
                        curr,
                        (v) => _p41InsuranceStatus[ins] = v,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        _card(
          'P5',
          'How frequently does the household use digital payment services (UPI/BHIM/GPay/PhonePe)?',
          _singleChips([
            'Regularly',
            'Occasionally',
            'Never',
            'Not aware of digital payments',
          ], _p5DigitalPayments, (v) => _p5DigitalPayments = v),
        ),
        _card(
          'P6',
          'Distance to the nearest banking facility used by the household',
          _singleChips([
            'Less than 5 km',
            '5-10 km',
            '10-20 km',
            'More than 20 km',
          ], _p6BankDistance, (v) => _p6BankDistance = v),
        ),
        _card(
          'P7',
          'Major difficulties faced in accessing banking or credit services',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips([
                'Distance/transport',
                'Lack of documents',
                'Lack of collateral/security',
                'High interest rate',
                'Complicated procedures',
                'Lack of awareness',
                'Poor network/internet',
                'Banking facility unavailable',
                'Lack of official assistance',
                'Others (Specify)',
              ], _p7Difficulties, exclusiveOption: 'No difficulty'),
              if (_p7Difficulties.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _p7OtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify other difficulty',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _p7Other = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
        ),
        _card(
          'P10',
          'What type of financial support is required to improve household livelihood?',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _multiChips([
                'Crop production loan',
                'Livestock/fishery loan',
                'Farm machinery loan',
                'Irrigation investment',
                'Processing/value addition',
                'Small enterprise/business loan',
                'Working capital',
                'Insurance support',
                'SHG/FPO credit linkage',
                'Financial literacy/guidance',
                'Others (Specify)',
              ], _p10SupportRequired, maxSelect: 3),
              if (_p10SupportRequired.contains('Others (Specify)')) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _p10OtherCtrl,
                  readOnly: widget.isReadOnly,
                  decoration: const InputDecoration(
                    labelText: 'Specify other financial support',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) {
                    _p10Other = v;
                    _emit();
                  },
                ),
              ],
            ],
          ),
          hint: 'Select up to 3 priority choices (${_p10SupportRequired.length}/3 selected).',
        ),
        _card(
          'P12',
          'Has any household member received an insurance claim during the last 3 years?',
          _singleChips(
            ['Yes', 'No', 'Not applicable'],
            _p12ClaimReceived,
            (v) => _p12ClaimReceived = v,
          ),
        ),
        if (_p12ClaimReceived == 'Yes')
          _card(
            'P12.1',
            'Details of insurance claim(s)',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ..._p121Claims.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final claim = entry.value;
                  return Container(
                    key: ObjectKey(claim),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Claim #${idx + 1}',
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (!widget.isReadOnly)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18),
                                onPressed: () {
                                  setState(() => _p121Claims.removeAt(idx));
                                  _emit();
                                },
                              ),
                          ],
                        ),
                        TextFormField(
                          initialValue: claim.insuranceType,
                          readOnly: widget.isReadOnly,
                          decoration: const InputDecoration(
                            labelText: 'Insurance type',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (v) {
                            claim.insuranceType = v;
                            _emit();
                          },
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: ['Received', 'Pending', 'Rejected']
                                        .contains(claim.claimStatus)
                                    ? claim.claimStatus
                                    : 'Pending',
                                decoration: const InputDecoration(
                                  labelText: 'Status',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                items: ['Received', 'Pending', 'Rejected']
                                    .map((s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(
                                            s,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 13),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: widget.isReadOnly
                                    ? null
                                    : (v) {
                                        if (v != null) {
                                          setState(() => claim.claimStatus = v);
                                          _emit();
                                        }
                                      },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                initialValue: claim.amount,
                                readOnly: widget.isReadOnly,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Amount (₹)',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (v) {
                                  claim.amount = v;
                                  _emit();
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                initialValue: claim.year,
                                readOnly: widget.isReadOnly,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Year',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (v) {
                                  claim.year = v;
                                  _emit();
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                if (!widget.isReadOnly)
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() => _p121Claims.add(_InsuranceClaimItem()));
                      _emit();
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Insurance Claim'),
                  ),
              ],
            ),
          ),
        if (_p12ClaimReceived == 'No' ||
            _p121Claims.any((c) => c.claimStatus != 'Received'))
          _card(
            'P12.2',
            'If a claim was not received, what was the main reason?',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _multiChips([
                  'Claim not filed',
                  'Application pending',
                  'Rejected',
                  'Lack of documents',
                  'Unaware of claim procedure',
                  'Others (Specify)',
                ], _p122NotReceivedReasons),
                if (_p122NotReceivedReasons.contains('Others (Specify)')) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _p122OtherCtrl,
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(
                      labelText: 'Specify other reason',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) {
                      _p122Other = v;
                      _emit();
                    },
                  ),
                ],
              ],
            ),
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
