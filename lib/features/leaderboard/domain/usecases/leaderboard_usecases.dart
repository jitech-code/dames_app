import '../entities/leaderboard_entry.dart';
import '../../../auth/data/datasources/player_supabase_datasource.dart';

class GetLeaderboardUseCase {
  final PlayerSupabaseDatasource _datasource;

  GetLeaderboardUseCase(this._datasource);

  Future<List<LeaderboardEntry>> execute({int limit = 50}) async {
    final players = await _datasource.getLeaderboard(limit: limit);
    return players
        .asMap()
        .entries
        .map((e) => LeaderboardEntry(rank: e.key + 1, player: e.value))
        .toList();
  }

  Stream<List<LeaderboardEntry>> stream({int limit = 50}) {
    return _datasource.leaderboardStream(limit: limit).map(
      (players) => players
          .asMap()
          .entries
          .map((e) => LeaderboardEntry(rank: e.key + 1, player: e.value))
          .toList(),
    );
  }
}
