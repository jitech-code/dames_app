import 'package:equatable/equatable.dart';

// ─── Enum couleur pion ─────────────────────────────────────────
enum PieceColor {
  white,
  black;

  PieceColor get opposite => this == PieceColor.white ? PieceColor.black : PieceColor.white;

  String get label => this == PieceColor.white ? 'Blancs' : 'Noirs';

  String get dbValue => name; // 'white' | 'black'

  static PieceColor fromDb(String? value) =>
      value == 'black' ? PieceColor.black : PieceColor.white;
}

// ─── Status ────────────────────────────────────────────────────
enum OnlineGameStatus { waiting, inProgress, finished, abandoned }

// ─── Entity ────────────────────────────────────────────────────
class OnlineGame extends Equatable {
  final String id;
  final String roomCode;

  final String? playerWhiteId;
  final String? playerBlackId;
  final String? playerWhiteUsername;
  final String? playerBlackUsername;

  /// ID du joueur qui a créé la room
  final String? creatorId;

  /// Couleur choisie par le créateur
  final PieceColor creatorColor;

  final OnlineGameStatus status;
  final String? winnerId;
  final String? gameResult;
  final List<List<int>>? boardState;
  final int currentPlayer;
  final int moveCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Expiration de la room (null une fois rejointe)
  final DateTime? expiresAt;

  const OnlineGame({
    required this.id,
    required this.roomCode,
    this.playerWhiteId,
    this.playerBlackId,
    this.playerWhiteUsername,
    this.playerBlackUsername,
    this.creatorId,
    required this.creatorColor,
    required this.status,
    this.winnerId,
    this.gameResult,
    this.boardState,
    required this.currentPlayer,
    required this.moveCount,
    required this.createdAt,
    required this.updatedAt,
    this.expiresAt,
  });

  // ── Factory ─────────────────────────────────────────────────
  factory OnlineGame.fromJson(Map<String, dynamic> json) {
    OnlineGameStatus parseStatus(String? s) => switch (s) {
          'in_progress' => OnlineGameStatus.inProgress,
          'finished'    => OnlineGameStatus.finished,
          'abandoned'   => OnlineGameStatus.abandoned,
          _             => OnlineGameStatus.waiting,
        };

    List<List<int>>? parseBoard(dynamic raw) {
      if (raw == null) return null;
      if (raw is List) {
        return raw.map<List<int>>(
          (row) => (row as List).map<int>((c) => (c as num).toInt()).toList(),
        ).toList();
      }
      return null;
    }

    return OnlineGame(
      id:                  json['id'] as String,
      roomCode:            json['room_code'] as String? ?? '',
      playerWhiteId:       json['player_white_id'] as String?,
      playerBlackId:       json['player_black_id'] as String?,
      playerWhiteUsername: json['white_username'] as String?,
      playerBlackUsername: json['black_username'] as String?,
      creatorId:           json['creator_id'] as String?,
      creatorColor:        PieceColor.fromDb(json['creator_color'] as String?),
      status:              parseStatus(json['status'] as String?),
      winnerId:            json['winner_id'] as String?,
      gameResult:          json['game_result'] as String?,
      boardState:          parseBoard(json['board_state']),
      currentPlayer:       (json['current_player'] as num?)?.toInt() ?? 1,
      moveCount:           (json['move_count'] as num?)?.toInt() ?? 0,
      createdAt:           DateTime.parse(json['created_at'] as String),
      updatedAt:           DateTime.parse(json['updated_at'] as String),
      expiresAt:           json['expires_at'] != null
                             ? DateTime.parse(json['expires_at'] as String)
                             : null,
    );
  }

  // ── Helpers ─────────────────────────────────────────────────
  bool get isWaiting    => status == OnlineGameStatus.waiting;
  bool get isInProgress => status == OnlineGameStatus.inProgress;
  bool get isFinished   => status == OnlineGameStatus.finished;
  bool get isAbandoned  => status == OnlineGameStatus.abandoned;
  bool get isExpired    => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  @override
  List<Object?> get props => [
        id, roomCode, status, currentPlayer, moveCount, updatedAt, creatorColor,
      ];
}

// ─── Move payload (inchangé) ──────────────────────────────────
class OnlineMovePayload extends Equatable {
  final String gameId;
  final String playerId;
  final int fromRow, fromCol, toRow, toCol;
  final List<Map<String, int>> captures;
  final List<List<int>> boardState;
  final int nextPlayer;
  final int moveNumber;

  const OnlineMovePayload({
    required this.gameId,
    required this.playerId,
    required this.fromRow,
    required this.fromCol,
    required this.toRow,
    required this.toCol,
    required this.captures,
    required this.boardState,
    required this.nextPlayer,
    required this.moveNumber,
  });

  @override
  List<Object?> get props => [gameId, moveNumber];
}