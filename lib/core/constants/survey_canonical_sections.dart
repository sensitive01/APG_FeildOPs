/// Canonical Survey Section Definitions based on:
/// "ADITYA PRABHA GRAM PROJECT - Survey App DEVELOPER IMPLEMENTATION & REVISION INSTRUCTIONS (24.11.2026)"
///
/// Defines the canonical 24 sequential sections from Section A to Section X.
class SurveySectionDefinition {
  final String code; // 'SEC-A' to 'SEC-X'
  final String shortCode; // 'A', 'B1', 'C', 'D', 'E', ... 'X'
  final String title; // Section display title
  final int order; // 1 to 24

  const SurveySectionDefinition({
    required this.code,
    required this.shortCode,
    required this.title,
    required this.order,
  });
}

const List<SurveySectionDefinition> kApgCanonicalSections = [
  SurveySectionDefinition(
    code: 'SEC-A',
    shortCode: 'A',
    title: 'A: Respondent Details',
    order: 1,
  ),
  SurveySectionDefinition(
    code: 'SEC-B1',
    shortCode: 'B1',
    title: 'B1: Household Profile & Members',
    order: 2,
  ),
  SurveySectionDefinition(
    code: 'SEC-C',
    shortCode: 'C',
    title: 'C: Household Assets (Land, Water, Machinery)',
    order: 3,
  ),
  SurveySectionDefinition(
    code: 'SEC-D',
    shortCode: 'D',
    title: 'D: Agricultural Information & Cropping System',
    order: 4,
  ),
  SurveySectionDefinition(
    code: 'SEC-E',
    shortCode: 'E',
    title: 'E: Livestock Inventory & Management',
    order: 5,
  ),
  SurveySectionDefinition(
    code: 'SEC-F',
    shortCode: 'F',
    title: 'F: Climate Change',
    order: 6,
  ),
  SurveySectionDefinition(
    code: 'SEC-G',
    shortCode: 'G',
    title: 'G: Organic and Natural Farming',
    order: 7,
  ),
  SurveySectionDefinition(
    code: 'SEC-H',
    shortCode: 'H',
    title: 'H: Indigenous Technical Knowledge (ITK)',
    order: 8,
  ),
  SurveySectionDefinition(
    code: 'SEC-I',
    shortCode: 'I',
    title: 'I: Processing & Value-Addition Interest',
    order: 9,
  ),
  SurveySectionDefinition(
    code: 'SEC-J',
    shortCode: 'J',
    title: 'J: Household Income Distribution',
    order: 10,
  ),
  SurveySectionDefinition(
    code: 'SEC-K',
    shortCode: 'K',
    title: 'K: Seasonality / Employment Calendar',
    order: 11,
  ),
  SurveySectionDefinition(
    code: 'SEC-L',
    shortCode: 'L',
    title: 'L: Marketing of Farm Produce',
    order: 12,
  ),
  SurveySectionDefinition(
    code: 'SEC-M',
    shortCode: 'M',
    title: 'M: Seed Production',
    order: 13,
  ),
  SurveySectionDefinition(
    code: 'SEC-N',
    shortCode: 'N',
    title: 'N: Access to Government Schemes & Services',
    order: 14,
  ),
  SurveySectionDefinition(
    code: 'SEC-O',
    shortCode: 'O',
    title: 'O: Access to Extension Services',
    order: 15,
  ),
  SurveySectionDefinition(
    code: 'SEC-P',
    shortCode: 'P',
    title: 'P: Financial Inclusion / Access',
    order: 16,
  ),
  SurveySectionDefinition(
    code: 'SEC-Q',
    shortCode: 'Q',
    title: 'Q: Gender, Women & Youth Participation',
    order: 17,
  ),
  SurveySectionDefinition(
    code: 'SEC-R',
    shortCode: 'R',
    title: 'R: Major Household Expenditure',
    order: 18,
  ),
  SurveySectionDefinition(
    code: 'SEC-S',
    shortCode: 'S',
    title: 'S: Operational Gap',
    order: 19,
  ),
  SurveySectionDefinition(
    code: 'SEC-T',
    shortCode: 'T',
    title: 'T: Food Security & Nutrition',
    order: 20,
  ),
  SurveySectionDefinition(
    code: 'SEC-U',
    shortCode: 'U',
    title: 'U: Skill-Based Need Assessment & Training',
    order: 21,
  ),
  SurveySectionDefinition(
    code: 'SEC-V',
    shortCode: 'V',
    title: 'V: Border-Specific Constraints',
    order: 22,
  ),
  SurveySectionDefinition(
    code: 'SEC-W',
    shortCode: 'W',
    title: 'W: Household Priority Needs (Respondent\'s View)',
    order: 23,
  ),
  SurveySectionDefinition(
    code: 'SEC-X',
    shortCode: 'X',
    title: 'X: Enumerator Observation & Survey Closure',
    order: 24,
  ),
];

/// Helper class to resolve canonical section definitions from codes or titles,
/// with robust fallback mapping for legacy Phase 2B section codes.
class SurveySectionHelper {
  static const int totalCanonicalSections = 24;

  static SurveySectionDefinition? getByOrder(int order) {
    if (order < 1 || order > kApgCanonicalSections.length) return null;
    return kApgCanonicalSections[order - 1];
  }

  static SurveySectionDefinition? getByCode(String code) {
    final clean = code.trim().toUpperCase();
    return kApgCanonicalSections.firstWhere(
      (s) => s.code == clean || s.shortCode == clean,
      orElse: () => _resolveLegacyCode(clean),
    );
  }

