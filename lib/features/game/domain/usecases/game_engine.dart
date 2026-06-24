import 'package:dames_app/core/constants/game_constants.dart';
import '../entities/game_entities.dart';

class GameEngine {
  List<List<Piece>> board;
  Player currentPlayer;       // ← Player, plus int
  String gameStatus;
  List<Move> moveHistory;
  int whitePieceCount;
  int blackPieceCount;
  int movesWithoutCapture;

  GameEngine._({
    required this.board,
    required this.currentPlayer,
    required this.gameStatus,
    required this.moveHistory,
    required this.whitePieceCount,
    required this.blackPieceCount,
    required this.movesWithoutCapture,
  });

  factory GameEngine.newGame() {
    return GameEngine._(
      board: _createInitialBoard(),
      currentPlayer: GameConstants.playerWhite,
      gameStatus: GameConstants.resultInProgress,
      moveHistory: [],
      whitePieceCount: 20,
      blackPieceCount: 20,
      movesWithoutCapture: 0,
    );
  }

  factory GameEngine.cloned({
    required List<List<Piece>> board,
    required Player currentPlayer,
    required String gameStatus,
    required List<Move> moveHistory,
    required int whitePieceCount,
    required int blackPieceCount,
    required int movesWithoutCapture,
  }) {
    return GameEngine._(
      board: board,
      currentPlayer: currentPlayer,
      gameStatus: gameStatus,
      moveHistory: moveHistory,
      whitePieceCount: whitePieceCount,
      blackPieceCount: blackPieceCount,
      movesWithoutCapture: movesWithoutCapture,
    );
  }

  static List<List<Piece>> _createInitialBoard() {
    final board = List.generate(
      GameConstants.boardSize,
      (_) => List.generate(GameConstants.boardSize, (_) => const Piece.empty()),
    );
    for (int row = 0; row < GameConstants.boardSize; row++) {
      for (int col = 0; col < GameConstants.boardSize; col++) {
        if ((row + col) % 2 == 1) {
          if (row < 4) {
            board[row][col] = const Piece(type: PieceType.pawn, owner: Player.player2);
          } else if (row >= 6) {
            board[row][col] = const Piece(type: PieceType.pawn, owner: Player.player1);
          }
        }
      }
    }
    return board;
  }

  List<List<Piece>> _copyBoard() =>
      board.map((row) => List<Piece>.from(row)).toList();

  List<Move> getValidMoves() {
    final captures = _getAllCaptureMoves(currentPlayer, board);
    if (captures.isNotEmpty) {
      final max = captures.map((m) => m.captures.length).reduce((a, b) => a > b ? a : b);
      return captures.where((m) => m.captures.length == max).toList();
    }
    return _getAllSimpleMoves(currentPlayer, board);
  }

  List<Move> getValidMovesForPiece(Position pos) =>
      getValidMoves().where((m) => m.from == pos).toList();

  bool applyMove(Move move) {
    if (gameStatus != GameConstants.resultInProgress) return false;
    if (!getValidMoves().contains(move)) return false;

    final newBoard = _copyBoard();
    final piece = newBoard[move.from.row][move.from.col];
    newBoard[move.to.row][move.to.col] = piece;
    newBoard[move.from.row][move.from.col] = const Piece.empty();

    for (final cap in move.captures) {
      if (newBoard[cap.row][cap.col].isWhite) whitePieceCount--;
      if (newBoard[cap.row][cap.col].isBlack) blackPieceCount--;
      newBoard[cap.row][cap.col] = const Piece.empty();
    }

    // Promotion
    final moved = newBoard[move.to.row][move.to.col];
    if (moved.isWhite && move.to.row == 0 && moved.isPawn) {
      newBoard[move.to.row][move.to.col] = moved.promoteToKing();
    } else if (moved.isBlack && move.to.row == 9 && moved.isPawn) {
      newBoard[move.to.row][move.to.col] = moved.promoteToKing();
    }

    board = newBoard;
    moveHistory.add(move);
    movesWithoutCapture = move.isCapture ? 0 : movesWithoutCapture + 1;
    currentPlayer = currentPlayer == GameConstants.playerWhite
        ? GameConstants.playerBlack
        : GameConstants.playerWhite;

    _checkGameOver();
    return true;
  }

  void _checkGameOver() {
    if (movesWithoutCapture >= 50) {
      gameStatus = GameConstants.resultDraw;
      return;
    }
    final moves = getValidMoves();
    if (moves.isEmpty) {
      gameStatus = currentPlayer == GameConstants.playerWhite
          ? GameConstants.resultBlackWins
          : GameConstants.resultWhiteWins;
      return;
    }
    if (whitePieceCount == 0) gameStatus = GameConstants.resultBlackWins;
    else if (blackPieceCount == 0) gameStatus = GameConstants.resultWhiteWins;
  }

  bool get isGameOver => gameStatus != GameConstants.resultInProgress;

  // ── Move generation ────────────────────────────────────────

