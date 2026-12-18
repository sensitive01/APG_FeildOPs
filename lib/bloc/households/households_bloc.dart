import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/household_model.dart';
import '../../services/connectivity_service.dart';
import '../../services/local_database_service.dart';
import '../../services/supabase_service.dart';
import 'households_event.dart';
import 'households_state.dart';

export 'households_event.dart';
export 'households_state.dart';

class HouseholdsBloc extends Bloc<HouseholdsEvent, HouseholdsState> {
  final SupabaseService _supabaseService;
  final LocalDatabaseService _localDbService;
  final ConnectivityService _connectivityService;
  final int pageSize;

  List<String> _assignedHouseholdIds = [];
  Map<String, Map<String, dynamic>> _surveySummaryByHousehold = {};

  HouseholdsBloc({
    SupabaseService? supabaseService,
    LocalDatabaseService? localDbService,
    ConnectivityService? connectivityService,
    this.pageSize = 20,
  })  : _supabaseService = supabaseService ?? SupabaseService.instance,
        _localDbService = localDbService ?? LocalDatabaseService.instance,
        _connectivityService = connectivityService ?? ConnectivityService.instance,
        super(const HouseholdsInitial()) {
    on<HouseholdsFetchRequested>(_onFetchRequested);
    on<HouseholdsLoadMoreRequested>(_onLoadMoreRequested);
    on<HouseholdsSearchChanged>(_onSearchChanged);
    on<HouseholdsFilterChanged>(_onFilterChanged);
    on<HouseholdStatusUpdated>(_onHouseholdStatusUpdated);
  }

  Future<void> _onFetchRequested(
    HouseholdsFetchRequested event,
    Emitter<HouseholdsState> emit,
  ) async {
    emit(const HouseholdsLoading());
    _assignedHouseholdIds = [];
    _surveySummaryByHousehold = {};

    try {
      final isOnline = _connectivityService.isOnline;
      List<HouseholdModel> households = [];
      int totalAssigned = 0;

      if (isOnline) {
        _assignedHouseholdIds = await _supabaseService.fetchAgentHouseholdIds();
        totalAssigned = _assignedHouseholdIds.length;
        if (_assignedHouseholdIds.isNotEmpty) {
          _surveySummaryByHousehold = await _supabaseService
              .fetchAgentSurveyStatusSummary(_assignedHouseholdIds);
          final rawList = await _supabaseService.fetchAgentHouseholds(
            offset: 0,
            limit: pageSize,
            preloadedHouseholdIds: _assignedHouseholdIds,
            preloadedSurveysByHousehold: _surveySummaryByHousehold,
          );
          households = rawList.map(HouseholdModel.fromSupabase).toList();
          await _mergeLocalDrafts(households);
        }
      } else {
        await _loadLocalDraftsOnly(households);
        totalAssigned = households.length;
      }

      emit(_createLoadedState(
        all: households,
        filter: 'All',
        query: '',
        totalAssignedCount: totalAssigned,
        hasMore: isOnline && households.length < totalAssigned,
        isLoadingMore: false,
      ));
    } catch (_) {
      final localHouseholds = <HouseholdModel>[];
      try {
        await _loadLocalDraftsOnly(localHouseholds);
      } catch (_) {}

      if (localHouseholds.isNotEmpty) {
        emit(_createLoadedState(
          all: localHouseholds,
          filter: 'All',
          query: '',
          totalAssignedCount: localHouseholds.length,
          hasMore: false,
          isLoadingMore: false,
        ));
      } else {
        emit(const HouseholdsError('Failed to load households. Pull down to retry.'));
      }
    }
  }

