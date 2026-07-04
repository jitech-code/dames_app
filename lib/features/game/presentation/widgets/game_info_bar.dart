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

        final engine = state.engine!;

        // ── Résolution couleur / joueur ───────────────────────
        // player1IsWhite détermine quelle couleur appartient à qui.
        final p1IsWhite = state.player1IsWhite;

        final p1PieceCount = p1IsWhite
            ? engine.whitePieceCount
            : engine.blackPieceCount;
        final p2PieceCount = p1IsWhite
            ? engine.blackPieceCount
            : engine.whitePieceCount;

        final isP1Turn = p1IsWhite
            ? engine.currentPlayer == GameConstants.playerWhite
            : engine.currentPlayer == GameConstants.playerBlack;

        return Row(
          children: [
            // ── Joueur 1 (toujours à gauche) ─────────────────
            _PlayerCard(
              name:       state.player1Name,
              isActive:   isP1Turn,
              pieceCount: p1PieceCount,
              isWhite:    p1IsWhite,
            ),

            const Spacer(),

            // ── Indicateur de tour central ────────────────────
            _TurnIndicator(
              isWhiteTurn: engine.currentPlayer == GameConstants.playerWhite,
              p1IsWhite:   p1IsWhite,
              isP1Turn:    isP1Turn,
            ),

            const Spacer(),

            // ── Joueur 2 (toujours à droite) ─────────────────
            _PlayerCard(
              name:       state.player2Name,
              isActive:   !isP1Turn,
              pieceCount: p2PieceCount,
              isWhite:    !p1IsWhite,
              alignRight: true,
            ),
          ],
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Carte joueur
// ════════════════════════════════════════════════════════════════

class _PlayerCard extends StatelessWidget {
  final String name;
  final bool isActive;
  final int pieceCount;
  final bool isWhite;
  final bool alignRight;

  const _PlayerCard({
    required this.name,
    required this.isActive,
    required this.pieceCount,
    required this.isWhite,
    this.alignRight = false,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = isWhite ? AppColors.pawnWhite : AppColors.pawnBlack;
    final borderColor = isWhite
        ? AppColors.goldDark.withOpacity(0.6)
        : AppColors.gold.withOpacity(0.4);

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
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // ── Nom + indicateur tour ─────────────────────────
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isActive && !alignRight) _pulsingDot(),
              Text(
                name.length > 10 ? '${name.substring(0, 10)}…' : name,
                style: GoogleFonts.cinzel(
                  fontSize: 12,
                  fontWeight:
                      isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive
                      ? AppColors.gold
                      : AppColors.textSecondary,
                  letterSpacing: 1,
                ),
              ),
              if (isActive && alignRight) _pulsingDot(left: false),
            ],
          ),

          const SizedBox(height: 6),

          // ── Pastilles représentant les pions restants ──────
          // Groupées par 5 pour la lisibilité
          _PieceDots(
            count:    pieceCount,
            isWhite:  isWhite,
            maxCount: 20,
          ),

          const SizedBox(height: 3),

          // ── Compteur lisible ──────────────────────────────
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor,
                  border: Border.all(color: borderColor, width: 1),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$pieceCount pion${pieceCount > 1 ? 's' : ''}',
                style: GoogleFonts.raleway(
                  fontSize: 10,
                  color: isActive
                      ? AppColors.textSecondary
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pulsingDot({bool left = true}) => Container(
        width: 6, height: 6,
        margin: left
            ? const EdgeInsets.only(right: 6)
            : const EdgeInsets.only(left: 6),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.gold,
        ),
      )
          .animate(onPlay: (c) => c.repeat())
          .fadeIn(duration: 800.ms)
          .then()
          .fadeOut(duration: 800.ms);
}

// ════════════════════════════════════════════════════════════════
// Pastilles pions (groupées par 5)
// ════════════════════════════════════════════════════════════════

class _PieceDots extends StatelessWidget {
  final int count;
  final bool isWhite;
  final int maxCount;

  const _PieceDots({
    required this.count,
    required this.isWhite,
    required this.maxCount,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = count.clamp(0, maxCount);
    final borderColor = isWhite
        ? AppColors.goldDark.withOpacity(0.5)
        : AppColors.gold.withOpacity(0.4);

    // Groupes de 5 pour la lisibilité
    final rows = <Widget>[];
    for (int g = 0; g < clamped; g += 5) {
      final groupCount = (clamped - g).clamp(0, 5);
      rows.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(groupCount, (_) => Container(
            width: 5, height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isWhite ? AppColors.pawnWhite : AppColors.pawnBlack,
              border: Border.all(color: borderColor, width: 0.5),
            ),
          )),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Indicateur de tour central
// ════════════════════════════════════════════════════════════════

class _TurnIndicator extends StatelessWidget {
  final bool isWhiteTurn;
  final bool p1IsWhite;
  final bool isP1Turn;

  const _TurnIndicator({
    required this.isWhiteTurn,
    required this.p1IsWhite,
    required this.isP1Turn,
  });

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
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 28, height: 28,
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
        const SizedBox(height: 4),
        Text(
          isP1Turn ? '←' : '→',
          style: GoogleFonts.raleway(
            fontSize: 10,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}