import '../entities/online_game.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';

abstract class OnlineGameRepository {
  /// Create a new waiting game room. Returns (gameId, roomCode).
  Future<({String gameId, String roomCode})> createGame(String whitePlayerId);

  /// Join an existing game by room code.
  Future<({String gameId, String whitePlayerId, String whiteUsername, String? error})>
      joinGame(String roomCode, String blackPlayerId);

  /// Submit a move to Supabase and broadcast via Realtime.
  Future<void> submitMove({
    required String gameId,
    required String playerId,
    required Move move,
    required GameEngine engine,
    required int moveNumber,
  });

  /// Finalize game and update both players' stats.
  Future<void> finalizeGame({
    required String gameId,
    required String? winnerId,
    required String whitePlayerId,
    required String blackPlayerId,
    required String result,
  });

  /// Stream game state changes (Supabase Realtime).
  Stream<OnlineGame> watchGame(String gameId);

  /// Stream incoming moves for a game.
  Stream<Map<String, dynamic>> watchMoves(String gameId);

  /// Get game by id.
  Future<OnlineGame?> getGame(String gameId);

  /// Abandon a game (mark as abandoned).
  Future<void> abandonGame(String gameId);
}
