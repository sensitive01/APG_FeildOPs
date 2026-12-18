import 'package:equatable/equatable.dart';
import '../../models/household_model.dart';

abstract class HouseholdsState extends Equatable {
  const HouseholdsState();

  @override
  List<Object?> get props => [];
}

class HouseholdsInitial extends HouseholdsState {
  const HouseholdsInitial();
}

class HouseholdsLoading extends HouseholdsState {
  const HouseholdsLoading();
}

class HouseholdsLoaded extends HouseholdsState {
  final List<HouseholdModel> allHouseholds;
  final List<HouseholdModel> filteredHouseholds;
  final String selectedFilter;
  final String searchQuery;
  final int pendingCount;
  final int correctionCount;
  final int approvedCount;
  final int totalAssignedCount;
  final bool hasMore;
  final bool isLoadingMore;

  const HouseholdsLoaded({
    required this.allHouseholds,
    required this.filteredHouseholds,
    this.selectedFilter = 'All',
    this.searchQuery = '',
    required this.pendingCount,
    required this.correctionCount,
    required this.approvedCount,
    int? totalAssignedCount,
    this.hasMore = false,
    this.isLoadingMore = false,
  }) : totalAssignedCount = totalAssignedCount ?? allHouseholds.length;

  HouseholdsLoaded copyWith({
    List<HouseholdModel>? allHouseholds,
    List<HouseholdModel>? filteredHouseholds,
    String? selectedFilter,
    String? searchQuery,
    int? pendingCount,
    int? correctionCount,
    int? approvedCount,
    int? totalAssignedCount,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return HouseholdsLoaded(
      allHouseholds: allHouseholds ?? this.allHouseholds,
      filteredHouseholds: filteredHouseholds ?? this.filteredHouseholds,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      pendingCount: pendingCount ?? this.pendingCount,
      correctionCount: correctionCount ?? this.correctionCount,
      approvedCount: approvedCount ?? this.approvedCount,
      totalAssignedCount: totalAssignedCount ?? this.totalAssignedCount,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [
        allHouseholds,
        filteredHouseholds,
        selectedFilter,
        searchQuery,
        pendingCount,
        correctionCount,
        approvedCount,
        totalAssignedCount,
        hasMore,
        isLoadingMore,
      ];
}

class HouseholdsError extends HouseholdsState {
  final String message;

  const HouseholdsError(this.message);

  @override
  List<Object?> get props => [message];
}
