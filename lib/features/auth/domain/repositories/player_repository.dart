import '../entities/app_player.dart';

/// Contrat du dépôt joueur.
/// Utilise [AppPlayer] (anciennement Player) pour éviter le conflit
/// avec l'enum Player du moteur de jeu.
abstract class PlayerRepository {
  Future<AppPlayer?> getByUsername(String username);
  Future<AppPlayer> create(String username);
  Future<AppPlayer?> getById(String id);
  Future<void> touchLastSeen(String id);
}