  List<Move> _getAllCaptureMoves(Player player, List<List<Piece>> b) {
    final moves = <Move>[];
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 10; c++) {
        final piece = b[r][c];
        if (piece.isEmpty || piece.owner != player) continue;
        final pos = Position(r, c);
        moves.addAll(piece.isKing
            ? _getKingCaptures(pos, b, [])
            : _getPawnCaptures(pos, b, []));
      }
    }
    return moves;
  }

  List<Move> _getAllSimpleMoves(Player player, List<List<Piece>> b) {
    final moves = <Move>[];
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 10; c++) {
        final piece = b[r][c];
        if (piece.isEmpty || piece.owner != player) continue;
        final pos = Position(r, c);
        moves.addAll(piece.isKing
            ? _getKingSimpleMoves(pos, b)
            : _getPawnSimpleMoves(pos, b));
      }
    }
    return moves;
  }

  List<Move> _getPawnSimpleMoves(Position pos, List<List<Piece>> b) {
    final moves = <Move>[];
    final piece = b[pos.row][pos.col];
    final dir = piece.isWhite ? -1 : 1;
    for (final dc in [-1, 1]) {
      final np = Position(pos.row + dir, pos.col + dc);
      if (np.isValid && b[np.row][np.col].isEmpty) {
        moves.add(Move(from: pos, to: np));
      }
    }
    return moves;
  }

  List<Move> _getPawnCaptures(
      Position pos, List<List<Piece>> b, List<Position> already) {
    final piece = b[pos.row][pos.col];
    final opponent =
        piece.isWhite ? GameConstants.playerBlack : GameConstants.playerWhite;
    final captures = <Move>[];
    for (final dr in [-1, 1]) {
      for (final dc in [-1, 1]) {
        final capPos  = Position(pos.row + dr, pos.col + dc);
        final landPos = Position(pos.row + dr * 2, pos.col + dc * 2);
        if (!capPos.isValid || !landPos.isValid) continue;
        final target = b[capPos.row][capPos.col];
        if (target.isEmpty || target.owner != opponent) continue;
        if (already.contains(capPos)) continue;
        if (!b[landPos.row][landPos.col].isEmpty) continue;

        final nb = b.map((row) => List<Piece>.from(row)).toList();
        nb[landPos.row][landPos.col] = nb[pos.row][pos.col];
        nb[pos.row][pos.col] = const Piece.empty();
        final newCap = [...already, capPos];
        final further = _getPawnCaptures(landPos, nb, newCap);
        if (further.isEmpty) {
          captures.add(Move(from: pos, to: landPos, captures: newCap));
        } else {
          for (final f in further) {
            captures.add(Move(from: pos, to: f.to, captures: f.captures));
          }
        }
      }
    }
    return captures;
  }

  List<Move> _getKingSimpleMoves(Position pos, List<List<Piece>> b) {
    final moves = <Move>[];
    for (final dr in [-1, 1]) {
      for (final dc in [-1, 1]) {
        int r = pos.row + dr, c = pos.col + dc;
        while (r >= 0 && r < 10 && c >= 0 && c < 10) {
          if (!b[r][c].isEmpty) break;
          moves.add(Move(from: pos, to: Position(r, c)));
          r += dr; c += dc;
        }
      }
    }
    return moves;
  }

  List<Move> _getKingCaptures(
      Position pos, List<List<Piece>> b, List<Position> already) {
    final piece = b[pos.row][pos.col];
    final opponent =
        piece.isWhite ? GameConstants.playerBlack : GameConstants.playerWhite;
    final captures = <Move>[];
    for (final dr in [-1, 1]) {
      for (final dc in [-1, 1]) {
        int r = pos.row + dr, c = pos.col + dc;
        Position? capPos;
        while (r >= 0 && r < 10 && c >= 0 && c < 10) {
          final cur = b[r][c];
          if (!cur.isEmpty) {
            if (cur.owner == opponent && !already.contains(Position(r, c))) {
              capPos = Position(r, c);
            }
            break;
          }
          r += dr; c += dc;
        }
        if (capPos == null) continue;
        r = capPos.row + dr; c = capPos.col + dc;
        while (r >= 0 && r < 10 && c >= 0 && c < 10) {
          if (!b[r][c].isEmpty) break;
          final landPos = Position(r, c);
          final nb = b.map((row) => List<Piece>.from(row)).toList();
          nb[landPos.row][landPos.col] = nb[pos.row][pos.col];
          nb[pos.row][pos.col] = const Piece.empty();
          final newCap = [...already, capPos!];
          final further = _getKingCaptures(landPos, nb, newCap);
          if (further.isEmpty) {
            captures.add(Move(from: pos, to: landPos, captures: newCap));
          } else {
            for (final f in further) {
              captures.add(Move(from: pos, to: f.to, captures: f.captures));
            }
          }
          r += dr; c += dc;
        }
      }
    }
    return captures;
  }
}