import 'package:shared_preferences/shared_preferences.dart';
import '../entities/app_player.dart';
import '../repositories/player_repository.dart';
import '../../../../core/constants/app_constants.dart';

/// Login or auto-register a player by username.
/// If the username already exists → logs in.
/// If not → creates a new player.
class LoginOrRegisterUseCase {
  final PlayerRepository _repo;

  LoginOrRegisterUseCase(this._repo);

  Future<AppPlayer> execute(String username) async {
    AppPlayer? player = await _repo.getByUsername(username);

    if (player == null) {
      player = await _repo.create(username);
    } else {
      await _repo.touchLastSeen(player.id);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefPlayerName, player.username);
    await prefs.setString(AppConstants.prefPlayerId, player.id);

    return player;
  }
}

/// Load current player from local storage, then refresh from Supabase.
class LoadCurrentPlayerUseCase {
  final PlayerRepository _repo;

  LoadCurrentPlayerUseCase(this._repo);

  Future<AppPlayer?> execute() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(AppConstants.prefPlayerId);
    if (id == null) return null;

    final player = await _repo.getById(id);
    if (player != null) {
      await _repo.touchLastSeen(id);
    }
    return player;
  }
}

/// Logout — clears local storage
class LogoutUseCase {
  Future<void> execute() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefPlayerName);
    await prefs.remove(AppConstants.prefPlayerId);
  }
}