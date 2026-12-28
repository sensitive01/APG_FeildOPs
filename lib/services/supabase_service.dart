import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/privacy_mask_utils.dart';

class _CachedSignedUrl {
  final String url;
  final DateTime expiresAt;
  const _CachedSignedUrl(this.url, this.expiresAt);
}

class SupabaseService {
  static SupabaseService? _instance;
  static SupabaseService get instance => _instance ??= SupabaseService._();

  SupabaseService._();

  static const String _envSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String _envSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static String _fallbackSupabaseUrl = '';
  static String _fallbackSupabaseAnonKey = '';

  static String get supabaseUrl =>
      _envSupabaseUrl.isNotEmpty ? _envSupabaseUrl : _fallbackSupabaseUrl;
  static String get supabaseAnonKey => _envSupabaseAnonKey.isNotEmpty
      ? _envSupabaseAnonKey
      : _fallbackSupabaseAnonKey;

  static bool _isInitialized = false;
  static bool get isInitialized => _isInitialized;

  static Map<String, String> _parseDotEnv(String raw) {
    final result = <String, String>{};
    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final eqIdx = line.indexOf('=');
      if (eqIdx <= 0) continue;
      final key = line.substring(0, eqIdx).trim();
      var value = line.substring(eqIdx + 1).trim();
      if ((value.startsWith('"') && value.endsWith('"')) ||
          (value.startsWith("'") && value.endsWith("'"))) {
        if (value.length >= 2) {
          value = value.substring(1, value.length - 1);
        }
      }
      if (key.isNotEmpty && value.isNotEmpty) {
        result[key] = value;
      }
    }
    return result;
  }

  static Future<void> _loadDotEnvFallbackIfNeeded() async {
    if (_envSupabaseUrl.isNotEmpty &&
        _envSupabaseAnonKey.isNotEmpty &&
        PrivacyMaskUtils.effectiveAppKey.isNotEmpty) {
      return;
    }
    try {
      final raw = await rootBundle.loadString('.env');
      final parsed = _parseDotEnv(raw);
      if (_envSupabaseUrl.isEmpty && parsed['SUPABASE_URL'] != null) {
        _fallbackSupabaseUrl = parsed['SUPABASE_URL']!;
      }
      if (_envSupabaseAnonKey.isEmpty && parsed['SUPABASE_ANON_KEY'] != null) {
        _fallbackSupabaseAnonKey = parsed['SUPABASE_ANON_KEY']!;
      }
      if (PrivacyMaskUtils.effectiveAppKey.isEmpty &&
          parsed['AADHAAR_AT_REST_KEY'] != null) {
        PrivacyMaskUtils.setFallbackAppKey(parsed['AADHAAR_AT_REST_KEY']!);
      }
    } catch (_) {
      // .env asset not bundled or unreadable; rely on --dart-define values.
    }
  }

  static Future<void> initialize() async {
    if (_isInitialized) return;
    await _loadDotEnvFallbackIfNeeded();
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw Exception(
        'SUPABASE_URL and SUPABASE_ANON_KEY must be defined in .env (--dart-define-from-file=.env) or --dart-define.',
      );
    }
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
    _isInitialized = true;
  }

  SupabaseClient get client => Supabase.instance.client;

  // ── Auth ──────────────────────────────────────────────────────────────────

  User? get currentUser => _isInitialized ? client.auth.currentUser : null;

  bool get isSignedIn => currentUser != null;

  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cached_auth_user_id');
      await prefs.remove('cached_auth_role');
      await prefs.remove('cached_auth_profile');
    } catch (_) {}
    if (_isInitialized) {
      await client.auth.signOut(scope: SignOutScope.local);
    }
  }

  // ── User Profile ──────────────────────────────────────────────────────────

  /// Returns the user_profiles row for the currently signed-in user.
  Future<Map<String, dynamic>?> fetchCurrentUserProfile() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    try {
      final response = await client
          .from('user_profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      return response;
    } catch (e) {
      return null;
    }
  }

  /// Returns the role string ('FIELD_AGENT' | 'HOUSEHOLD' | 'ADMIN' | 'CLUSTER_HEAD') or null.
  Future<String?> fetchCurrentUserRole() async {
    final profile = await fetchCurrentUserProfile();
    return profile?['role'] as String?;
  }

  // ── Cluster Head helpers ──────────────────────────────────────────────────

  /// Returns the cluster_id for the currently signed-in CLUSTER_HEAD, or null.
  Future<String?> fetchClusterHeadClusterId() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    try {
      final record = await client
          .from('cluster_heads')
          .select('cluster_id')
          .eq('user_id', uid)
          .eq('is_active', true)
          .maybeSingle();
      return record?['cluster_id'] as String?;
    } catch (_) {
      return null;
    }
  }

  // ── Households ────────────────────────────────────────────────────────────

  /// Fetch deterministically ordered household IDs assigned to the current FIELD_AGENT.
  Future<List<String>> fetchAgentHouseholdIds() async {
    final uid = currentUser?.id;
    if (uid == null) return [];
    try {
      final assignments = await client
          .from('household_agent_assignments')
          .select('household_id')
          .eq('agent_id', uid)
          .eq('is_active', true)
          .order('household_id', ascending: true);

      return (assignments as List)
          .map((a) => a['household_id'] as String)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetch lightweight survey metadata (without `responses` JSONB) for a list
  /// of household IDs in batched queries, returning the preferred latest survey
  /// per household (preferring `draft` over `correction_required`).
  Future<Map<String, Map<String, dynamic>>> fetchAgentSurveyStatusSummary(
    List<String> householdIds,
  ) async {
    if (householdIds.isEmpty) return {};
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    const chunkSize = 100;
    try {
      for (var i = 0; i < householdIds.length; i += chunkSize) {
        final chunk = householdIds.sublist(
          i,
          (i + chunkSize) > householdIds.length
              ? householdIds.length
              : i + chunkSize,
        );
        final rows = await client
            .from('surveys')
            .select(
              'id, household_id, status, last_survey_date, rejection_reason, created_at',
            )
            .inFilter('household_id', chunk)
            .order('created_at', ascending: false);

        for (final row in (rows as List)) {
          final map = Map<String, dynamic>.from(row as Map);
          final hid = map['household_id'] as String?;
          if (hid == null) continue;
          final list = grouped.putIfAbsent(hid, () => []);
          if (list.length < 2) {
            list.add(map);
          }
        }
      }

      final Map<String, Map<String, dynamic>> preferred = {};
      for (final entry in grouped.entries) {
        final list = entry.value;
        if (list.isEmpty) continue;
        final draft = list.firstWhere(
          (s) => s['status'] == 'draft',
          orElse: () => <String, dynamic>{},
        );
        preferred[entry.key] = draft.isNotEmpty ? draft : list.first;
      }
      return preferred;
    } catch (_) {
      return {};
    }
  }

  /// Fetch a page of households assigned to the current FIELD_AGENT using
  /// batched queries (no N+1 loop and no `responses` JSONB payload).
  Future<List<Map<String, dynamic>>> fetchAgentHouseholds({
    int offset = 0,
    int limit = 20,
    List<String>? preloadedHouseholdIds,
    Map<String, Map<String, dynamic>>? preloadedSurveysByHousehold,
  }) async {
    final uid = currentUser?.id;
    if (uid == null) return [];
    try {
      final householdIds =
          preloadedHouseholdIds ?? await fetchAgentHouseholdIds();
      if (householdIds.isEmpty || offset >= householdIds.length) return [];

      final end = (offset + limit) > householdIds.length
          ? householdIds.length
          : offset + limit;
      final pageIds = householdIds.sublist(offset, end);

      // Step 1: fetch the household rows for this page
      final households = await client
          .from('households')
          .select(
            'id, name, head_name, village, cluster, block, district, state, family_size, members_count, lat, lng, avatar_url, avatar_semantic_label',
          )
          .inFilter('id', pageIds);

      // Step 2: use preloaded survey metadata or batch-fetch for this page
      final surveysByHousehold =
          preloadedSurveysByHousehold ??
          await fetchAgentSurveyStatusSummary(pageIds);

      final Map<String, Map<String, dynamic>> householdById = {
        for (final h in (households as List))
          (h['id'] as String): Map<String, dynamic>.from(h as Map),
      };

      final List<Map<String, dynamic>> result = [];
      for (final hid in pageIds) {
        final h = householdById[hid];
        if (h == null) continue;
        result.add({...h, 'survey': surveysByHousehold[hid]});
      }
      return result;
    } catch (e) {
      return [];
    }
  }

  /// Fetch the household record for the current HOUSEHOLD user.
  Future<Map<String, dynamic>?> fetchMyHousehold() async {
    final uid = currentUser?.id;
    debugPrint('[DIAG] fetchMyHousehold() called');
    debugPrint('[DIAG] currentUser?.id = $uid');
    debugPrint(
      '[DIAG] currentSession?.user.id = ${client.auth.currentSession?.user.id}',
    );
    if (uid == null) {
      debugPrint(
        '[DIAG] UID is null — session not ready or user not logged in. Returning null.',
      );
      return null;
    }
    try {
      debugPrint('[DIAG] Querying households WHERE household_user_id = $uid');
      final household = await client
          .from('households')
          .select()
          .eq('household_user_id', uid)
          .maybeSingle();
      debugPrint('[DIAG] households query result: $household');
      if (household == null) {
        debugPrint(
          '[DIAG] Query returned zero rows for UID=$uid. No household linked.',
        );
        debugPrint(
          '[DIAG] Supabase URL in use: ${const String.fromEnvironment('SUPABASE_URL')}',
        );
        return null;
      }
      debugPrint(
        '[DIAG] Household row found: id=${household['id']}, household_user_id=${household['household_user_id']}',
      );

      // Fetch survey
      debugPrint(
        '[DIAG] --- Query 2: surveys WHERE household_id = ${household['id']} (.maybeSingle()) ---',
      );
      Map<String, dynamic>? survey;
      try {
        final surveyRows = await client
            .from('surveys')
            .select()
            .eq('household_id', household['id'] as String)
            .order('created_at', ascending: false)
            .limit(1);
        survey = surveyRows.isNotEmpty ? surveyRows.first : null;
        debugPrint('[DIAG] surveys query result: $survey');
        debugPrint(
          '[DIAG] surveys query returned: ${survey == null ? "0 rows (null)" : "1 row"}',
        );
      } catch (e) {
        debugPrint('[DIAG] surveys query THREW EXCEPTION: $e');
        debugPrint('[DIAG] surveys exception type: ${e.runtimeType}');
        debugPrint('[DIAG] *** THIS IS LIKELY THE QUERY CAUSING THE 406 ***');
        rethrow;
      }

      // Fetch assigned agent profile
      Map<String, dynamic>? agentProfile;
      if (household['assigned_agent_id'] != null) {
        debugPrint(
          '[DIAG] --- Query 3: user_profiles WHERE id = ${household['assigned_agent_id']} (.maybeSingle()) ---',
        );
        try {
          agentProfile = await client
              .from('user_profiles')
              .select()
              .eq('id', household['assigned_agent_id'] as String)
              .maybeSingle();
          debugPrint('[DIAG] user_profiles query result: $agentProfile');
          debugPrint(
            '[DIAG] user_profiles query returned: ${agentProfile == null ? "0 rows (null)" : "1 row"}',
          );
        } catch (e) {
          debugPrint('[DIAG] user_profiles .maybeSingle() THREW EXCEPTION: $e');
          debugPrint('[DIAG] user_profiles exception type: ${e.runtimeType}');
          debugPrint('[DIAG] *** THIS IS LIKELY THE QUERY CAUSING THE 406 ***');
          rethrow;
        }
      }

      // When a latest survey exists, overlay display fields with survey response values.
      final Map<String, dynamic> surveyResponses =
          (survey != null && survey['responses'] is Map)
          ? Map<String, dynamic>.from(survey['responses'] as Map)
          : {};
      return {
        ...household,
        'survey': survey,
        'agent': agentProfile,
        if (surveyResponses.containsKey('da7a7fd2-e473-4b22-b1a1-c63480fff856'))
          'respondent_name':
              surveyResponses['da7a7fd2-e473-4b22-b1a1-c63480fff856'],
        if (surveyResponses.containsKey('c7da5296-7818-4a79-ab72-befd32ba3533'))
          'contact_number':
              surveyResponses['c7da5296-7818-4a79-ab72-befd32ba3533'],
        if (surveyResponses.containsKey('1886cee1-3664-4f54-b62f-c46bb10662ac'))
          'family_size':
              surveyResponses['1886cee1-3664-4f54-b62f-c46bb10662ac'],
        if (surveyResponses.containsKey('1886cee1-3664-4f54-b62f-c46bb10662ac'))
          'members_count':
              surveyResponses['1886cee1-3664-4f54-b62f-c46bb10662ac'],
        if (surveyResponses.containsKey('992bb431-235a-4aec-bf92-d3f435ecde84'))
          'tribe_community':
              surveyResponses['992bb431-235a-4aec-bf92-d3f435ecde84'],
        if (surveyResponses.containsKey('170f0236-d389-4b69-a02c-93bd4b5485e3'))
          'household_type':
              surveyResponses['170f0236-d389-4b69-a02c-93bd4b5485e3'],
        if (survey != null && survey['last_survey_date'] != null)
          'survey_date': survey['last_survey_date'],
      };
    } catch (e, stack) {
      debugPrint('[DIAG] fetchMyHousehold() EXCEPTION caught: $e');
      debugPrint('[DIAG] Exception type: ${e.runtimeType}');
      debugPrint('[DIAG] Stack trace: $stack');
      return null;
    }
  }

  /// Fetch published bulletins visible to the current HOUSEHOLD user.
  Future<List<Map<String, dynamic>>> fetchHouseholdBulletins() async {
    try {
      final data = await client
          .from('bulletins')
          .select(
            'id, title, body, published_at, created_at, user_profiles!published_by(full_name)',
          )
          .eq('is_active', true)
          .order('published_at', ascending: false)
          .limit(20);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      return [];
    }
  }

  /// Fetch questions (with answers) for the current HOUSEHOLD user.
  Future<List<Map<String, dynamic>>> fetchHouseholdQuestions(
    String householdId,
  ) async {
    try {
      final data = await client
          .from('household_questions')
          .select(
            'id, question_text, is_answered, created_at, question_answers(id, answer_text, created_at, user_profiles!answered_by(full_name))',
          )
          .eq('household_id', householdId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      return [];
    }
  }

  /// Submit a new question from the current HOUSEHOLD user.
  Future<void> submitHouseholdQuestion({
    required String householdId,
    required String questionText,
  }) async {
    final uid = currentUser?.id;
    await client.from('household_questions').insert({
      'household_id': householdId,
      'asked_by': uid,
      'question_text': questionText,
      'is_answered': false,
    });
  }

  // ── Image Proof Storage (APG_image_proofs) ────────────────────────────────

  static const String imageProofBucket = 'APG_image_proofs';
  static const String imageProofScheme = 'sb://APG_image_proofs/';
  static const int maxImageProofBytes = 10 * 1024 * 1024; // 10 MB

  final Map<String, _CachedSignedUrl> _signedUrlCache = {};

  static bool isImageProofRef(String? ref) {
    if (ref == null) return false;
    return ref.trim().startsWith(imageProofScheme);
  }

  static String? extractImageProofObjectPath(String? ref) {
    if (ref == null) return null;
    final trimmed = ref.trim();
    if (!trimmed.startsWith(imageProofScheme)) return null;
    final path = trimmed.substring(imageProofScheme.length);
    return path.isEmpty ? null : path;
  }

  static String? mimeTypeForImageFileName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return null;
  }

  /// Uploads an image to the private `APG_image_proofs` bucket and returns
  /// a `sb://APG_image_proofs/<objectPath>` reference.
  /// When [existingRef] is provided, deletes the old object from the bucket
  /// once the new upload succeeds.
  Future<String?> uploadImageProof({
    required Uint8List bytes,
    required String fileName,
    String folder = 'general',
    String? existingRef,
  }) async {
    if (!_isInitialized) return null;
    final uid = currentUser?.id;
    if (uid == null) return null;
    if (bytes.isEmpty || bytes.length > maxImageProofBytes) return null;

    final mimeType = mimeTypeForImageFileName(fileName) ?? 'image/jpeg';
    final ext = mimeType == 'image/png' ? 'png' : 'jpg';
    final sanitizedFolder = folder.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final objectPath =
        '$uid/${sanitizedFolder}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    await client.storage
        .from(imageProofBucket)
        .uploadBinary(
          objectPath,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );

    final existingPath = extractImageProofObjectPath(existingRef);
    if (existingPath != null &&
        existingPath != objectPath &&
        existingRef != null) {
      await deleteImageProof(existingRef);
    }

    return '$imageProofScheme$objectPath';
  }

  /// Rewrites a `localhost` / `127.0.0.1` storage URL returned by self-hosted
  /// Supabase to match [baseUrl] or [supabaseUrl].
  static String normalizeStorageUrl(String rawUrl, {String? baseUrl}) {
    final effectiveBase = (baseUrl ?? supabaseUrl).trim();
    if (effectiveBase.isEmpty) return rawUrl;
    final parsed = Uri.tryParse(rawUrl);
    final baseUri = Uri.tryParse(effectiveBase);
    if (parsed != null &&
        baseUri != null &&
        baseUri.host.isNotEmpty &&
        (parsed.host == 'localhost' || parsed.host == '127.0.0.1')) {
      return Uri(
        scheme: baseUri.scheme,
        host: baseUri.host,
        port: baseUri.hasPort ? baseUri.port : null,
        path: parsed.path,
        query: parsed.query.isNotEmpty ? parsed.query : null,
      ).toString();
    }
    return rawUrl;
  }

  /// Resolves a stored `sb://APG_image_proofs/...` reference (or `http(s)://` URL)
  /// to a displayable network URL via a cached 1-hour signed URL.
  Future<String?> resolveImageProofUrl(String storedRef) async {
    final trimmed = storedRef.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return normalizeStorageUrl(trimmed);
    }
    final objectPath = extractImageProofObjectPath(trimmed);
    if (objectPath == null || !_isInitialized) return null;

    final cached = _signedUrlCache[objectPath];
    if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
      return cached.url;
    }

    try {
      final rawSignedUrl = await client.storage
          .from(imageProofBucket)
          .createSignedUrl(objectPath, 3600);
      final signedUrl = normalizeStorageUrl(rawSignedUrl);
      _signedUrlCache[objectPath] = _CachedSignedUrl(
        signedUrl,
        DateTime.now().add(const Duration(minutes: 50)),
      );
      return signedUrl;
    } catch (_) {
      return null;
    }
  }

  /// Deletes an uploaded image proof from `APG_image_proofs` (best-effort).
  Future<bool> deleteImageProof(String storedRef) async {
    final objectPath = extractImageProofObjectPath(storedRef);
    if (objectPath == null || !_isInitialized) return false;
    _signedUrlCache.remove(objectPath);
    try {
      await client.storage.from(imageProofBucket).remove([objectPath]);
      return true;
    } catch (e) {
      debugPrint(
        '[SupabaseService] deleteImageProof failed for $objectPath: $e',
      );
      return false;
    }
  }
}
