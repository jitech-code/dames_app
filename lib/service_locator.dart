import 'features/auth/data/datasources/player_supabase_datasource.dart';
import 'features/auth/data/repositories/player_repository_impl.dart';
import 'features/auth/domain/repositories/player_repository.dart';
import 'features/auth/domain/usecases/auth_usecases.dart';
import 'features/leaderboard/domain/usecases/leaderboard_usecases.dart';
import 'features/online/data/datasources/online_game_datasource.dart';
import 'features/online/data/repositories/online_game_repository_impl.dart';
import 'features/online/domain/repositories/online_game_repository.dart';

class ServiceLocator {
  static ServiceLocator? _instance;
  static ServiceLocator get instance => _instance ??= ServiceLocator._();
  ServiceLocator._();

  late final PlayerSupabaseDatasource playerDatasource =
      PlayerSupabaseDatasource();
  late final OnlineGameDatasource onlineGameDatasource =
      OnlineGameDatasource();
  late final PlayerRepository playerRepository =
      PlayerRepositoryImpl(playerDatasource);
  late final OnlineGameRepository onlineGameRepository =
      OnlineGameRepositoryImpl(onlineGameDatasource);
  late final LoginOrRegisterUseCase loginOrRegister =
      LoginOrRegisterUseCase(playerRepository);
  late final LoadCurrentPlayerUseCase loadCurrentPlayer =
      LoadCurrentPlayerUseCase(playerRepository);
  late final LogoutUseCase logout = LogoutUseCase();
  late final GetLeaderboardUseCase getLeaderboard =
      GetLeaderboardUseCase(playerDatasource);
}

// Alias global — app_router.dart fait "sl.loginOrRegister" etc.
final sl = ServiceLocator.instance;