import '../../domain/entities/online_game.dart';
import '../../domain/repositories/online_game_repository.dart';
import '../../data/datasources/online_game_datasource.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';

class OnlineGameRepositoryImpl implements OnlineGameRepository {
  final OnlineGameDatasource _datasource;
  OnlineGameRepositoryImpl(this._datasource);

  @override
  Future<({String gameId, String roomCode})> createGame(
    String creatorPlayerId, {
    PieceColor creatorColor = PieceColor.white,
  }) =>
      _datasource.createGame(creatorPlayerId, creatorColor: creatorColor);

  @override
  Future<({
    String     gameId,
    String     creatorId,
    String     creatorUsername,
    PieceColor creatorColor,
    PieceColor joinerColor,
    String?    error,
  })> joinGame(String roomCode, String joinerPlayerId) =>
      _datasource.joinGame(roomCode, joinerPlayerId);

  @override
  Future<void> submitMove({
    required String     gameId,
    required String     playerId,
    required Move       move,
    required GameEngine engine,
    required int        moveNumber,
  }) =>
      _datasource.submitMove(
        gameId:      gameId,
        playerId:    playerId,
        move:        move,
        engine:      engine,
        moveNumber:  moveNumber,
      );

  @override
  Future<void> finalizeGame({
    required String  gameId,
    required String? winnerId,
    required String  whitePlayerId,
    required String  blackPlayerId,
    required String  result,
  }) =>
      _datasource.finalizeGame(
        gameId:        gameId,
        winnerId:      winnerId,
        whitePlayerId: whitePlayerId,
        blackPlayerId: blackPlayerId,
        result:        result,
      );

  @override
  Stream<OnlineGame> watchGame(String gameId) =>
      _datasource.watchGame(gameId);

  @override
  Stream<Map<String, dynamic>> watchMoves(String gameId) =>
      _datasource.watchMoves(gameId);

  @override
  Future<OnlineGame?> getGame(String gameId) =>
      _datasource.getGame(gameId);

  @override
  Future<void> abandonGame(String gameId) =>
      _datasource.abandonGame(gameId);
}