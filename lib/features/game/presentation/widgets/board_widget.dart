import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/game_entities.dart';
import '../bloc/game_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/game_constants.dart';
import 'piece_widget.dart';

class BoardWidget extends StatelessWidget {
  const BoardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GameBloc, GameState>(
      builder: (context, state) {
        if (state.engine == null) {
          debugPrint('BOARD: engine is null');
          return const SizedBox.shrink();
        }

        debugPrint('BOARD: phase=${state.phase}, isAiTurn=${state.isAiTurn}');

        return AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.gold, width: 2),
            ),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: GameConstants.boardSize,
              ),
              itemCount: GameConstants.boardSize * GameConstants.boardSize,
              itemBuilder: (context, index) {
                final row = index ~/ GameConstants.boardSize;
                final col = index % GameConstants.boardSize;
                return _buildSquare(context, state, row, col);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildSquare(BuildContext context, GameState state, int row, int col) {
    final isDarkSquare = (row + col) % 2 == 1;
    final pos   = Position(row, col);
    final piece = state.engine!.board[row][col];

    final isSelected     = state.selectedPosition == pos;
    final isPossibleDest = state.possibleDestinations.contains(pos);
    final isLastMoveFrom = state.lastMove?.from == pos;
    final isLastMoveTo   = state.lastMove?.to == pos;
    final isLastMoveCapture = state.lastMove?.captures.contains(pos) ?? false;

    final bool isTappable = isDarkSquare &&
        state.phase == GamePhase.playing &&
        !state.isAiTurn;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        debugPrint('TAP: row=$row col=$col isDark=$isDarkSquare isTappable=$isTappable phase=${state.phase} isAiTurn=${state.isAiTurn} hasPiece=${!piece.isEmpty}');
        if (isTappable) {
          context.read<GameBloc>().add(PieceSelected(pos));
        }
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
                  if (!piece.isEmpty)
                    PieceWidget(piece: piece, isSelected: isSelected),
                ],
              )
            : null,
      ),
    );
  }
}