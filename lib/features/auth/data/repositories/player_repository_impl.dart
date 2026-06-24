import '../../domain/entities/app_player.dart';
import '../../domain/repositories/player_repository.dart';
import '../datasources/player_supabase_datasource.dart';

class PlayerRepositoryImpl implements PlayerRepository {
  final PlayerSupabaseDatasource _datasource;

  PlayerRepositoryImpl(this._datasource);
  
  @override
  Future<AppPlayer?> getByUsername(String username) =>
      _datasource.getByUsername(username);

  @override
  Future<AppPlayer?> getById(String id) => _datasource.getById(id);

  @override
  Future<AppPlayer> create(String username) => _datasource.create(username);

  @override
  Future<void> touchLastSeen(String playerId) =>
      _datasource.touchLastSeen(playerId);

  @override
  Future<List<AppPlayer>> getLeaderboard({int limit = 50}) =>
      _datasource.getLeaderboard(limit: limit);

  @override
  Future<int> getRank(String playerId) => _datasource.getRank(playerId);

  /// Real-time stream for leaderboard
  Stream<List<AppPlayer>> leaderboardStream({int limit = 50}) =>
      _datasource.leaderboardStream(limit: limit);
}
