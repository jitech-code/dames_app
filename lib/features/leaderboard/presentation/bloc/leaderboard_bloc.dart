import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/usecases/leaderboard_usecases.dart';

// ─── EVENTS ────────────────────────────────────────────────────
abstract class LeaderboardEvent extends Equatable {
  @override List<Object?> get props => [];
}

class LeaderboardLoadRequested extends LeaderboardEvent {}
class LeaderboardRefreshRequested extends LeaderboardEvent {}
class LeaderboardStreamUpdated extends LeaderboardEvent {
  final List<LeaderboardEntry> entries;
  LeaderboardStreamUpdated(this.entries);
  @override List<Object?> get props => [entries];
}

// ─── STATE ─────────────────────────────────────────────────────
abstract class LeaderboardState extends Equatable {
  @override List<Object?> get props => [];
}

class LeaderboardInitial extends LeaderboardState {}
class LeaderboardLoading extends LeaderboardState {}

class LeaderboardLoaded extends LeaderboardState {
  final List<LeaderboardEntry> entries;
  final String? currentPlayerId;
  LeaderboardLoaded(this.entries, {this.currentPlayerId});
  @override List<Object?> get props => [entries, currentPlayerId];
}

class LeaderboardError extends LeaderboardState {
  final String message;
  LeaderboardError(this.message);
  @override List<Object?> get props => [message];
}

// ─── BLOC ──────────────────────────────────────────────────────
class LeaderboardBloc extends Bloc<LeaderboardEvent, LeaderboardState> {
  final GetLeaderboardUseCase _getLeaderboard;
  final String? currentPlayerId;
  StreamSubscription? _streamSub;

  LeaderboardBloc({
    required GetLeaderboardUseCase getLeaderboard,
    this.currentPlayerId,
  })  : _getLeaderboard = getLeaderboard,
        super(LeaderboardInitial()) {
    on<LeaderboardLoadRequested>(_onLoad);
    on<LeaderboardRefreshRequested>(_onRefresh);
    on<LeaderboardStreamUpdated>(_onStreamUpdated);
  }

  Future<void> _onLoad(LeaderboardLoadRequested event, Emitter<LeaderboardState> emit) async {
    emit(LeaderboardLoading());
    try {
      final entries = await _getLeaderboard.execute();
      emit(LeaderboardLoaded(entries, currentPlayerId: currentPlayerId));

      // Subscribe to real-time updates
      _streamSub?.cancel();
      _streamSub = _getLeaderboard.stream().listen((entries) {
        add(LeaderboardStreamUpdated(entries));
      });
    } catch (e) {
      emit(LeaderboardError('Impossible de charger le classement'));
    }
  }

  Future<void> _onRefresh(LeaderboardRefreshRequested event, Emitter<LeaderboardState> emit) async {
    try {
      final entries = await _getLeaderboard.execute();
      emit(LeaderboardLoaded(entries, currentPlayerId: currentPlayerId));
    } catch (_) {}
  }

  void _onStreamUpdated(LeaderboardStreamUpdated event, Emitter<LeaderboardState> emit) {
    emit(LeaderboardLoaded(event.entries, currentPlayerId: currentPlayerId));
  }

  @override
  Future<void> close() {
    _streamSub?.cancel();
    return super.close();
  }
}