  Future<void> _onLoadMoreRequested(
    HouseholdsLoadMoreRequested event,
    Emitter<HouseholdsState> emit,
  ) async {
    if (state is! HouseholdsLoaded) return;
    final current = state as HouseholdsLoaded;
    if (current.isLoadingMore || !current.hasMore) return;
    if (!_connectivityService.isOnline) return;

    emit(current.copyWith(isLoadingMore: true));

    try {
      final offset = current.allHouseholds.length;
      final rawList = await _supabaseService.fetchAgentHouseholds(
        offset: offset,
        limit: pageSize,
        preloadedHouseholdIds: _assignedHouseholdIds,
        preloadedSurveysByHousehold: _surveySummaryByHousehold,
      );
      final nextBatch = rawList.map(HouseholdModel.fromSupabase).toList();
      await _mergeLocalDrafts(nextBatch);

      final existingIds = current.allHouseholds.map((h) => h.id).toSet();
      final combined = [
        ...current.allHouseholds,
        ...nextBatch.where((h) => !existingIds.contains(h.id)),
      ];

      emit(_createLoadedState(
        all: combined,
        filter: current.selectedFilter,
        query: current.searchQuery,
        totalAssignedCount: _assignedHouseholdIds.length,
        hasMore: nextBatch.isNotEmpty && combined.length < _assignedHouseholdIds.length,
        isLoadingMore: false,
      ));
    } catch (_) {
      emit(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onSearchChanged(
    HouseholdsSearchChanged event,
    Emitter<HouseholdsState> emit,
  ) async {
    if (state is! HouseholdsLoaded) return;
    var current = state as HouseholdsLoaded;
    if (event.query.isNotEmpty && current.hasMore) {
      current = await _loadRemainingPages(current, emit);
    }
    emit(_createLoadedState(
      all: current.allHouseholds,
      filter: current.selectedFilter,
      query: event.query,
      totalAssignedCount: current.totalAssignedCount,
      hasMore: current.hasMore,
      isLoadingMore: false,
    ));
  }

  Future<void> _onFilterChanged(
    HouseholdsFilterChanged event,
    Emitter<HouseholdsState> emit,
  ) async {
    if (state is! HouseholdsLoaded) return;
    var current = state as HouseholdsLoaded;
    if (event.filter != 'All' && current.hasMore) {
      current = await _loadRemainingPages(current, emit);
    }
    emit(_createLoadedState(
      all: current.allHouseholds,
      filter: event.filter,
      query: current.searchQuery,
      totalAssignedCount: current.totalAssignedCount,
      hasMore: current.hasMore,
      isLoadingMore: false,
    ));
  }

  Future<HouseholdsLoaded> _loadRemainingPages(
    HouseholdsLoaded current,
    Emitter<HouseholdsState> emit,
  ) async {
    if (!_connectivityService.isOnline ||
        current.allHouseholds.length >= _assignedHouseholdIds.length) {
      return current.copyWith(hasMore: false, isLoadingMore: false);
    }
    emit(current.copyWith(isLoadingMore: true));
    try {
      final offset = current.allHouseholds.length;
      final remainingCount = _assignedHouseholdIds.length - offset;
      final rawList = await _supabaseService.fetchAgentHouseholds(
        offset: offset,
        limit: remainingCount,
        preloadedHouseholdIds: _assignedHouseholdIds,
        preloadedSurveysByHousehold: _surveySummaryByHousehold,
      );
      final rest = rawList.map(HouseholdModel.fromSupabase).toList();
      await _mergeLocalDrafts(rest);

      final existingIds = current.allHouseholds.map((h) => h.id).toSet();
      final combined = [
        ...current.allHouseholds,
        ...rest.where((h) => !existingIds.contains(h.id)),
      ];
      return current.copyWith(
        allHouseholds: combined,
        hasMore: false,
        isLoadingMore: false,
      );
    } catch (_) {
      return current.copyWith(isLoadingMore: false);
    }
  }

  void _onHouseholdStatusUpdated(
    HouseholdStatusUpdated event,
    Emitter<HouseholdsState> emit,
  ) {
    if (state is HouseholdsLoaded) {
      final current = state as HouseholdsLoaded;
      final updatedList = current.allHouseholds.map((h) {
        if (h.id == event.householdId) {
          return h.copyWith(
            surveyStatus: event.status,
            surveyId: event.surveyId ?? h.surveyId,
          );
        }
        return h;
      }).toList();

      emit(_createLoadedState(
        all: updatedList,
        filter: current.selectedFilter,
        query: current.searchQuery,
        totalAssignedCount: current.totalAssignedCount,
        hasMore: current.hasMore,
        isLoadingMore: current.isLoadingMore,
      ));
    }
  }

  HouseholdsLoaded _createLoadedState({
    required List<HouseholdModel> all,
    required String filter,
    required String query,
    int? totalAssignedCount,
    bool hasMore = false,
    bool isLoadingMore = false,
  }) {
    final filtered = _applyFilters(all, filter, query);

    int pending = 0;
    int correction = 0;
    int approved = 0;

    if (_assignedHouseholdIds.isNotEmpty &&
        _assignedHouseholdIds.length >= all.length) {
      final loadedById = {for (final h in all) h.id: h};
      for (final hid in _assignedHouseholdIds) {
        final loaded = loadedById[hid];
        final status = loaded != null
            ? loaded.surveyStatus
            : SurveyStatusExt.fromString(
                _surveySummaryByHousehold[hid]?['status'] as String? ??
                    'no_survey',
              );
        if (status == SurveyStatus.noSurvey || status == SurveyStatus.draft) {
          pending++;
        } else if (status == SurveyStatus.correctionRequired) {
          correction++;
        } else if (status == SurveyStatus.approved) {
          approved++;
        }
      }
    } else {
      pending = all.where((h) =>
          h.surveyStatus == SurveyStatus.noSurvey ||
          h.surveyStatus == SurveyStatus.draft).length;
      correction = all.where((h) =>
          h.surveyStatus == SurveyStatus.correctionRequired).length;
      approved = all.where((h) =>
          h.surveyStatus == SurveyStatus.approved).length;
    }

    return HouseholdsLoaded(
      allHouseholds: all,
      filteredHouseholds: filtered,
      selectedFilter: filter,
      searchQuery: query,
      pendingCount: pending,
      correctionCount: correction,
      approvedCount: approved,
      totalAssignedCount: totalAssignedCount ?? all.length,
      hasMore: hasMore,
      isLoadingMore: isLoadingMore,
    );
  }

  List<HouseholdModel> _applyFilters(
    List<HouseholdModel> all,
    String filter,
    String query,
  ) {
    return all.where((h) {
      final matchesFilter = switch (filter) {
        'Start Survey' => h.surveyStatus == SurveyStatus.noSurvey,
        'Draft' => h.surveyStatus == SurveyStatus.draft,
        'Submitted' => h.surveyStatus == SurveyStatus.submitted,
        'Under Review' => h.surveyStatus == SurveyStatus.underReview,
        'Correction Required' => h.surveyStatus == SurveyStatus.correctionRequired,
        'Approved' => h.surveyStatus == SurveyStatus.approved,
        _ => true,
      };

      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      final q = query.toLowerCase();
      return h.name.toLowerCase().contains(q) ||
          h.headName.toLowerCase().contains(q) ||
          h.village.toLowerCase().contains(q) ||
          h.id.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _mergeLocalDrafts(List<HouseholdModel> households) async {
    if (!_localDbService.isAvailable) return;
    final uid = _supabaseService.currentUser?.id;
    if (uid == null) return;

    try {
      for (final household in households) {
        if (household.surveyId != null) continue;
        final localRows = await _localDbService.getSurveysForHousehold(household.id);
        if (localRows.isEmpty) continue;

        final latestLocal = localRows.reduce((a, b) {
          final aTime = a['updated_at'] as String? ?? '';
          final bTime = b['updated_at'] as String? ?? '';
          return aTime.compareTo(bTime) >= 0 ? a : b;
        });

        final localSurveyId = latestLocal['survey_id'] as String?;
        if (localSurveyId == null) continue;

        final idx = households.indexOf(household);
        if (idx >= 0) {
          households[idx] = HouseholdModel(
            id: household.id,
            name: household.name,
            headName: household.headName,
            village: household.village,
            cluster: household.cluster,
            district: household.district,
            surveyStatus: SurveyStatus.draft,
            lastSurveyDate: (latestLocal['updated_at'] as String? ?? '').length >= 10
                ? (latestLocal['updated_at'] as String).substring(0, 10)
                : 'Offline draft',
            membersCount: household.membersCount,
            lat: household.lat,
            lng: household.lng,
            rejectionReason: null,
            avatarUrl: household.avatarUrl,
            avatarSemanticLabel: household.avatarSemanticLabel,
            surveyId: localSurveyId,
            isLocalDraft: true,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _loadLocalDraftsOnly(List<HouseholdModel> households) async {
    if (!_localDbService.isAvailable) return;
    try {
      final uid = _supabaseService.currentUser?.id;
      if (uid == null) return;
      final rows = await _localDbService.getSurveysForAgent(uid);
      final seenHouseholds = <String>{};
      for (final r in rows) {
        final hid = r['household_id'] as String? ?? '';
        final sid = r['survey_id'] as String? ?? '';
        final updatedAt = r['updated_at'] as String? ?? '';
        if (hid.isNotEmpty && sid.isNotEmpty && seenHouseholds.add(hid)) {
          households.add(HouseholdModel.fromLocalDraft(
            householdId: hid,
            surveyId: sid,
            updatedAt: updatedAt,
          ));
        }
      }
    } catch (_) {}
  }
}
