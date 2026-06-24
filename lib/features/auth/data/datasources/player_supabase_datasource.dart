import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/app_player.dart';
import '../../../../core/services/supabase_service.dart';

class PlayerSupabaseDatasource {
  final SupabaseClient _client = SupabaseService.client;

  Future<AppPlayer?> getByUsername(String username) async {
    final res = await _client
        .from(SupabaseService.playersTable)
        .select()
        .eq('username', username)
        .maybeSingle();
    if (res == null) return null;
    return AppPlayer.fromJson(res);
  }

  Future<AppPlayer?> getById(String id) async {
    final res = await _client
        .from(SupabaseService.playersTable)
        .select()
        .eq('id', id)
        .maybeSingle();
    if (res == null) return null;
    return AppPlayer.fromJson(res);
  }

  Future<AppPlayer> create(String username) async {
    final res = await _client
        .from(SupabaseService.playersTable)
        .insert({'username': username})
        .select()
        .single();
    return AppPlayer.fromJson(res);
  }

  Future<void> touchLastSeen(String playerId) async {
    await _client
        .from(SupabaseService.playersTable)
        .update({'last_seen_at': DateTime.now().toIso8601String()})
        .eq('id', playerId);
  }

  Future<List<AppPlayer>> getLeaderboard({int limit = 50}) async {
    final res = await _client
        .from(SupabaseService.playersTable)
        .select()
        .order('wins', ascending: false)
        .order('win_rate', ascending: false)
        .limit(limit);
    final list = (res as List).map((e) => AppPlayer.fromJson(e)).toList();
    // Inject rank based on position
    return List.generate(list.length, (i) => list[i].copyWith(rank: i + 1));
  }

  Future<int> getRank(String playerId) async {
    // Count how many players have more wins
    final player = await getById(playerId);
    if (player == null) return 0;
    final res = await _client
        .from(SupabaseService.playersTable)
        .select('id')
        .gt('wins', player.wins);
    return (res as List).length + 1;
  }

  /// Stream leaderboard in real-time
  Stream<List<AppPlayer>> leaderboardStream({int limit = 50}) {
    return _client
        .from(SupabaseService.playersTable)
        .stream(primaryKey: ['id'])
        .order('wins', ascending: false)
        .limit(limit)
        .map((rows) {
          final list = rows.map((e) => AppPlayer.fromJson(e)).toList();
          return List.generate(list.length, (i) => list[i].copyWith(rank: i + 1));
        });
  }
}
