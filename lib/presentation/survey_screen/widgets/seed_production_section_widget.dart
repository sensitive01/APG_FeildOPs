import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

const String kSeedProductionKey = 'M-SEED-PRODUCTION';

const List<String> _kSeedCategories = [
  'Cereals',
  'Pulses',
  'Oilseeds',
  'Millets',
  'Vegetables',
  'Spices',
  'Others (Specify)',
];

const List<String> _kSeedSellingChannels = [
  'Direct to farmers',
  'Government departments',
  'Seed agencies',
  'FPO / cooperative',
  'Local market',
  'Others (Specify)',
];

class SeedRecordItem {
  final String id;
  String cropName;
  String varietyName;
  String seedType;

  SeedRecordItem({
    required this.id,
    this.cropName = '',
    this.varietyName = '',
    this.seedType = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'crop_name': cropName,
    'variety_name': varietyName,
    'seed_type': seedType,
  };

  factory SeedRecordItem.fromJson(Map<String, dynamic> json) {
    return SeedRecordItem(
      id: (json['id'] as String?) ?? UniqueKey().toString(),
      cropName: (json['crop_name'] as String?) ?? '',
      varietyName: (json['variety_name'] as String?) ?? '',
      seedType: (json['seed_type'] as String?) ?? '',
    );
  }
}

class SeedProductionSectionWidget extends StatefulWidget {
  final Map<String, dynamic> initialAnswers;
  final bool isReadOnly;
  final ValueChanged<Map<String, dynamic>>? onDataChanged;

  const SeedProductionSectionWidget({
    super.key,
    required this.initialAnswers,
    this.isReadOnly = false,
    this.onDataChanged,
  });

