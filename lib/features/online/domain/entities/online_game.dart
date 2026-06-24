import 'package:equatable/equatable.dart';

enum OnlineGameStatus { waiting, inProgress, finished, abandoned }

class OnlineGame extends Equatable {
  final String id;
  final String roomCode;
  final String? playerWhiteId;
  final String? playerBlackId;
  final String? playerWhiteUsername;
  final String? playerBlackUsername;
  final OnlineGameStatus status;
  final String? winnerId;
  final String? gameResult;
  final List<List<int>>? boardState; // serialized board
  final int currentPlayer;
  final int moveCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OnlineGame({
    required this.id,
    required this.roomCode,
    this.playerWhiteId,
    this.playerBlackId,
    this.playerWhiteUsername,
    this.playerBlackUsername,
    required this.status,
    this.winnerId,
    this.gameResult,
    this.boardState,
    required this.currentPlayer,
    required this.moveCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OnlineGame.fromJson(Map<String, dynamic> json) {
    OnlineGameStatus parseStatus(String? s) {
      switch (s) {
        case 'in_progress': return OnlineGameStatus.inProgress;
        case 'finished':    return OnlineGameStatus.finished;
        case 'abandoned':   return OnlineGameStatus.abandoned;
        default:            return OnlineGameStatus.waiting;
      }
    }

    List<List<int>>? parseBoard(dynamic raw) {
      if (raw == null) return null;
      if (raw is List) {
        return raw.map<List<int>>((row) =>
          (row as List).map<int>((cell) => (cell as num).toInt()).toList()
        ).toList();
      }
      return null;
    }

    return OnlineGame(
      id:                   json['id'] as String,
      roomCode:             json['room_code'] as String? ?? '',
      playerWhiteId:        json['player_white_id'] as String?,
      playerBlackId:        json['player_black_id'] as String?,
      playerWhiteUsername:  json['white_username'] as String?,
      playerBlackUsername:  json['black_username'] as String?,
      status:               parseStatus(json['status'] as String?),
      winnerId:             json['winner_id'] as String?,
      gameResult:           json['game_result'] as String?,
      boardState:           parseBoard(json['board_state']),
      currentPlayer:        (json['current_player'] as num?)?.toInt() ?? 1,
      moveCount:            (json['move_count'] as num?)?.toInt() ?? 0,
      createdAt:            DateTime.parse(json['created_at'] as String),
      updatedAt:            DateTime.parse(json['updated_at'] as String),
    );
  }

  bool get isWaiting    => status == OnlineGameStatus.waiting;
  bool get isInProgress => status == OnlineGameStatus.inProgress;
  bool get isFinished   => status == OnlineGameStatus.finished;

  @override
  List<Object?> get props => [id, roomCode, status, currentPlayer, moveCount, updatedAt];
}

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
