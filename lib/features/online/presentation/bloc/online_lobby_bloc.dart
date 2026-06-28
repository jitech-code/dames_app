import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/online_game.dart';
import '../../domain/repositories/online_game_repository.dart';

// ═══════════════════════════════════════════════════════════════
// EVENTS
// ═══════════════════════════════════════════════════════════════

abstract class OnlineLobbyEvent extends Equatable {
  @override List<Object?> get props => [];
}

/// L'utilisateur clique "CRÉER LA PARTIE" avec la couleur choisie
class CreateGameRequested extends OnlineLobbyEvent {
  final String playerId;
  final PieceColor chosenColor;
  CreateGameRequested(this.playerId, this.chosenColor);
  @override List<Object?> get props => [playerId, chosenColor];
}

class JoinGameRequested extends OnlineLobbyEvent {
  final String roomCode;
  final String playerId;
  JoinGameRequested(this.roomCode, this.playerId);
  @override List<Object?> get props => [roomCode, playerId];
}

class _WaitingForOpponent extends OnlineLobbyEvent {
  final String gameId;
  final String roomCode;
  _WaitingForOpponent(this.gameId, this.roomCode);
  @override List<Object?> get props => [gameId, roomCode];
}

class _OpponentJoined extends OnlineLobbyEvent {
  final OnlineGame game;
  _OpponentJoined(this.game);
  @override List<Object?> get props => [game];
}

/// Room expirée sans être rejointe
class _RoomExpired extends OnlineLobbyEvent {}

class LobbyReset extends OnlineLobbyEvent {}

// ═══════════════════════════════════════════════════════════════
// STATES
// ═══════════════════════════════════════════════════════════════

abstract class OnlineLobbyState extends Equatable {
  @override List<Object?> get props => [];
}

class LobbyInitial extends OnlineLobbyState {}
class LobbyLoading extends OnlineLobbyState {}

class LobbyCreated extends OnlineLobbyState {
  final String gameId;
  final String roomCode;
  final PieceColor myColor;
  final DateTime expiresAt;

  LobbyCreated({
    required this.gameId,
    required this.roomCode,
    required this.myColor,
    required this.expiresAt,
  });

  @override List<Object?> get props => [gameId, roomCode, myColor, expiresAt];
}

class LobbyWaiting extends OnlineLobbyState {
  final String gameId;
  final String roomCode;
  final PieceColor myColor;
  final DateTime expiresAt;

  LobbyWaiting({
    required this.gameId,
    required this.roomCode,
    required this.myColor,
    required this.expiresAt,
  });

  @override List<Object?> get props => [gameId, roomCode, myColor, expiresAt];
}

/// Émis quand la room n'a pas été rejointe dans la minute
class LobbyRoomExpired extends OnlineLobbyState {}

class LobbyGameStarted extends OnlineLobbyState {
  final OnlineGame game;
  /// true = je joue les blancs
  final bool iAmWhite;
  /// Couleur visuelle de mes pions
  final PieceColor myColor;

  LobbyGameStarted({
    required this.game,
    required this.iAmWhite,
    required this.myColor,
  });

  @override List<Object?> get props => [game, iAmWhite, myColor];
}

class LobbyError extends OnlineLobbyState {
  final String message;
  LobbyError(this.message);
  @override List<Object?> get props => [message];
}

// ═══════════════════════════════════════════════════════════════
// BLOC
// ═══════════════════════════════════════════════════════════════

class OnlineLobbyBloc extends Bloc<OnlineLobbyEvent, OnlineLobbyState> {
  final OnlineGameRepository _repo;

  StreamSubscription<OnlineGame>? _gameSub;
  Timer? _expiryTimer;

  OnlineLobbyBloc({required OnlineGameRepository repo})
      : _repo = repo,
        super(LobbyInitial()) {
    on<CreateGameRequested>(_onCreate);
    on<JoinGameRequested>(_onJoin);
    on<_WaitingForOpponent>(_onWaiting);
    on<_OpponentJoined>(_onOpponentJoined);
    on<_RoomExpired>(_onRoomExpired);
    on<LobbyReset>(_onReset);
  }

