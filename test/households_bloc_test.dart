import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fieldops/bloc/households/households_bloc.dart';
import 'package:fieldops/models/household_model.dart';
import 'package:fieldops/services/connectivity_service.dart';
import 'package:fieldops/services/local_database_service.dart';
import 'package:fieldops/services/supabase_service.dart';

class _FakeConnectivityService implements ConnectivityService {
  bool online;
  _FakeConnectivityService({this.online = true});

  @override
  bool get isOnline => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocalDatabaseService implements LocalDatabaseService {
  final bool available;
  final List<Map<String, dynamic>> agentSurveys;

  _FakeLocalDatabaseService({
    this.available = false,
    this.agentSurveys = const [],
  });

  @override
  bool get isAvailable => available;

  @override
  Future<List<Map<String, dynamic>>> getSurveysForHousehold(
    String householdId,
  ) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> getSurveysForAgent(String agentId) async =>
      agentSurveys;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSupabaseService implements SupabaseService {
  final List<String> allIds;
  final Map<String, Map<String, dynamic>> summary;
  int fetchCalls = 0;

  _FakeSupabaseService({
    required this.allIds,
    required this.summary,
  });

  @override
  User? get currentUser => const User(
        id: 'agent-1',
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-01-01T00:00:00Z',
      );

  @override
  Future<List<String>> fetchAgentHouseholdIds() async => allIds;

  @override
  Future<Map<String, Map<String, dynamic>>> fetchAgentSurveyStatusSummary(
    List<String> householdIds,
  ) async =>
      summary;

  @override
  Future<List<Map<String, dynamic>>> fetchAgentHouseholds({
    int offset = 0,
    int limit = 20,
    List<String>? preloadedHouseholdIds,
    Map<String, Map<String, dynamic>>? preloadedSurveysByHousehold,
  }) async {
    fetchCalls++;
    final ids = preloadedHouseholdIds ?? allIds;
    if (offset >= ids.length) return [];
    final end = (offset + limit) > ids.length ? ids.length : offset + limit;
    final pageIds = ids.sublist(offset, end);
    return pageIds
        .map(
          (id) => {
            'id': id,
            'name': 'Household $id',
            'head_name': 'Head $id',
            'village': 'Village A',
            'cluster': 'Cluster 1',
            'district': 'District 1',
            'family_size': 4,
            'survey': (preloadedSurveysByHousehold ?? summary)[id],
          },
        )
        .toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('HouseholdsBloc lazy loading', () {
    late List<String> ids;
    late Map<String, Map<String, dynamic>> summary;

    setUp(() {
      ids = List.generate(5, (i) => 'HH-00${i + 1}');
      summary = {
        'HH-001': {'id': 's1', 'status': 'approved'},
        'HH-002': {'id': 's2', 'status': 'correction_required'},
        'HH-003': {'id': 's3', 'status': 'draft'},
        'HH-004': {'id': 's4', 'status': 'submitted'},
        // HH-005 has no survey
      };
    });

    test('loads first page with accurate global counts and hasMore=true',
        () async {
      final supabase = _FakeSupabaseService(allIds: ids, summary: summary);
      final bloc = HouseholdsBloc(
        supabaseService: supabase,
        localDbService: _FakeLocalDatabaseService(),
        connectivityService: _FakeConnectivityService(online: true),
        pageSize: 2,
      );

      bloc.add(const HouseholdsFetchRequested());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<HouseholdsLoaded>()
              .having((s) => s.allHouseholds.length, 'loaded length', 2)
              .having((s) => s.totalAssignedCount, 'totalAssignedCount', 5)
              .having((s) => s.hasMore, 'hasMore', true)
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.approvedCount, 'approvedCount', 1)
              .having((s) => s.correctionCount, 'correctionCount', 1)
              .having((s) => s.pendingCount, 'pendingCount', 2),
        ),
      );
      expect(supabase.fetchCalls, 1);
      await bloc.close();
    });

    test('HouseholdsLoadMoreRequested appends pages until hasMore=false',
        () async {
      final supabase = _FakeSupabaseService(allIds: ids, summary: summary);
      final bloc = HouseholdsBloc(
        supabaseService: supabase,
        localDbService: _FakeLocalDatabaseService(),
        connectivityService: _FakeConnectivityService(online: true),
        pageSize: 2,
      );

      bloc.add(const HouseholdsFetchRequested());
      await bloc.stream.firstWhere((s) => s is HouseholdsLoaded);

      // Load page 2 (items 3, 4)
      bloc.add(const HouseholdsLoadMoreRequested());
      final page2 = await bloc.stream.firstWhere(
        (s) => s is HouseholdsLoaded && !s.isLoadingMore && s.allHouseholds.length == 4,
      ) as HouseholdsLoaded;
      expect(page2.hasMore, isTrue);

      // Load page 3 (item 5)
      bloc.add(const HouseholdsLoadMoreRequested());
      final page3 = await bloc.stream.firstWhere(
        (s) => s is HouseholdsLoaded && !s.isLoadingMore && s.allHouseholds.length == 5,
      ) as HouseholdsLoaded;
      expect(page3.hasMore, isFalse);

      // Extra loadMore should be a no-op
      bloc.add(const HouseholdsLoadMoreRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(supabase.fetchCalls, 3);
      await bloc.close();
    });

    test('offline mode loads local drafts with hasMore=false', () async {
      final supabase = _FakeSupabaseService(allIds: ids, summary: summary);
      final localDb = _FakeLocalDatabaseService(
        available: true,
        agentSurveys: [
          {
            'household_id': 'HH-001',
            'survey_id': 'local-s1',
            'updated_at': '2026-12-17T10:00:00Z',
          },
        ],
      );
      final bloc = HouseholdsBloc(
        supabaseService: supabase,
        localDbService: localDb,
        connectivityService: _FakeConnectivityService(online: false),
        pageSize: 2,
      );

      bloc.add(const HouseholdsFetchRequested());
      final loaded = await bloc.stream.firstWhere(
        (s) => s is HouseholdsLoaded,
      ) as HouseholdsLoaded;

      expect(loaded.allHouseholds.length, 1);
      expect(loaded.allHouseholds.first.surveyStatus, SurveyStatus.draft);
      expect(loaded.hasMore, isFalse);
      expect(supabase.fetchCalls, 0);
      await bloc.close();
    });
  });
}
