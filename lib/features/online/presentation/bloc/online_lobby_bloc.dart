import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/online_game.dart';
import '../../domain/repositories/online_game_repository.dart';

// ─── EVENTS ────────────────────────────────────────────────────

abstract class OnlineLobbyEvent extends Equatable {
  @override List<Object?> get props => [];
}

class CreateGameRequested extends OnlineLobbyEvent {
  final String playerId;
  CreateGameRequested(this.playerId);
  @override List<Object?> get props => [playerId];
}

class JoinGameRequested extends OnlineLobbyEvent {
  final String roomCode;
  final String playerId;
  JoinGameRequested(this.roomCode, this.playerId);
  @override List<Object?> get props => [roomCode, playerId];
}

class WaitingForOpponent extends OnlineLobbyEvent {
  final String gameId;
  WaitingForOpponent(this.gameId);
  @override List<Object?> get props => [gameId];
}

class OpponentJoined extends OnlineLobbyEvent {
  final OnlineGame game;
  OpponentJoined(this.game);
  @override List<Object?> get props => [game];
}

class LobbyReset extends OnlineLobbyEvent {}

// ─── STATES ────────────────────────────────────────────────────

abstract class OnlineLobbyState extends Equatable {
  @override List<Object?> get props => [];
}

class LobbyInitial extends OnlineLobbyState {}
class LobbyLoading extends OnlineLobbyState {}

class LobbyCreated extends OnlineLobbyState {
  final String gameId;
  final String roomCode;
  LobbyCreated({required this.gameId, required this.roomCode});
  @override List<Object?> get props => [gameId, roomCode];
}

class LobbyWaiting extends OnlineLobbyState {
  final String gameId;
  final String roomCode;
  LobbyWaiting({required this.gameId, required this.roomCode});
  @override List<Object?> get props => [gameId, roomCode];
}

class LobbyJoined extends OnlineLobbyState {
  final String gameId;
  final String opponentName;
  final bool isWhite; // true = I'm white, false = I'm black
  LobbyJoined({required this.gameId, required this.opponentName, required this.isWhite});
  @override List<Object?> get props => [gameId, opponentName, isWhite];
}

class LobbyGameStarted extends OnlineLobbyState {
  final OnlineGame game;
  final bool isWhite;
  LobbyGameStarted({required this.game, required this.isWhite});
  @override List<Object?> get props => [game, isWhite];
}

class LobbyError extends OnlineLobbyState {
  final String message;
  LobbyError(this.message);
  @override List<Object?> get props => [message];
}

// ─── BLOC ──────────────────────────────────────────────────────

class OnlineLobbyBloc extends Bloc<OnlineLobbyEvent, OnlineLobbyState> {
  final OnlineGameRepository _repo;
  StreamSubscription<OnlineGame>? _gameSub;

  OnlineLobbyBloc({required OnlineGameRepository repo})
      : _repo = repo,
        super(LobbyInitial()) {
    on<CreateGameRequested>(_onCreate);
    on<JoinGameRequested>(_onJoin);
    on<WaitingForOpponent>(_onWaiting);
    on<OpponentJoined>(_onOpponentJoined);
    on<LobbyReset>(_onReset);
  }

  Future<void> _onCreate(CreateGameRequested event, Emitter<OnlineLobbyState> emit) async {
    emit(LobbyLoading());
    try {
      final result = await _repo.createGame(event.playerId);
      emit(LobbyCreated(gameId: result.gameId, roomCode: result.roomCode));

      // Start watching for opponent to join
      add(WaitingForOpponent(result.gameId));
    } catch (e) {
      emit(LobbyError('Impossible de créer la partie. Vérifie ta connexion.'));
    }
  }

  Future<void> _onJoin(JoinGameRequested event, Emitter<OnlineLobbyState> emit) async {
    emit(LobbyLoading());
    try {
      final result = await _repo.joinGame(event.roomCode, event.playerId);
      if (result.error != null) {
        emit(LobbyError(result.error!));
        return;
      }

      final game = await _repo.getGame(result.gameId);
      if (game == null) {
        emit(LobbyError('Partie introuvable.'));
        return;
      }

      // I joined as black — game should now be in_progress
      emit(LobbyGameStarted(game: game, isWhite: false));
    } catch (e) {
      emit(LobbyError('Code invalide ou partie expirée.'));
    }
  }

  Future<void> _onWaiting(WaitingForOpponent event, Emitter<OnlineLobbyState> emit) async {
    emit(LobbyWaiting(
      gameId: (state as LobbyCreated).gameId,
      roomCode: (state as LobbyCreated).roomCode,
    ));

    _gameSub?.cancel();
    _gameSub = _repo.watchGame(event.gameId).listen((game) {
      if (game.isInProgress) {
        add(OpponentJoined(game));
      }
    });
  }

  void _onOpponentJoined(OpponentJoined event, Emitter<OnlineLobbyState> emit) {
    _gameSub?.cancel();
    emit(LobbyGameStarted(game: event.game, isWhite: true));
  }

  void _onReset(LobbyReset event, Emitter<OnlineLobbyState> emit) {
    _gameSub?.cancel();
    emit(LobbyInitial());
  }

  @override
  Future<void> close() {
    _gameSub?.cancel();
    return super.close();
  }
}
