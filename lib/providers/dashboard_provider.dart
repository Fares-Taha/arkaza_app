import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository();
});

class DashboardState {
  final bool isLoading;
  final Map<String, int> stats;
  final List<Map<String, dynamic>> salesPerformance;
  final Map<String, dynamic> propertyStats;
  final String? error;

  const DashboardState({
    this.isLoading = false,
    this.stats = const {},
    this.salesPerformance = const [],
    this.propertyStats = const {},
    this.error,
  });

  DashboardState copyWith({
    bool? isLoading,
    Map<String, int>? stats,
    List<Map<String, dynamic>>? salesPerformance,
    Map<String, dynamic>? propertyStats,
    String? error,
  }) =>
      DashboardState(
        isLoading: isLoading ?? this.isLoading,
        stats: stats ?? this.stats,
        salesPerformance: salesPerformance ?? this.salesPerformance,
        propertyStats: propertyStats ?? this.propertyStats,
        error: error,
      );
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  final DashboardRepository _repository;

  DashboardNotifier(this._repository) : super(const DashboardState()) {
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true);
    try {
      final stats = await _repository.getDashboardStats();
      final salesPerformance = await _repository.getSalesPerformance();
      final propertyStats = await _repository.getPropertyStats();
      state = state.copyWith(
        isLoading: false,
        stats: stats,
        salesPerformance: salesPerformance,
        propertyStats: propertyStats,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() async {
    await loadDashboard();
  }
}

final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  return DashboardNotifier(ref.read(dashboardRepositoryProvider));
});
