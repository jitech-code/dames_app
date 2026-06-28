import '../entities/online_game.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';

abstract class OnlineGameRepository {
  /// Crée une room en attente.
  /// [creatorColor] : couleur choisie par le créateur (prioritaire).
  Future<({String gameId, String roomCode})> createGame(
    String creatorPlayerId, {
    PieceColor creatorColor = PieceColor.white,
  });

  /// Rejoint une partie via room code.
  /// La couleur du joiner est déduite côté Supabase (opposée au créateur).
  Future<({
    String gameId,
    String creatorId,
    String creatorUsername,
    PieceColor creatorColor,
    PieceColor joinerColor,
    String? error,
  })> joinGame(String roomCode, String joinerPlayerId);

  /// Soumet un coup et synchronise l'état du plateau.
  Future<void> submitMove({
    required String gameId,
    required String playerId,
    required Move move,
    required GameEngine engine,
    required int moveNumber,
  });

  /// Finalise la partie et met à jour les stats des deux joueurs.
  Future<void> finalizeGame({
    required String gameId,
    required String? winnerId,
    required String whitePlayerId,
    required String blackPlayerId,
    required String result, // 'white_wins' | 'black_wins' | 'draw'
  });

  /// Stream Realtime des changements de la partie.
  Stream<OnlineGame> watchGame(String gameId);

  /// Stream Realtime des coups reçus.
  Stream<Map<String, dynamic>> watchMoves(String gameId);

  /// Récupère une partie par son ID.
  Future<OnlineGame?> getGame(String gameId);

  /// Marque la partie comme abandonnée (joueur qui quitte).
  Future<void> abandonGame(String gameId);
}