  // ── Créer une partie ──────────────────────────────────────────

  Future<void> _onCreate(
    CreateGameRequested event,
    Emitter<OnlineLobbyState> emit,
  ) async {
    emit(LobbyLoading());
    try {
      final result = await _repo.createGame(
        event.playerId,
        creatorColor: event.chosenColor,
      );
 
      final expiresAt = DateTime.now().add(const Duration(minutes: 1));
 
      emit(LobbyCreated(
        gameId:    result.gameId,
        roomCode:  result.roomCode,
        myColor:   event.chosenColor,
        expiresAt: expiresAt,
      ));
 
      add(_WaitingForOpponent(result.gameId, result.roomCode));
 
    } catch (e) {
      // Affiche l'erreur RÉELLE dans l'UI pour diagnostic
      // → Retire ce message et remets le message générique une fois corrigé
      emit(LobbyError('DEBUG: $e'));
    }
  }

  // ── Rejoindre une partie ──────────────────────────────────────
  Future<void> _onJoin(
    JoinGameRequested event,
    Emitter<OnlineLobbyState> emit,
  ) async {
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

      // Le joiner reçoit la couleur opposée au créateur
      final myColor = game.creatorColor.opposite;
      final iAmWhite = myColor == PieceColor.white;

      emit(LobbyGameStarted(
        game:      game,
        iAmWhite:  iAmWhite,
        myColor:   myColor,
      ));
    } catch (e) {
      emit(LobbyError('Code invalide ou partie expirée.'));
    }
  }

  // ── Attente adversaire + timer expiration ─────────────────────
  Future<void> _onWaiting(
    _WaitingForOpponent event,
    Emitter<OnlineLobbyState> emit,
  ) async {
    final created = state as LobbyCreated;

    emit(LobbyWaiting(
      gameId:    created.gameId,
      roomCode:  created.roomCode,
      myColor:   created.myColor,
      expiresAt: created.expiresAt,
    ));

    // Timer local : si la room expire côté client avant que l'adversaire rejoigne
    _expiryTimer?.cancel();
    _expiryTimer = Timer(
      created.expiresAt.difference(DateTime.now()),
      () => add(_RoomExpired()),
    );

    // Watch Realtime
    _gameSub?.cancel();
    _gameSub = _repo.watchGame(event.gameId).listen((game) {
      if (game.isInProgress) {
        _expiryTimer?.cancel();
        add(_OpponentJoined(game));
      } else if (game.isAbandoned || game.isExpired) {
        _expiryTimer?.cancel();
        add(_RoomExpired());
      }
    });
  }

  // ── Adversaire a rejoint ──────────────────────────────────────
  void _onOpponentJoined(
    _OpponentJoined event,
    Emitter<OnlineLobbyState> emit,
  ) {
    _gameSub?.cancel();
    final game = event.game;

    // Le créateur est toujours celui qui a choisi sa couleur
    final myColor = game.creatorColor;
    emit(LobbyGameStarted(
      game:     game,
      iAmWhite: myColor == PieceColor.white,
      myColor:  myColor,
    ));
  }

  // ── Room expirée ──────────────────────────────────────────────
  void _onRoomExpired(
    _RoomExpired event,
    Emitter<OnlineLobbyState> emit,
  ) {
    _gameSub?.cancel();
    emit(LobbyRoomExpired());
  }

  // ── Reset ─────────────────────────────────────────────────────
  void _onReset(LobbyReset event, Emitter<OnlineLobbyState> emit) {
    _gameSub?.cancel();
    _expiryTimer?.cancel();
    emit(LobbyInitial());
  }

  @override
  Future<void> close() {
    _gameSub?.cancel();
    _expiryTimer?.cancel();
    return super.close();
  }
}