import 'dart:convert';
import 'dart:math';

/// Privacy and data-masking helpers for APG Survey exports and read-only views.
class PrivacyMaskUtils {
  PrivacyMaskUtils._();

  static const String _encPrefixV1 = 'ENC1:';
  static const String _encPrefixV2 = 'ENC2:';
  static const String _envAppKey = String.fromEnvironment(
    'AADHAAR_AT_REST_KEY',
    defaultValue: '',
  );
  static String _fallbackAppKey = '';

  static String get effectiveAppKey =>
      _envAppKey.isNotEmpty ? _envAppKey : _fallbackAppKey;

  static void setFallbackAppKey(String key) {
    if (key.isNotEmpty) {
      _fallbackAppKey = key;
    }
  }

  static List<int> _deriveKeystream(List<int> iv, int length) {
    final appKey = effectiveAppKey;
    if (appKey.isEmpty) {
      throw StateError(
        'AADHAAR_AT_REST_KEY must be defined in .env (--dart-define-from-file=.env).',
      );
    }
    final keyBytes = utf8.encode(appKey);
    final state = List<int>.filled(32, 0);
    for (int i = 0; i < 32; i++) {
      state[i] =
          (keyBytes[i % keyBytes.length] ^ iv[i % iv.length] ^ (i * 73 + 41)) &
          0xFF;
    }
    // Warm up mixing rounds
    for (int r = 0; r < 8; r++) {
      for (int i = 0; i < 32; i++) {
        final prev = state[(i + 31) % 32];
        final next = state[(i + 1) % 32];
        state[i] =
            ((state[i] + prev) ^ ((next << 3) | (next >> 5)) ^ (r * 19 + i)) &
            0xFF;
      }
    }
    return List<int>.generate(length, (i) {
      final idx = i % 32;
      state[idx] =
          (state[idx] + state[(idx + 7) % 32] + i * 13 + 7) & 0xFF;
      return state[idx] ^ state[(idx + 17) % 32];
    });
  }

  /// Encrypts an Aadhaar string for at-rest storage in SQLite/Supabase using
  /// a random 12-byte IV (`ENC2:`). Idempotent if already encrypted.
  static String encryptAadhaar(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    if (raw.startsWith(_encPrefixV2) || raw.startsWith(_encPrefixV1)) {
      return raw;
    }
    final bytes = utf8.encode(raw.trim());
    final rng = Random.secure();
    final iv = List<int>.generate(12, (_) => rng.nextInt(256));
    final stream = _deriveKeystream(iv, bytes.length);
    final cipher = List<int>.generate(
      bytes.length,
      (i) => bytes[i] ^ stream[i],
    );
    return '$_encPrefixV2${base64Encode([...iv, ...cipher])}';
  }

  /// Decrypts an at-rest encrypted Aadhaar string (`ENC2:` or legacy `ENC1:`).
  /// Gracefully returns legacy plaintext values unchanged.
  static String decryptAadhaar(String? stored) {
    if (stored == null || stored.trim().isEmpty) return '';
    if (stored.startsWith(_encPrefixV2)) {
      try {
        final combined = base64Decode(stored.substring(_encPrefixV2.length));
        if (combined.length < 12) return stored;
        final iv = combined.sublist(0, 12);
        final cipher = combined.sublist(12);
        final stream = _deriveKeystream(iv, cipher.length);
        final plain = List<int>.generate(
          cipher.length,
          (i) => cipher[i] ^ stream[i],
        );
        return utf8.decode(plain);
      } catch (_) {
        return stored;
      }
    }
    if (!stored.startsWith(_encPrefixV1)) return stored;
    try {
      final cipherBytes = base64Decode(stored.substring(_encPrefixV1.length));
      final keyBytes = utf8.encode(effectiveAppKey);
      final out = List<int>.generate(
        cipherBytes.length,
        (i) =>
            cipherBytes[i] ^
            keyBytes[i % keyBytes.length] ^
            ((i * 31 + 17) & 0xFF),
      );
      return utf8.decode(out);
    } catch (_) {
      return stored;
    }
  }

