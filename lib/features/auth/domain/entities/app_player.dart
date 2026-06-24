import 'package:equatable/equatable.dart';

/// Entité utilisateur Supabase.
/// Renommée [AppPlayer] pour éviter le conflit de nommage avec
/// l'enum [Player] défini dans game_constants.dart.
class AppPlayer extends Equatable {
  final String id;
  final String username;
  final int wins;
  final int losses;
  final int draws;
  final int totalGames;
  final double winRate;
  final int rank;
  final DateTime createdAt;
  final DateTime lastSeenAt;

  const AppPlayer({
    required this.id,
    required this.username,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.totalGames = 0,
    this.winRate = 0.0,
    this.rank = 0,
    required this.createdAt,
    required this.lastSeenAt,
  });

  factory AppPlayer.fromJson(Map<String, dynamic> json) {
    return AppPlayer(
      id:         json['id'] as String,
      username:   json['username'] as String,
      wins:       (json['wins'] as num?)?.toInt() ?? 0,
      losses:     (json['losses'] as num?)?.toInt() ?? 0,
      draws:      (json['draws'] as num?)?.toInt() ?? 0,
      totalGames: (json['total_games'] as num?)?.toInt() ?? 0,
      winRate:    (json['win_rate'] as num?)?.toDouble() ?? 0.0,
      rank:       (json['rank'] as num?)?.toInt() ?? 0,
      createdAt:  DateTime.parse(json['created_at'] as String),
      lastSeenAt: DateTime.parse(json['last_seen_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id':           id,
    'username':     username,
    'wins':         wins,
    'losses':       losses,
    'draws':        draws,
    'total_games':  totalGames,
    'win_rate':     winRate,
    'rank':         rank,
    'created_at':   createdAt.toIso8601String(),
    'last_seen_at': lastSeenAt.toIso8601String(),
  };

  AppPlayer copyWith({
    String? id,
    String? username,
    int? wins,
    int? losses,
    int? draws,
    int? totalGames,
    double? winRate,
    int? rank,
    DateTime? createdAt,
    DateTime? lastSeenAt,
  }) =>
      AppPlayer(
        id:         id ?? this.id,
        username:   username ?? this.username,
        wins:       wins ?? this.wins,
        losses:     losses ?? this.losses,
        draws:      draws ?? this.draws,
        totalGames: totalGames ?? this.totalGames,
        winRate:    winRate ?? this.winRate,
        rank:       rank ?? this.rank,
        createdAt:  createdAt ?? this.createdAt,
        lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      );

  String get winRateDisplay => '${winRate.toStringAsFixed(1)}%';

  @override
  List<Object?> get props => [
    id, username, wins, losses, draws, totalGames, winRate, rank,
  ];
}