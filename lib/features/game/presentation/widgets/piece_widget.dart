import 'package:flutter/material.dart';
import '../../domain/entities/game_entities.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/game_constants.dart';

class PieceWidget extends StatelessWidget {
  final Piece piece;
  final bool isSelected;

  const PieceWidget({
    super.key,
    required this.piece,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    // IgnorePointer garantit que PieceWidget ne capte jamais les taps —
    // c'est le GestureDetector de BoardWidget (case entière) qui gère tout.
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          // Scale via transform — pas d'animation flutter_animate qui
          // crée un widget intermédiaire interceptant les taps
          transform: isSelected
              ? (Matrix4.identity()..scale(1.1))
              : Matrix4.identity(),
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _getPieceColor(),
            border: Border.all(
              color: isSelected ? AppColors.gold : _getBorderColor(),
              width: isSelected ? 3 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isSelected ? AppColors.gold : _getShadowColor())
                    .withValues(alpha: isSelected ? 0.8 : 0.4),
                blurRadius: isSelected ? 12 : 6,
                spreadRadius: isSelected ? 2 : 0,
              ),
            ],
            gradient: _getGradient(),
          ),
          child: piece.isKing ? _buildKingIndicator() : null,
        ),
      ),
    );
  }

  Widget _buildKingIndicator() {
    return Center(
      child: Icon(
        Icons.star_rounded,
        color: piece.isWhite
            ? AppColors.goldDark.withValues(alpha: 0.8)
            : AppColors.goldLight.withValues(alpha: 0.9),
        size: 16,
      ),
    );
  }

  Color _getPieceColor() {
    switch (piece.type) {
      case GameConstants.whitePawn:
        return AppColors.pawnWhite;
      case GameConstants.blackPawn:
        return AppColors.pawnBlack;
      case GameConstants.whiteKing:
        return AppColors.pawnWhite;
      case GameConstants.blackKing:
        return AppColors.pawnBlack;
      default:
        return Colors.transparent;
    }
  }

  Color _getBorderColor() {
    return piece.isWhite
        ? AppColors.goldDark.withValues(alpha: 0.6)
        : AppColors.gold.withValues(alpha: 0.4);
  }

  Color _getShadowColor() {
    return piece.isWhite ? Colors.white : Colors.black;
  }

  RadialGradient? _getGradient() {
    if (piece.isWhite) {
      return RadialGradient(
        center: const Alignment(-0.3, -0.3),
        radius: 0.8,
        colors: [
          Colors.white.withValues(alpha: 0.9),
          AppColors.pawnWhite,
          AppColors.pawnWhite.withValues(alpha: 0.8),
        ],
      );
    } else {
      return const RadialGradient(
        center: Alignment(-0.3, -0.3),
        radius: 0.8,
        colors: [
          Color(0xFF3A2010),
          AppColors.pawnBlack,
          Color(0xFF0A0500),
        ],
      );
    }
  }
}