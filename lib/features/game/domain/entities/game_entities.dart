import 'package:dames_app/core/constants/game_constants.dart';

// ════════════════════════════════════════════════════
// Position
// ════════════════════════════════════════════════════
class Position {
  final int row;
  final int col;

  const Position(this.row, this.col);

  bool get isValid =>
      row >= 0 && row < GameConstants.boardSize &&
      col >= 0 && col < GameConstants.boardSize;

  @override
  bool operator ==(Object other) =>
      other is Position && other.row == row && other.col == col;

  @override
  int get hashCode => row * 10 + col;

  @override
  String toString() => '($row,$col)';
}

// ════════════════════════════════════════════════════
// Piece
// ════════════════════════════════════════════════════
class Piece {
  final PieceType type;
  final Player owner;

  const Piece({required this.type, required this.owner});

  const Piece.empty()
      : type = PieceType.pawn,
        owner = Player.none;

  bool get isEmpty => owner == Player.none;
  bool get isWhite => owner == Player.player1;
  bool get isBlack => owner == Player.player2;
  bool get isKing  => type == PieceType.king && !isEmpty;
  bool get isPawn  => type == PieceType.pawn && !isEmpty;

  Player get player => owner;

  Piece promoteToKing() => Piece(type: PieceType.king, owner: owner);
  Piece promoted()      => promoteToKing();

  Piece copyWith({PieceType? type, Player? owner}) =>
      Piece(type: type ?? this.type, owner: owner ?? this.owner);

  @override
  String toString() => isEmpty ? 'empty' : '${owner.name}-${type.name}';
}

// ════════════════════════════════════════════════════
// Move
// ════════════════════════════════════════════════════
class Move {
  final Position from;
  final Position to;
  final List<Position> captures;

  const Move({
    required this.from,
    required this.to,
    this.captures = const [],
  });

  bool get isCapture    => captures.isNotEmpty;
  int  get captureCount => captures.length;

  Move withCapture(Position captured) =>
      Move(from: from, to: to, captures: [...captures, captured]);

  Move withTo(Position newTo) =>
      Move(from: from, to: newTo, captures: captures);

  /// Deux moves sont égaux si from, to et captures sont identiques.
  /// Sans ce == , List.contains() compare par référence → toujours false
  /// → applyMove retourne false car getValidMoves().contains(move) échoue.
  @override
  bool operator ==(Object other) {
    if (other is! Move) return false;
    if (from != other.from || to != other.to) return false;
    if (captures.length != other.captures.length) return false;
    for (int i = 0; i < captures.length; i++) {
      if (captures[i] != other.captures[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(from, to, Object.hashAll(captures));

  @override
  String toString() => '$from → $to${isCapture ? ' x$captureCount' : ''}';
}