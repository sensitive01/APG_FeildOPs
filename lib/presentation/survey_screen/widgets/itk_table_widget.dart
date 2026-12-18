import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/utils/media_capture_helper.dart';
import '../../../theme/app_theme.dart';

/// A dynamic table widget for I-07 (ITK — Indigenous Technical Knowledge).
///
/// Columns: S. No. | ITK Practice | Purpose/Use | Materials Used
///
/// The answer value is a JSON-encoded List of objects:
/// [{"itk_practice":"...","purpose_use":"...","materials_used":"..."}]
///
/// Pass [answer] (the current stored value) and [onAnswer] to wire into the
/// survey answer flow.
const String kItkHoldersDocsKey = 'H-ITK-HOLDERS-DOCS';

class ItkTableWidget extends StatefulWidget {
  final dynamic answer;
  final ValueChanged<dynamic> onAnswer;
  final bool isReadOnly;
  final Map<String, dynamic>? allAnswers;
  final void Function(String key, dynamic value)? onSaveKey;

  const ItkTableWidget({
    super.key,
    required this.answer,
    required this.onAnswer,
    this.isReadOnly = false,
    this.allAnswers,
    this.onSaveKey,
  });

  @override
  State<ItkTableWidget> createState() => _ItkTableWidgetState();
}

class _ItkTableRow {
  final TextEditingController itkPractice;
  final TextEditingController localName;
  final TextEditingController purposeUse;
  final TextEditingController materialsUsed;

  _ItkTableRow({
    String itkPractice = '',
    String localName = '',
    String purposeUse = '',
    String materialsUsed = '',
  }) : itkPractice = TextEditingController(text: itkPractice),
       localName = TextEditingController(text: localName),
       purposeUse = TextEditingController(text: purposeUse),
       materialsUsed = TextEditingController(text: materialsUsed);

  void dispose() {
    itkPractice.dispose();
    localName.dispose();
    purposeUse.dispose();
    materialsUsed.dispose();
  }
}

class _ItkTableWidgetState extends State<ItkTableWidget> {
  final List<_ItkTableRow> _rows = [];

  // ── H7–H9 Traditional Knowledge Holders & Documentation ───────────────────
  final List<Map<String, dynamic>> _knowledgeHolders = [];
  bool? _hasWrittenDocs;
  final Set<String> _docFormats = {};
  String _docAttachmentRef = '';
  final Set<String> _preservationSupport = {};

  @override
  void initState() {
    super.initState();
    _initFromAnswer(widget.answer);
    if (_rows.isEmpty) {
      _rows.add(_ItkTableRow());
    }
    _loadH7toH9();
  }