  /// Maps legacy Phase 2B section codes to the new 24-section canonical structure.
  static SurveySectionDefinition _resolveLegacyCode(String code) {
    switch (code) {
      case 'SEC-A':
      case 'A':
        return kApgCanonicalSections[0]; // A
      case 'SEC-B':
      case 'B':
      case 'SEC-B1':
      case 'B1':
      case 'SEC-B2':
      case 'B2':
      case 'SEC-B3':
      case 'B3':
        return kApgCanonicalSections[1]; // B1
      case 'SEC-C':
      case 'C':
        return kApgCanonicalSections[2]; // C
      case 'SEC-D':
      case 'D':
      case 'SEC-E': // Old crop pests -> absorbed in D
      case 'E':
      case 'SEC-F3': // Old weeds -> absorbed in D
      case 'F3':
        return kApgCanonicalSections[3]; // D
      case 'SEC-C10': // Old livestock -> Section E
      case 'C10':
      case 'SEC-F': // Old livestock pests -> Section E
      case 'F':
        return kApgCanonicalSections[4]; // E
      case 'SEC-G':
        return kApgCanonicalSections[5]; // F (Climate Change)
      case 'SEC-H':
        return kApgCanonicalSections[6]; // G (Organic)
      case 'SEC-I':
        return kApgCanonicalSections[7]; // H (ITK)
      case 'SEC-K':
        return kApgCanonicalSections[9]; // J (Income)
      case 'SEC-L':
        return kApgCanonicalSections[10]; // K (Seasonality)
      case 'SEC-M':
      case 'SEC-M1':
      case 'SEC-M2':
        return kApgCanonicalSections[11]; // L (Marketing)
      case 'SEC-N':
        return kApgCanonicalSections[12]; // M (Seed)
      case 'SEC-O':
        return kApgCanonicalSections[13]; // N (Govt Schemes)
      case 'SEC-P':
        return kApgCanonicalSections[14]; // O (Extension)
      case 'SEC-Q':
        return kApgCanonicalSections[15]; // P (Finance)
      case 'SEC-R': // Old decision
      case 'SEC-T': // Old work distribution
        return kApgCanonicalSections[16]; // Q (Gender, Women & Youth)
      case 'SEC-S':
        return kApgCanonicalSections[17]; // R (Expenditure)
      case 'SEC-U':
        return kApgCanonicalSections[18]; // S (Operational Gap)
      case 'SEC-V':
        return kApgCanonicalSections[19]; // T (Food Security)
      case 'SEC-W': // Old skill assessment
      case 'SEC-P2': // Old training needs
        return kApgCanonicalSections[20]; // U (Training Needs)
      case 'SEC-X':
        return kApgCanonicalSections[21]; // V (Border Constraints)
      case 'SEC-Y':
        return kApgCanonicalSections[22]; // W (Priority Needs)
      case 'SEC-Z':
        return kApgCanonicalSections[23]; // X (Enumerator Observation)
      default:
        return kApgCanonicalSections[0];
    }
  }

  /// Resolve canonical order (1 to 24) from a title or code.
  static int resolveSectionOrder(String? codeOrTitle) {
    if (codeOrTitle == null || codeOrTitle.isEmpty) return 1;
    final upper = codeOrTitle.toUpperCase().trim();

    // Check direct matching in canonical list
    for (int i = 0; i < kApgCanonicalSections.length; i++) {
      final s = kApgCanonicalSections[i];
      if (upper == s.code ||
          upper == s.shortCode ||
          upper.startsWith('${s.shortCode}:') ||
          upper.startsWith('${s.shortCode} -') ||
          upper.contains(s.title.toUpperCase())) {
        return s.order;
      }
    }

    // Check title keywords
    if (upper.contains('RESPONDENT')) return 1;
    if (upper.contains('PROFILE') || upper.contains('MEMBER')) return 2;
    if (upper.contains('ASSET') || upper.contains('LAND')) return 3;
    if (upper.contains('AGRICULTUR') || upper.contains('CROP')) return 4;
    if (upper.contains('LIVESTOCK')) return 5;
    if (upper.contains('CLIMATE')) return 6;
    if (upper.contains('ORGANIC') || upper.contains('NATURAL FARMING')) return 7;
    if (upper.contains('ITK') || upper.contains('INDIGENOUS')) return 8;
    if (upper.contains('PROCESSING') || upper.contains('VALUE')) return 9;
    if (upper.contains('INCOME')) return 10;
    if (upper.contains('SEASONALITY') || upper.contains('EMPLOYMENT')) return 11;
    if (upper.contains('MARKETING') || upper.contains('PRODUCE')) return 12;
    if (upper.contains('SEED')) return 13;
    if (upper.contains('SCHEME')) return 14;
    if (upper.contains('EXTENSION')) return 15;
    if (upper.contains('FINANCIAL') || upper.contains('CREDIT') || upper.contains('BANK')) return 16;
    if (upper.contains('GENDER') || upper.contains('DECISION') || upper.contains('YOUTH')) return 17;
    if (upper.contains('EXPENDITURE')) return 18;
    if (upper.contains('OPERATIONAL') || upper.contains('GAP')) return 19;
    if (upper.contains('FOOD') || upper.contains('NUTRITION')) return 20;
    if (upper.contains('SKILL') || upper.contains('TRAINING')) return 21;
    if (upper.contains('BORDER')) return 22;
    if (upper.contains('PRIORITY') && upper.contains('RESPONDENT')) return 23;
    if (upper.contains('OBSERVATION') || upper.contains('CLOSURE') || upper.contains('ENUMERATOR')) return 24;

    return 1;
  }
}