  /// Recursively clones [responses] and encrypts/decrypts Aadhaar fields at rest.
  static Map<String, dynamic> transformAadhaarInResponses(
    Map<String, dynamic> responses, {
    required bool encrypt,
  }) {
    final result = <String, dynamic>{};
    responses.forEach((key, value) {
      final lower = key.toLowerCase();
      if (lower.contains('aadhaar') || key == 'A-03') {
        if (value is String && value.trim().isNotEmpty) {
          result[key] = encrypt ? encryptAadhaar(value) : decryptAadhaar(value);
        } else {
          result[key] = value;
        }
      } else if (value is Map) {
        result[key] = transformAadhaarInResponses(
          Map<String, dynamic>.from(value),
          encrypt: encrypt,
        );
      } else if (value is List) {
        result[key] = value.map((item) {
          if (item is Map) {
            return transformAadhaarInResponses(
              Map<String, dynamic>.from(item),
              encrypt: encrypt,
            );
          }
          return item;
        }).toList();
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  /// Masks an Aadhaar number so only the last 4 digits are visible:
  /// e.g. `"123456789012"` or `"1234 5678 9012"` -> `"XXXX-XXXX-9012"`.
  /// Automatically decrypts `ENC1:` values before masking.
  /// Returns an empty string if [raw] is null or blank.
  static String maskAadhaar(String? raw) {
    if (raw == null) return '';
    final plain = decryptAadhaar(raw);
    final digits = plain.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.length <= 4) {
      return 'XXXX-XXXX-XXXX';
    }
    final last4 = digits.substring(digits.length - 4);
    return 'XXXX-XXXX-$last4';
  }

  /// Recursively clones [responses] and masks any Aadhaar fields
  /// (`A7_aadhaar_number`, `A-03`, or any key containing `aadhaar`).
  static Map<String, dynamic> sanitizeResponsesForExport(
    Map<String, dynamic> responses,
  ) {
    final result = <String, dynamic>{};
    responses.forEach((key, value) {
      final lower = key.toLowerCase();
      if (lower.contains('aadhaar') || key == 'A-03') {
        if (value is String && value.trim().isNotEmpty) {
          result[key] = maskAadhaar(value);
        } else {
          result[key] = value;
        }
      } else if (value is Map) {
        result[key] = sanitizeResponsesForExport(
          Map<String, dynamic>.from(value),
        );
      } else if (value is List) {
        result[key] = value.map((item) {
          if (item is Map) {
            return sanitizeResponsesForExport(Map<String, dynamic>.from(item));
          }
          return item;
        }).toList();
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  /// Escapes a single cell value according to RFC-4180 CSV rules.
  static String _csvEscape(String? value) {
    final v = value ?? '';
    if (v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r')) {
      return '"${v.replaceAll('"', '""')}"';
    }
    return v;
  }

  /// Builds an RFC-4180 CSV string from [surveys] with Aadhaar numbers masked.
  static String buildMaskedSurveysCsv(List<Map<String, dynamic>> surveys) {
    final buf = StringBuffer();
    buf.writeln(
      'survey_id,household_id,survey_round,status,respondent_name,village,district,masked_aadhaar,submitted_at,responses_json',
    );

    for (final s in surveys) {
      final rawResp = s['responses'];
      Map<String, dynamic> respMap = {};
      if (rawResp is Map) {
        respMap = Map<String, dynamic>.from(rawResp);
      } else if (rawResp is String && rawResp.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawResp);
          if (decoded is Map) respMap = Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }

      final sanitized = sanitizeResponsesForExport(respMap);
      final respondentName =
          sanitized['A3_respondent_name']?.toString() ??
          sanitized['A-01']?.toString() ??
          '';
      final maskedAadhaar =
          sanitized['A7_aadhaar_number']?.toString() ??
          sanitized['A-03']?.toString() ??
          '';
      final household = s['households'] is Map
          ? Map<String, dynamic>.from(s['households'] as Map)
          : <String, dynamic>{};

      final row = [
        _csvEscape(s['id']?.toString()),
        _csvEscape(s['household_id']?.toString()),
        _csvEscape(s['survey_round']?.toString() ?? 'baseline'),
        _csvEscape(s['status']?.toString()),
        _csvEscape(respondentName),
        _csvEscape(household['village']?.toString() ?? sanitized['A5_village']?.toString()),
        _csvEscape(household['district']?.toString() ?? sanitized['A5_district']?.toString()),
        _csvEscape(maskedAadhaar),
        _csvEscape(s['submitted_at']?.toString()),
        _csvEscape(jsonEncode(sanitized)),
      ].join(',');

      buf.writeln(row);
    }

    return buf.toString();
  }

  static String _xmlEscape(String? value) {
    return (value ?? '')
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  /// Builds an Excel-compatible SpreadsheetML (.xls) XML string with Aadhaar masked.
  static String buildMaskedSurveysExcelXml(
    List<Map<String, dynamic>> surveys,
  ) {
    final buf = StringBuffer();
    buf.writeln('<?xml version="1.0"?>');
    buf.writeln('<?mso-application progid="Excel.Sheet"?>');
    buf.writeln(
      '<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" '
      'xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">',
    );
    buf.writeln('<Worksheet ss:Name="APG_Surveys">');
    buf.writeln('<Table>');
    const headers = [
      'Survey ID',
      'Household ID',
      'Round',
      'Status',
      'Respondent',
      'Village',
      'District',
      'Masked Aadhaar',
      'Submitted At',
    ];
    buf.write('<Row>');
    for (final h in headers) {
      buf.write('<Cell><Data ss:Type="String">${_xmlEscape(h)}</Data></Cell>');
    }
    buf.writeln('</Row>');

    for (final s in surveys) {
      final rawResp = s['responses'];
      Map<String, dynamic> respMap = {};
      if (rawResp is Map) {
        respMap = Map<String, dynamic>.from(rawResp);
      } else if (rawResp is String && rawResp.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawResp);
          if (decoded is Map) respMap = Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }
      final sanitized = sanitizeResponsesForExport(respMap);
      final household = s['households'] is Map
          ? Map<String, dynamic>.from(s['households'] as Map)
          : <String, dynamic>{};
      final cells = [
        s['id']?.toString() ?? '',
        s['household_id']?.toString() ?? '',
        s['survey_round']?.toString() ?? 'baseline',
        s['status']?.toString() ?? '',
        sanitized['A3_respondent_name']?.toString() ??
            sanitized['A-01']?.toString() ??
            '',
        household['village']?.toString() ??
            sanitized['A5_village']?.toString() ??
            '',
        household['district']?.toString() ??
            sanitized['A5_district']?.toString() ??
            '',
        sanitized['A7_aadhaar_number']?.toString() ??
            sanitized['A-03']?.toString() ??
            '',
        s['submitted_at']?.toString() ?? '',
      ];
      buf.write('<Row>');
      for (final c in cells) {
        buf.write('<Cell><Data ss:Type="String">${_xmlEscape(c)}</Data></Cell>');
      }
      buf.writeln('</Row>');
    }

    buf.writeln('</Table></Worksheet></Workbook>');
    return buf.toString();
  }

  /// Builds a printable PDF-ready HTML report with thematic metrics and masked Aadhaar.
  static String buildPrintableReportHtml({
    required String scopeLabel,
    required List<Map<String, dynamic>> surveys,
    required Map<String, int> thematicCounts,
  }) {
    final buf = StringBuffer();
    buf.writeln('<!DOCTYPE html><html><head><meta charset="utf-8">');
    buf.writeln('<title>APG Project Report - ${_xmlEscape(scopeLabel)}</title>');
    buf.writeln(
      '<style>body{font-family:Arial,sans-serif;margin:24px;color:#1e293b}'
      'h1{color:#1b4332;margin-bottom:4px}table{width:100%;border-collapse:collapse;margin-top:12px}'
      'th,td{border:1px solid #cbd5e1;padding:6px 8px;font-size:12px;text-align:left}'
      'th{background:#ecfdf5;color:#1b4332}.grid{display:flex;flex-wrap:wrap;gap:8px;margin:12px 0}'
      '.card{border:1px solid #cbd5e1;border-radius:6px;padding:8px 12px;min-width:170px}</style></head><body>',
    );
    buf.writeln('<h1>APG Baseline &amp; Longitudinal Report</h1>');
    buf.writeln(
      '<p><strong>Scope:</strong> ${_xmlEscape(scopeLabel)} | '
      '<strong>Surveys:</strong> ${surveys.length} | '
      '<strong>Generated:</strong> ${DateTime.now().toIso8601String()}</p>',
    );
    buf.writeln('<h3>Thematic Coverage Summary</h3><div class="grid">');
    thematicCounts.forEach((k, v) {
      buf.writeln('<div class="card"><strong>${_xmlEscape(k)}</strong><br>$v survey(s)</div>');
    });
    buf.writeln('</div><h3>Household Survey Records (Aadhaar Masked)</h3><table>');
    buf.writeln(
      '<tr><th>Household ID</th><th>Round</th><th>Status</th><th>Respondent</th>'
      '<th>Village</th><th>District</th><th>Masked Aadhaar</th></tr>',
    );
    for (final s in surveys) {
      final rawResp = s['responses'];
      Map<String, dynamic> respMap = {};
      if (rawResp is Map) {
        respMap = Map<String, dynamic>.from(rawResp);
      } else if (rawResp is String && rawResp.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawResp);
          if (decoded is Map) respMap = Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }
      final sanitized = sanitizeResponsesForExport(respMap);
      final hh = s['households'] is Map
          ? Map<String, dynamic>.from(s['households'] as Map)
          : <String, dynamic>{};
      buf.writeln(
        '<tr><td>${_xmlEscape(s['household_id']?.toString())}</td>'
        '<td>${_xmlEscape(s['survey_round']?.toString() ?? 'baseline')}</td>'
        '<td>${_xmlEscape(s['status']?.toString())}</td>'
        '<td>${_xmlEscape(sanitized['A3_respondent_name']?.toString() ?? sanitized['A-01']?.toString())}</td>'
        '<td>${_xmlEscape(hh['village']?.toString() ?? sanitized['A5_village']?.toString())}</td>'
        '<td>${_xmlEscape(hh['district']?.toString() ?? sanitized['A5_district']?.toString())}</td>'
        '<td>${_xmlEscape(sanitized['A7_aadhaar_number']?.toString() ?? sanitized['A-03']?.toString())}</td></tr>',
      );
    }
    buf.writeln('</table></body></html>');
    return buf.toString();
  }
}