  void _loadH7toH9() {
    final raw = widget.allAnswers?[kItkHoldersDocsKey];
    Map<String, dynamic> data = {};
    if (raw is Map) {
      data = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    _knowledgeHolders.clear();
    if (data['knowledge_holders'] is List) {
      for (final h in data['knowledge_holders']) {
        if (h is Map) _knowledgeHolders.add(Map<String, dynamic>.from(h));
      }
    }
    _hasWrittenDocs = data['has_written_docs'] as bool?;
    _docFormats.clear();
    if (data['doc_formats'] is List) {
      _docFormats.addAll((data['doc_formats'] as List).map((e) => e.toString()));
    }
    _docAttachmentRef = (data['doc_attachment_ref'] as String?) ?? '';
    _preservationSupport.clear();
    if (data['preservation_support'] is List) {
      _preservationSupport.addAll((data['preservation_support'] as List).map((e) => e.toString()));
    }
  }

  void _notifyH7toH9() {
    if (widget.isReadOnly) return;
    final payload = {
      'knowledge_holders': _knowledgeHolders,
      'has_written_docs': _hasWrittenDocs,
      'doc_formats': _docFormats.toList(),
      'doc_attachment_ref': _docAttachmentRef,
      'preservation_support': _preservationSupport.toList(),
    };
    widget.onSaveKey?.call(kItkHoldersDocsKey, payload);
    if (widget.allAnswers != null) {
      widget.allAnswers![kItkHoldersDocsKey] = payload;
    }
  }

  @override
  void didUpdateWidget(ItkTableWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only re-init if the question changed (different answer object identity
    // from a different question load — not from our own edits).
    if (oldWidget.answer != widget.answer && widget.answer != _encodeAnswer()) {
      _disposeRows();
      _initFromAnswer(widget.answer);
      if (_rows.isEmpty) {
        _rows.add(_ItkTableRow());
      }
    }
  }

  void _initFromAnswer(dynamic answer) {
    if (answer == null) return;
    try {
      List<dynamic> parsed;
      if (answer is String && answer.isNotEmpty) {
        // Legacy plain-text value (e.g. "Ant, storage pest") — ignore, start fresh
        final trimmed = answer.trim();
        if (!trimmed.startsWith('[')) return;
        parsed = jsonDecode(trimmed) as List<dynamic>;
      } else if (answer is List) {
        parsed = answer;
      } else {
        return;
      }
      for (final item in parsed) {
        if (item is Map) {
          _rows.add(
            _ItkTableRow(
              itkPractice: (item['itk_practice'] as String?) ?? '',
              localName: (item['local_name'] as String?) ?? '',
              purposeUse: (item['purpose_use'] as String?) ?? '',
              materialsUsed: (item['materials_used'] as String?) ?? '',
            ),
          );
        }
      }
    } catch (_) {
      // Malformed — start fresh
    }
  }

  void _disposeRows() {
    for (final r in _rows) {
      r.dispose();
    }
    _rows.clear();
  }

  @override
  void dispose() {
    _disposeRows();
    super.dispose();
  }

  /// Encodes current rows to a JSON string for storage.
  String _encodeAnswer() {
    final list = _rows
        .map(
          (r) => {
            'itk_practice': r.itkPractice.text.trim(),
            'local_name': r.localName.text.trim(),
            'purpose_use': r.purposeUse.text.trim(),
            'materials_used': r.materialsUsed.text.trim(),
          },
        )
        .toList();
    return jsonEncode(list);
  }

  void _notifyAnswer() {
    widget.onAnswer(_encodeAnswer());
  }

  void _addRow() {
    setState(() {
      _rows.add(_ItkTableRow());
    });
    // No answer notification needed for adding an empty row
  }

  void _removeRow(int index) {
    setState(() {
      _rows[index].dispose();
      _rows.removeAt(index);
      if (_rows.isEmpty) {
        _rows.add(_ItkTableRow());
      }
    });
    _notifyAnswer();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final livestockMgmt = widget.allAnswers?['E-LIVESTOCK-MGMT'];
    final isLinkedFromE5 =
        livestockMgmt is Map && livestockMgmt['itk_linked'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isLinkedFromE5) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer.withAlpha(80),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.primary.withAlpha(80)),
            ),
            child: Row(
              children: [
                const Icon(Icons.link, size: 16, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Auto-linked from Section E5: Household uses Traditional / ITK parasite control. Please record the herbal/ITK practice below.',
                    style: GoogleFonts.manrope(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        // Horizontally scrollable table
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _buildTable(theme),
        ),
        const SizedBox(height: 12),
        if (!widget.isReadOnly) _buildAddRowButton(theme),
        const SizedBox(height: 20),
        _buildH7toH9Section(theme),
      ],
    );
  }

  Widget _buildTable(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.primaryContainer, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder(
          horizontalInside: BorderSide(
            color: AppTheme.primaryContainer,
            width: 1,
          ),
          verticalInside: BorderSide(
            color: AppTheme.primaryContainer,
            width: 1,
          ),
        ),
        children: [
          _buildHeaderRow(theme),
          ..._rows.asMap().entries.map((e) => _buildDataRow(theme, e.key)),
        ],
      ),
    );
  }

  TableRow _buildHeaderRow(ThemeData theme) {
    const headers = [
      'S. No.',
      'ITK Practice',
      'Local Name',
      'Purpose/Use',
      'Materials Used',
    ];
    return TableRow(
      decoration: BoxDecoration(color: AppTheme.primaryContainer),
      children: [
        ...headers.map(
          (h) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              h,
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
              textAlign: h == 'S. No.' ? TextAlign.center : TextAlign.left,
            ),
          ),
        ),
        // Delete column header (empty)
        if (!widget.isReadOnly) const SizedBox(width: 36),
      ],
    );
  }

  TableRow _buildDataRow(ThemeData theme, int index) {
    final row = _rows[index];
    final sNo = index + 1;

    return TableRow(
      decoration: BoxDecoration(
        color: index.isEven
            ? theme.colorScheme.surface
            : AppTheme.primaryContainer.withAlpha(40),
      ),
      children: [
        // S. No.
        Container(
          width: 52,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '$sNo',
            style: GoogleFonts.manrope(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
        ),
        // ITK Practice
        _buildCell(row.itkPractice, 'Enter text...'),
        // Local Name
        _buildCell(row.localName, 'Local name...'),
        // Purpose/Use
        _buildCell(row.purposeUse, 'Enter text...'),
        // Materials Used
        _buildCell(row.materialsUsed, 'Enter text...'),
        // Delete button
        if (!widget.isReadOnly)
          InkWell(
            onTap: () => _removeRow(index),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Icon(
                Icons.remove_circle_outline_rounded,
                size: 18,
                color: AppTheme.error.withAlpha(180),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCell(TextEditingController controller, String hint) {
    if (widget.isReadOnly) {
      return Container(
        width: 140,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Text(
          controller.text.isEmpty ? '—' : controller.text,
          style: GoogleFonts.manrope(
            fontSize: 13,
            color: controller.text.isEmpty
                ? Colors.grey.shade400
                : Colors.black87,
          ),
        ),
      );
    }
    return SizedBox(
      width: 140,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: TextField(
          controller: controller,
          onChanged: (_) => _notifyAnswer(),
          style: GoogleFonts.manrope(fontSize: 13, color: Colors.black87),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.manrope(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            filled: true,
            fillColor: Colors.white,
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
          ),
          maxLines: 2,
          minLines: 1,
        ),
      ),
    );
  }

  Widget _buildAddRowButton(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _addRow,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(
          'Add Row',
          style: GoogleFonts.manrope(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.primary,
          side: BorderSide(color: AppTheme.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildH7toH9Section(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'H7. Traditional Knowledge Holders',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              if (!widget.isReadOnly)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _knowledgeHolders.add({
                        'name': '',
                        'village': '',
                        'contact': '',
                        'area': '',
                        'consent': false,
                      });
                      _notifyH7toH9();
                    });
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Holder'),
                ),
            ],
          ),
          if (_knowledgeHolders.isEmpty)
            Text(
              'No traditional knowledge holders added yet.',
              style: GoogleFonts.manrope(fontSize: 12, color: Colors.grey.shade600),
            ),
          ...List.generate(_knowledgeHolders.length, (idx) {
            final h = _knowledgeHolders[idx];
            return Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Knowledge Holder #${idx + 1}',
                          style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (!widget.isReadOnly)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                          onPressed: () => setState(() {
                            _knowledgeHolders.removeAt(idx);
                            _notifyH7toH9();
                          }),
                        ),
                    ],
                  ),
                  TextFormField(
                    initialValue: h['name']?.toString() ?? '',
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(labelText: 'Holder Name', isDense: true, border: OutlineInputBorder()),
                    onChanged: (v) {
                      h['name'] = v;
                      _notifyH7toH9();
                    },
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: h['village']?.toString() ?? '',
                          readOnly: widget.isReadOnly,
                          decoration: const InputDecoration(labelText: 'Village', isDense: true, border: OutlineInputBorder()),
                          onChanged: (v) {
                            h['village'] = v;
                            _notifyH7toH9();
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextFormField(
                          initialValue: h['contact']?.toString() ?? '',
                          readOnly: widget.isReadOnly,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Contact No.', isDense: true, border: OutlineInputBorder()),
                          onChanged: (v) {
                            h['contact'] = v;
                            _notifyH7toH9();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    initialValue: h['area']?.toString() ?? '',
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(labelText: 'Area of Knowledge (e.g. herbal medicine, seed storage)', isDense: true, border: OutlineInputBorder()),
                    onChanged: (v) {
                      h['area'] = v;
                      _notifyH7toH9();
                    },
                  ),
                  Material(
                    color: Colors.transparent,
                    child: CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: h['consent'] as bool? ?? false,
                      onChanged: widget.isReadOnly
                          ? null
                          : (v) {
                              setState(() => h['consent'] = v ?? false);
                              _notifyH7toH9();
                            },
                      title: Text(
                        'Consent given to record & acknowledge knowledge',
                        style: GoogleFonts.manrope(fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 14),
          Text(
            'H8. Is written documentation of ITK practices available?',
            style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ChoiceChip(
                label: const Text('Yes'),
                selected: _hasWrittenDocs == true,
                selectedColor: AppTheme.primaryContainer,
                onSelected: widget.isReadOnly
                    ? null
                    : (_) {
                        setState(() => _hasWrittenDocs = true);
                        _notifyH7toH9();
                      },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('No'),
                selected: _hasWrittenDocs == false,
                selectedColor: AppTheme.primaryContainer,
                onSelected: widget.isReadOnly
                    ? null
                    : (_) {
                        setState(() => _hasWrittenDocs = false);
                        _notifyH7toH9();
                      },
              ),
            ],
          ),
          if (_hasWrittenDocs == true) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ['Booklet', 'Handwritten notes', 'Community records', 'Photos / Videos'].map((fmt) {
                return FilterChip(
                  label: Text(fmt, style: GoogleFonts.manrope(fontSize: 11)),
                  selected: _docFormats.contains(fmt),
                  selectedColor: AppTheme.primaryContainer,
                  onSelected: widget.isReadOnly
                      ? null
                      : (v) {
                          setState(() {
                            if (v) {
                              _docFormats.add(fmt);
                            } else {
                              _docFormats.remove(fmt);
                            }
                          });
                          _notifyH7toH9();
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: widget.isReadOnly
                      ? null
                      : () async {
                          final path = await MediaCaptureHelper.pickImagePath(
                            context,
                            fallbackPrefix: 'itk_doc',
                            existingRef: _docAttachmentRef,
                          );
                          if (!mounted || path == null) return;
                          setState(() => _docAttachmentRef = path);
                          _notifyH7toH9();
                        },
                  icon: Icon(
                    _docAttachmentRef.isNotEmpty
                        ? Icons.check_circle_outline
                        : Icons.attach_file_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _docAttachmentRef.isNotEmpty
                        ? 'Attachment Saved Offline'
                        : 'Attach Photo / Document (Optional)',
                    style: GoogleFonts.manrope(fontSize: 11.5),
                  ),
                ),
                if (_docAttachmentRef.isNotEmpty && !widget.isReadOnly) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    tooltip: 'Remove attachment',
                    onPressed: () {
                      setState(() => _docAttachmentRef = '');
                      _notifyH7toH9();
                    },
                  ),
                ],
              ],
            ),
            if (_docAttachmentRef.isNotEmpty)
              MediaCaptureHelper.buildPhotoPreview(
                context,
                path: _docAttachmentRef,
                isReadOnly: widget.isReadOnly,
                onRemove: () {
                  setState(() => _docAttachmentRef = '');
                  _notifyH7toH9();
                },
              ),
            if (_docAttachmentRef.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Ref: $_docAttachmentRef (queued for sync)',
                  style: GoogleFonts.manrope(
                    fontSize: 10.5,
                    color: AppTheme.primary,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 14),
          Text(
            'H9. Support required to preserve & promote ITK:',
            style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              'Documentation & printing',
              'Digital archiving',
              'Community workshops',
              'IPR / GI guidance',
              'Financial support',
            ].map((sup) {
              return FilterChip(
                label: Text(sup, style: GoogleFonts.manrope(fontSize: 11)),
                selected: _preservationSupport.contains(sup),
                selectedColor: AppTheme.primaryContainer,
                onSelected: widget.isReadOnly
                    ? null
                    : (v) {
                        setState(() {
                          if (v) {
                            _preservationSupport.add(sup);
                          } else {
                            _preservationSupport.remove(sup);
                          }
                        });
                        _notifyH7toH9();
                      },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