  @override
  State<SeedProductionSectionWidget> createState() =>
      SeedProductionSectionWidgetState();
}

class SeedProductionSectionWidgetState
    extends State<SeedProductionSectionWidget> {
  String? _m1ProducesSeed; // Yes / No
  final Set<String> _m2Categories = {};
  final TextEditingController _m2CategoryOtherCtrl = TextEditingController();
  List<SeedRecordItem> _seedRecords = [];
  final Set<String> _m2bChannels = {};
  final TextEditingController _m2bOtherCtrl = TextEditingController();
  String? _m3ReceivedTraining; // Yes / No
  String? _m4InterestedTraining; // Yes / No / Not sure

  final Map<String, TextEditingController> _cropControllers = {};
  final Map<String, TextEditingController> _varietyControllers = {};
  final Map<String, TextEditingController> _seedTypeControllers = {};

  bool get _showDetails => _m1ProducesSeed == 'Yes';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  TextEditingController _ctrlFor(
    Map<String, TextEditingController> map,
    String id,
    String initialText,
  ) {
    final existing = map[id];
    if (existing != null) return existing;
    final ctrl = TextEditingController(text: initialText);
    map[id] = ctrl;
    return ctrl;
  }

  void _loadInitialData() {
    final saved = widget.initialAnswers[kSeedProductionKey];
    Map<String, dynamic> map = {};
    if (saved is Map) {
      map = Map<String, dynamic>.from(saved);
    } else if (saved is String && saved.isNotEmpty) {
      try {
        final decoded = jsonDecode(saved);
        if (decoded is Map) map = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    } else {
      map = widget.initialAnswers;
    }

    _m1ProducesSeed = map['M1_produces_seed']?.toString();

    _m2Categories.clear();
    if (map['M2_categories'] is List) {
      _m2Categories.addAll(
        (map['M2_categories'] as List).map((e) {
          final s = e.toString();
          return s.toLowerCase().startsWith('other') ? 'Others (Specify)' : s;
        }),
      );
    }
    _m2CategoryOtherCtrl.text = map['M2_category_other']?.toString() ?? '';

    _seedRecords = [];
    if (map['M2_seed_records'] is List) {
      for (final item in map['M2_seed_records'] as List) {
        if (item is Map) {
          _seedRecords.add(
            SeedRecordItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    if (_seedRecords.isEmpty) {
      _seedRecords.add(SeedRecordItem(id: UniqueKey().toString()));
    }

    _m2bChannels.clear();
    if (map['M2b_selling_channels'] is List) {
      _m2bChannels.addAll(
        (map['M2b_selling_channels'] as List).map((e) => e.toString()),
      );
    }
    _m2bOtherCtrl.text = map['M2b_other']?.toString() ?? '';

    _m3ReceivedTraining = map['M3_received_training']?.toString();
    _m4InterestedTraining = map['M4_interested_training']?.toString();
  }

  @override
  void dispose() {
    _m2CategoryOtherCtrl.dispose();
    _m2bOtherCtrl.dispose();
    for (final c in _cropControllers.values) {
      c.dispose();
    }
    for (final c in _varietyControllers.values) {
      c.dispose();
    }
    for (final c in _seedTypeControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'M1_produces_seed': _m1ProducesSeed,
      'M2_categories': _m2Categories.toList(),
      'M2_category_other': _m2CategoryOtherCtrl.text.trim(),
      'M2_seed_records': _seedRecords.map((r) => r.toJson()).toList(),
      'M2b_selling_channels': _m2bChannels.toList(),
      'M2b_other': _m2bOtherCtrl.text.trim(),
      'M3_received_training': _m3ReceivedTraining,
      'M4_interested_training': _m4InterestedTraining,
    };
  }

  void _emitChanged() {
    if (widget.isReadOnly) return;
    widget.onDataChanged?.call({kSeedProductionKey: _buildPayload()});
  }

  void saveData() {
    _emitChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withAlpha(60)),
          ),
          child: Row(
            children: [
              const Icon(Icons.grass_rounded, color: AppTheme.primary, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'M. Seed Production',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Record seed production enterprise, crops/varieties, selling channels, and training needs.',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Main Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // M1
                Text(
                  'M1. Do you produce or sell seeds as an enterprise?',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['Yes', 'No'].map((opt) {
                    final isSel = _m1ProducesSeed == opt;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ChoiceChip(
                        label: Text(opt),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  _m1ProducesSeed = val ? opt : null;
                                  _emitChanged();
                                });
                              },
                      ),
                    );
                  }).toList(),
                ),

                if (_showDetails) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),

                  // M2 Categories
                  Text(
                    'M2. Which seeds do you produce or sell?',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select all applicable categories.',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _kSeedCategories.map((cat) {
                      final isSel = _m2Categories.contains(cat);
                      return FilterChip(
                        label: Text(cat),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  if (val) {
                                    _m2Categories.add(cat);
                                  } else {
                                    _m2Categories.remove(cat);
                                  }
                                  _emitChanged();
                                });
                              },
                      );
                    }).toList(),
                  ),
                  if (_m2Categories.contains('Others (Specify)'))
                    _buildOtherField(
                      _m2CategoryOtherCtrl,
                      'Specify other seed category',
                    ),

                  const SizedBox(height: 18),
                  Text(
                    'Specific crop / variety / seed name',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Allow multiple crop and variety records.',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ..._seedRecords.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final rec = entry.value;
                    return _buildSeedRecordCard(theme, idx, rec);
                  }),

                  if (!widget.isReadOnly)
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _seedRecords.add(
                            SeedRecordItem(id: UniqueKey().toString()),
                          );
                          _emitChanged();
                        });
                      },
                      icon: const Icon(Icons.add, color: AppTheme.primary),
                      label: Text(
                        'Add Another Seed Record',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        side: const BorderSide(color: AppTheme.primary),
                      ),
                    ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),

                  // M2(b) Selling Channels
                  Text(
                    'M2(b). Through which channels do you sell your seeds?',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select all applicable options.',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _kSeedSellingChannels.map((ch) {
                      final isSel = _m2bChannels.contains(ch);
                      return FilterChip(
                        label: Text(ch),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  if (val) {
                                    _m2bChannels.add(ch);
                                  } else {
                                    _m2bChannels.remove(ch);
                                  }
                                  _emitChanged();
                                });
                              },
                      );
                    }).toList(),
                  ),
                  if (_m2bChannels.contains('Others (Specify)'))
                    _buildOtherField(
                      _m2bOtherCtrl,
                      'Specify other selling channel',
                    ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),

                  // M3
                  Text(
                    'M3. Have you received training on seed production?',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: ['Yes', 'No'].map((opt) {
                      final isSel = _m3ReceivedTraining == opt;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ChoiceChip(
                          label: Text(opt),
                          selected: isSel,
                          selectedColor: AppTheme.primaryContainer,
                          onSelected: widget.isReadOnly
                              ? null
                              : (val) {
                                  setState(() {
                                    _m3ReceivedTraining = val ? opt : null;
                                    _emitChanged();
                                  });
                                },
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),

                  // M4
                  Text(
                    'M4. Are you interested in receiving training on seed production?',
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: ['Yes', 'No', 'Not sure'].map((opt) {
                      final isSel = _m4InterestedTraining == opt;
                      return ChoiceChip(
                        label: Text(opt),
                        selected: isSel,
                        selectedColor: AppTheme.primaryContainer,
                        onSelected: widget.isReadOnly
                            ? null
                            : (val) {
                                setState(() {
                                  _m4InterestedTraining = val ? opt : null;
                                  _emitChanged();
                                });
                              },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtherField(TextEditingController ctrl, String hint) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextFormField(
        controller: ctrl,
        enabled: !widget.isReadOnly,
        decoration: InputDecoration(
          hintText: hint,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          isDense: true,
        ),
        onChanged: (_) => _emitChanged(),
      ),
    );
  }

  Widget _buildSeedRecordCard(
    ThemeData theme,
    int index,
    SeedRecordItem rec,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Seed record ${index + 1}',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              if (_seedRecords.length > 1 && !widget.isReadOnly)
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                    size: 18,
                  ),
                  tooltip: 'Remove',
                  onPressed: () {
                    setState(() {
                      _seedRecords.removeAt(index);
                      _emitChanged();
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey('seed_crop_${rec.id}'),
            controller: _ctrlFor(_cropControllers, rec.id, rec.cropName),
            enabled: !widget.isReadOnly,
            decoration: InputDecoration(
              hintText: 'Crop name',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              isDense: true,
            ),
            onChanged: (v) {
              rec.cropName = v.trim();
              _emitChanged();
            },
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey('seed_variety_${rec.id}'),
            controller: _ctrlFor(
              _varietyControllers,
              rec.id,
              rec.varietyName,
            ),
            enabled: !widget.isReadOnly,
            decoration: InputDecoration(
              hintText: 'Variety name',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              isDense: true,
            ),
            onChanged: (v) {
              rec.varietyName = v.trim();
              _emitChanged();
            },
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey('seed_type_${rec.id}'),
            controller: _ctrlFor(_seedTypeControllers, rec.id, rec.seedType),
            enabled: !widget.isReadOnly,
            decoration: InputDecoration(
              hintText: 'Seed type / class, if known',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              isDense: true,
            ),
            onChanged: (v) {
              rec.seedType = v.trim();
              _emitChanged();
            },
          ),
        ],
      ),
    );
  }
}
