import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:confetti/confetti.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/game_constants.dart';

class GameEndOverlay extends StatefulWidget {
  final String? winnerName;
  final String gameStatus;
  final String currentPlayerName; // the one who lost (current player when game ended)
  final VoidCallback onPlayAgain;
  final VoidCallback onMainMenu;

  const GameEndOverlay({
    super.key,
    required this.winnerName,
    required this.gameStatus,
    required this.currentPlayerName,
    required this.onPlayAgain,
    required this.onMainMenu,
  });

  @override
  State<GameEndOverlay> createState() => _GameEndOverlayState();
}

class _GameEndOverlayState extends State<GameEndOverlay>
    with TickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  bool get isVictory => widget.gameStatus == GameConstants.resultWhiteWins ||
      widget.gameStatus == GameConstants.resultBlackWins;
  bool get isDraw => widget.gameStatus == GameConstants.resultDraw;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 4));
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (isVictory) {
      Future.delayed(const Duration(milliseconds: 400), () {
        _confettiController.play();
      });
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Dark backdrop
        Container(
          color: Colors.black.withOpacity(0.85),
        ),

        // Confetti for winner
        if (isVictory)
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 30,
              colors: const [
                AppColors.gold,
                AppColors.goldLight,
                AppColors.success,
                Colors.white,
                Color(0xFFFF6B6B),
              ],
              gravity: 0.3,
            ),
          ),

        // Main content
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Emoji / Icon
              _buildStatusIcon()
                  .animate()
                  .scale(begin: const Offset(0, 0), duration: 600.ms, curve: Curves.elasticOut)
                  .fadeIn(duration: 300.ms),

              const SizedBox(height: 24),

              // Title
              _buildTitle()
                  .animate()
                  .slideY(begin: 0.5, duration: 500.ms, delay: 300.ms, curve: Curves.easeOut)
                  .fadeIn(duration: 400.ms, delay: 300.ms),

              const SizedBox(height: 12),

              // Subtitle
              if (!isDraw)
                _buildSubtitle()
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 600.ms),

              const SizedBox(height: 48),

              // Buttons
              _buildButtons(context)
                  .animate()
                  .slideY(begin: 1, duration: 500.ms, delay: 700.ms, curve: Curves.easeOut)
                  .fadeIn(duration: 400.ms, delay: 700.ms),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusIcon() {
    if (isDraw) {
      return Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.textSecondary, width: 3),
          color: AppColors.surfaceElevated,
        ),
        child: const Icon(Icons.handshake_rounded, size: 52, color: AppColors.textSecondary),
      );
    }

    if (isVictory) {
      return AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) => Transform.scale(
          scale: _pulseAnimation.value,
          child: child,
        ),
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withOpacity(0.6),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(Icons.emoji_events_rounded, size: 64, color: AppColors.background),
        ),
      );
    }

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.error, width: 3),
        color: AppColors.error.withOpacity(0.1),
      ),
      child: const Icon(Icons.sentiment_dissatisfied_rounded, size: 52, color: AppColors.error),
    );
  }

  Widget _buildTitle() {
    String text;
    Color color;

    if (isDraw) {
      text = 'MATCH NUL';
      color = AppColors.textSecondary;
    } else if (isVictory) {
      text = 'VICTOIRE !';
      color = AppColors.gold;
    } else {
      text = 'DÉFAITE';
      color = AppColors.error;
    }

    return Text(
      text,
      style: GoogleFonts.cinzel(
        fontSize: 42,
        fontWeight: FontWeight.w900,
        color: color,
        letterSpacing: 6,
        shadows: isVictory
            ? [Shadow(color: AppColors.gold.withOpacity(0.5), blurRadius: 20)]
            : [],
      ),
    );
  }

  Widget _buildSubtitle() {
    final name = widget.winnerName ?? '';
    return Text(
      '$name remporte la partie',
      style: GoogleFonts.raleway(
        fontSize: 18,
        color: AppColors.textSecondary,
        letterSpacing: 1,
      ),
    );
  }

  Widget _buildButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 240,
          child: ElevatedButton(
            onPressed: widget.onPlayAgain,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.background,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
            child: Text(
              'REJOUER',
              style: GoogleFonts.cinzel(
                fontWeight: FontWeight.w700,
                letterSpacing: 3,
                fontSize: 14,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 240,
          child: OutlinedButton(
            onPressed: widget.onMainMenu,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
            child: Text(
              'MENU PRINCIPAL',
              style: GoogleFonts.cinzel(
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
