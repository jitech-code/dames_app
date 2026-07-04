import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/game_entities.dart';
import '../bloc/game_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/game_constants.dart';
import 'piece_widget.dart';

class BoardWidget extends StatefulWidget {
  const BoardWidget({super.key});

  @override
  State<BoardWidget> createState() => _BoardWidgetState();
}

class _BoardWidgetState extends State<BoardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  Move? _animMove;
  Piece? _animPiece;
  bool _isAnimating = false;
  Move? _lastKnownMove;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _progress = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _isAnimating = false);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _maybeAnimate(GameState state) {
    final last = state.lastMove;
    if (last == null || last == _lastKnownMove) return;
    if (state.engine == null) return;

    _lastKnownMove = last;
    final piece = state.engine!.board[last.to.row][last.to.col];
    if (piece.isEmpty) return;

    // Coup IA plus lent pour qu'il soit observable
    final isAiMove = state.phase == GamePhase.aiThinking ||
        state.phase == GamePhase.playing && state.isAiTurn;
    _controller.duration = Duration(milliseconds: isAiMove ? 500 : 270);

    setState(() {
      _animMove    = last;
      _animPiece   = piece;
      _isAnimating = true;
    });

    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GameBloc, GameState>(
      listenWhen: (prev, curr) => curr.lastMove != prev.lastMove,
      listener: (context, state) => _maybeAnimate(state),
      builder: (context, state) {
        if (state.engine == null) return const SizedBox.shrink();

        final bool flip = !state.player1IsWhite;

        return AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size     = constraints.maxWidth;
              final cellSize = size / GameConstants.boardSize;

              return Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.gold, width: 2),
                ),
                child: Stack(
                  children: [
                    // ── Grille statique ──────────────────────
                    GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: GameConstants.boardSize,
                      ),
                      itemCount:
                          GameConstants.boardSize * GameConstants.boardSize,
                      itemBuilder: (context, index) {
                        final displayRow = index ~/ GameConstants.boardSize;
                        final displayCol = index % GameConstants.boardSize;
                        final boardRow = flip
                            ? (GameConstants.boardSize - 1 - displayRow)
                            : displayRow;
                        final boardCol = flip
                            ? (GameConstants.boardSize - 1 - displayCol)
                            : displayCol;
                        return _buildSquare(
                          context, state, boardRow, boardCol,
                          cellSize: cellSize, flip: flip,
                        );
                      },
                    ),

                    // ── Pion animé en overlay ────────────────
                    if (_isAnimating &&
                        _animMove  != null &&
                        _animPiece != null)
                      _buildAnimatedPiece(cellSize: cellSize, flip: flip),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  // ── Overlay animé ─────────────────────────────────────────────
  Widget _buildAnimatedPiece({
    required double cellSize,
    required bool flip,
  }) {
    final move  = _animMove!;
    final piece = _animPiece!;

    final fromD = _toDisplay(move.from, flip);
    final toD   = _toDisplay(move.to,   flip);

    final fromLeft = fromD.col * cellSize;
    final fromTop  = fromD.row * cellSize;
    final toLeft   = toD.col   * cellSize;
    final toTop    = toD.row   * cellSize;

    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final t    = _progress.value;
        final left = fromLeft + (toLeft - fromLeft) * t;
        final top  = fromTop  + (toTop  - fromTop)  * t;

        return Positioned(
          left: left, top: top,
          width: cellSize, height: cellSize,
          child: IgnorePointer(
            child: PieceWidget(piece: piece, isSelected: false),
          ),
        );
      },
    );
  }

  // ── Conversion board ↔ display ────────────────────────────────
  ({int row, int col}) _toDisplay(Position pos, bool flip) {
    if (!flip) return (row: pos.row, col: pos.col);
    return (
      row: GameConstants.boardSize - 1 - pos.row,
      col: GameConstants.boardSize - 1 - pos.col,
    );
  }

  // ── Case du plateau ───────────────────────────────────────────
  Widget _buildSquare(
    BuildContext context,
    GameState state,
    int row,
    int col, {
    required double cellSize,
    required bool flip,
  }) {
    final isDarkSquare      = (row + col) % 2 == 1;
    final pos               = Position(row, col);
    final piece             = state.engine!.board[row][col];
    final isSelected        = state.selectedPosition == pos;
    final isPossibleDest    = state.possibleDestinations.contains(pos);
    final isLastMoveFrom    = state.lastMove?.from == pos;
    final isLastMoveTo      = state.lastMove?.to == pos;
    final isLastMoveCapture = state.lastMove?.captures.contains(pos) ?? false;

    // Taps bloqués pendant l'animation
    final bool isTappable = isDarkSquare &&
        state.phase == GamePhase.playing &&
        !state.isAiTurn &&
        !_isAnimating;

    // Pendant l'animation, on cache les pions statiques sur from/to
    // car l'overlay les remplace visuellement
    final bool hidePiece = _isAnimating && !piece.isEmpty &&
        (_animMove?.from == pos || _animMove?.to == pos);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (isTappable) context.read<GameBloc>().add(PieceSelected(pos));
      },
      child: Container(
        color: isDarkSquare ? AppColors.boardDark : AppColors.boardLight,
        child: isDarkSquare
            ? Stack(
                children: [
                  if (isLastMoveFrom || isLastMoveTo)
                    Container(color: AppColors.lastMove),
                  if (isLastMoveCapture)
                    Container(color: AppColors.error.withValues(alpha: 0.3)),
                  if (isSelected)
                    Container(color: AppColors.selectedTile),
                  if (isPossibleDest && piece.isEmpty)
                    Container(
                      color: AppColors.possibleMove,
                      child: Center(
                        child: Container(
                          width: 12, height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.gold.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  if (isPossibleDest && !piece.isEmpty)
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.error, width: 2),
                        color: AppColors.error.withValues(alpha: 0.2),
                      ),
                    ),
                  if (!piece.isEmpty && !hidePiece)
                    PieceWidget(piece: piece, isSelected: isSelected),
                ],
              )
            : null,
      ),
    );
  }
}