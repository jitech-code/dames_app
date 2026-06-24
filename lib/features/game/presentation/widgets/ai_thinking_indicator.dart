import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/usecases/ai_difficulty.dart';

/// Animated overlay shown while the AI is computing its move
class AiThinkingIndicator extends StatefulWidget {
  final String message;
  final AiDifficulty difficulty;

  const AiThinkingIndicator({
    super.key,
    required this.message,
    required this.difficulty,
  });

  @override
  State<AiThinkingIndicator> createState() => _AiThinkingIndicatorState();
}

class _AiThinkingIndicatorState extends State<AiThinkingIndicator>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _dotsController;
  int _dotCount = 1;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _dotsController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _dotCount = _dotCount % 3 + 1);
          _dotsController.reset();
          _dotsController.forward();
        }
      });
    _dotsController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated brain icon
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Transform.scale(
              scale: 0.9 + (_pulseController.value * 0.15),
              child: Icon(
                Icons.psychology_rounded,
                color: AppColors.gold.withOpacity(0.6 + _pulseController.value * 0.4),
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Thinking text + animated dots
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.message,
                    style: GoogleFonts.raleway(
                      fontSize: 12, color: AppColors.textSecondary, letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    '.' * _dotCount,
                    style: GoogleFonts.raleway(
                      fontSize: 12, color: AppColors.gold, letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // Difficulty badge
              _DifficultyBadge(difficulty: widget.difficulty),
            ],
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.3, duration: 300.ms, curve: Curves.easeOut);
  }
}

class _DifficultyBadge extends StatelessWidget {
  final AiDifficulty difficulty;
  const _DifficultyBadge({required this.difficulty});

  Color get _color {
    switch (difficulty) {
      case AiDifficulty.easy:   return AppColors.success;
      case AiDifficulty.medium: return AppColors.gold;
      case AiDifficulty.hard:   return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final filled = i < difficulty.index + 1;
        return Container(
          width: 6, height: 6,
          margin: const EdgeInsets.only(right: 3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? _color : AppColors.border,
          ),
        );
      }),
    );
  }
}
