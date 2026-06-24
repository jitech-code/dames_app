import 'package:equatable/equatable.dart';
import '../../../auth/domain/entities/app_player.dart';

class LeaderboardEntry extends Equatable {
  final int rank;
  final AppPlayer player;

  const LeaderboardEntry({required this.rank, required this.player});

  @override
  List<Object?> get props => [rank, player];
}
