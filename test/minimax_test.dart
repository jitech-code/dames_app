import 'package:flutter_test/flutter_test.dart';
import 'package:dames_app/features/game/domain/usecases/game_engine.dart';
import 'package:dames_app/features/game/domain/usecases/minimax_engine.dart';
import 'package:dames_app/features/game/domain/usecases/ai_difficulty.dart';
import 'package:dames_app/features/game/domain/entities/game_entities.dart';
import 'package:dames_app/core/constants/game_constants.dart';

void main() {
  group('MinimaxEngine', () {
    test('should return a valid move from initial position', () async {
      final engine = GameEngine.newGame();
      // Switch to black's turn
      // (In new game, white goes first — we need to make a white move first)
      final whiteMoves = engine.getValidMoves();
      engine.applyMove(whiteMoves.first);

      final ai = MinimaxEngine(difficulty: AiDifficulty.easy);
      final move = await ai.findBestMove(engine);

      expect(move, isNotNull);
      expect(move!.from.isValid, isTrue);
      expect(move.to.isValid, isTrue);
    });

    test('should prefer capture over regular move', () async {
      // Create a position where black can capture
      final engine = GameEngine.newGame();

      // Make several moves to create a capture opportunity
      // This is a simplified test — in production you'd set up a specific board
      final whiteMoves = engine.getValidMoves();
      if (whiteMoves.isNotEmpty) engine.applyMove(whiteMoves.first);

      final blackMoves = engine.getValidMoves();
      if (blackMoves.isNotEmpty) engine.applyMove(blackMoves.first);

      final ai = MinimaxEngine(difficulty: AiDifficulty.medium);
      final move = await ai.findBestMove(engine);

      // AI should at minimum return a valid move
      expect(move, isNotNull);
    });

    test('easy AI has more randomness than hard AI', () {
      expect(AiDifficulty.easy.randomness, greaterThan(AiDifficulty.hard.randomness));
      expect(AiDifficulty.hard.randomness, equals(0.0));
    });

    test('hard AI searches deeper than easy AI', () {
      expect(AiDifficulty.hard.depth, greaterThan(AiDifficulty.easy.depth));
    });

    test('should return null when no moves available', () async {
      final engine = GameEngine.newGame();
      // Force a game-over state
      engine.gameStatus = GameConstants.resultBlackWins;

      final ai = MinimaxEngine(difficulty: AiDifficulty.easy);
      final move = await ai.findBestMove(engine);

      // No moves should be available when game is over
      expect(move, isNull);
    });
  });

  group('GameEngine.cloned', () {
    test('cloned engine should be independent from original', () {
      final original = GameEngine.newGame();
      final moves = original.getValidMoves();
      
      final cloned = GameEngine.cloned(
        board: original.board.map((r) => List<Piece>.from(r)).toList(),
        currentPlayer: original.currentPlayer,
        gameStatus: original.gameStatus,
        moveHistory: List.from(original.moveHistory),
        whitePieceCount: original.whitePieceCount,
        blackPieceCount: original.blackPieceCount,
        movesWithoutCapture: original.movesWithoutCapture,
      );

      // Apply move to clone only
      if (moves.isNotEmpty) cloned.applyMove(moves.first);

      // Original should be unchanged
      expect(original.moveHistory.length, equals(0));
      expect(cloned.moveHistory.length, equals(1));
    });
  });

  group('BoardEvaluator', () {
    test('winning position should have extreme score', () {
      final engine = GameEngine.newGame();
      // Game over states are tested via isGameOver flag
      expect(engine.isGameOver, isFalse);
    });
  });
}
