import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../bloc/game_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/game_constants.dart';

class GameInfoBar extends StatelessWidget {
  const GameInfoBar({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GameBloc, GameState>(
      builder: (context, state) {
        if (state.engine == null) return const SizedBox.shrink();

        return Row(
          children: [
            _PlayerCard(
              name: state.player1Name,
              isActive: state.engine!.currentPlayer == GameConstants.playerWhite,
              pieceCount: state.engine!.whitePieceCount,
              isWhite: true,
            ),
            const Spacer(),
            _TurnIndicator(isWhiteTurn: state.engine!.currentPlayer == GameConstants.playerWhite),
            const Spacer(),
            _PlayerCard(
              name: state.player2Name,
              isActive: state.engine!.currentPlayer == GameConstants.playerBlack,
              pieceCount: state.engine!.blackPieceCount,
              isWhite: false,
            ),
          ],
        );
      },
    );
  }
}

class _PlayerCard extends StatelessWidget {
  final String name;
  final bool isActive;
  final int pieceCount;
  final bool isWhite;

  const _PlayerCard({
    required this.name,
    required this.isActive,
    required this.pieceCount,
    required this.isWhite,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? AppColors.surfaceElevated : AppColors.surface,
        border: Border.all(
          color: isActive ? AppColors.gold : AppColors.border,
          width: isActive ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: isWhite ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isActive && isWhite)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.gold,
                  ),
                ).animate(onPlay: (c) => c.repeat()).fadeIn(duration: 800.ms).then().fadeOut(duration: 800.ms),
              Text(
                name.length > 10 ? '${name.substring(0, 10)}...' : name,
                style: GoogleFonts.cinzel(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive ? AppColors.gold : AppColors.textSecondary,
                  letterSpacing: 1,
                ),
              ),
              if (isActive && !isWhite)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(left: 6),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.gold,
                  ),
                ).animate(onPlay: (c) => c.repeat()).fadeIn(duration: 800.ms).then().fadeOut(duration: 800.ms),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
              pieceCount.clamp(0, 20),
              (i) => Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isWhite ? AppColors.pawnWhite : AppColors.pawnBlack,
                  border: Border.all(
                    color: isWhite ? AppColors.goldDark : AppColors.gold,
                    width: 0.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$pieceCount pions',
            style: GoogleFonts.raleway(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _TurnIndicator extends StatelessWidget {
  final bool isWhiteTurn;

  const _TurnIndicator({required this.isWhiteTurn});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'TOUR',
          style: GoogleFonts.cinzel(
            fontSize: 9,
            color: AppColors.textMuted,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isWhiteTurn ? AppColors.pawnWhite : AppColors.pawnBlack,
            border: Border.all(color: AppColors.gold, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withOpacity(0.4),
                blurRadius: 8,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
