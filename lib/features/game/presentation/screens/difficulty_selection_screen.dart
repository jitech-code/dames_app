import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../domain/usecases/ai_difficulty.dart';
import '../../../../core/theme/app_theme.dart';

class DifficultySelectionScreen extends StatefulWidget {
  final String playerName;
  final String playerId;

  const DifficultySelectionScreen({
    super.key,
    required this.playerName,
    required this.playerId,
  });

  @override
  State<DifficultySelectionScreen> createState() =>
      _DifficultySelectionScreenState();
}

class _DifficultySelectionScreenState
    extends State<DifficultySelectionScreen> {
  AiDifficulty _selected = AiDifficulty.medium;

  /// true = le joueur humain joue les blancs (commence en premier)
  /// false = le joueur humain joue les noirs (l'IA commence)
  bool _humanIsWhite = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(context),
                const SizedBox(height: 24),
                _buildTitle()
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .slideY(begin: -0.2, duration: 600.ms),
                const SizedBox(height: 28),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        // ── Color picker ──
                        _buildColorPicker()
                            .animate(delay: 150.ms)
                            .fadeIn(duration: 500.ms)
                            .slideY(begin: -0.1, duration: 500.ms),

                        const SizedBox(height: 28),

                        Text(
                          'NIVEAU DE DIFFICULTÉ',
                          style: GoogleFonts.cinzel(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            letterSpacing: 3,
                          ),
                        ).animate(delay: 250.ms).fadeIn(duration: 400.ms),

                        const SizedBox(height: 16),

                        ...AiDifficulty.values.asMap().entries.map((entry) {
                          final i = entry.key;
                          final diff = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _DifficultyCard(
                              difficulty: diff,
                              isSelected: _selected == diff,
                              onTap: () => setState(() => _selected = diff),
                              animationDelay: 300 + i * 150,
                            ),
                          );
                        }),

                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  child: _buildStartButton(context)
                      .animate(delay: 800.ms)
                      .fadeIn(duration: 500.ms)
                      .slideY(
                          begin: 0.3,
                          duration: 500.ms,
                          curve: Curves.easeOut),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() => Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.6),
            radius: 1.2,
            colors: [Color(0xFF10080A), AppColors.background],
          ),
        ),
      );

  Widget _buildTopBar(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: AppColors.textSecondary),
            ),
          ],
        ),
      );

  Widget _buildTitle() => Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceElevated,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: AppColors.gold, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            'VS ORDINATEUR',
            style: GoogleFonts.cinzel(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Configurez votre partie',
            style: GoogleFonts.raleway(
                fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      );

  // ── Color picker ──────────────────────────────────────────────
  Widget _buildColorPicker() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          children: [
            Text(
              'VOS PIONS',
              style: GoogleFonts.cinzel(
                fontSize: 10,
                color: AppColors.textMuted,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _ColorChoice(
                    label: 'BLANCS',
                    sublabel: 'Vous commencez',
                    isWhite: true,
                    isSelected: _humanIsWhite,
                    onTap: () => setState(() => _humanIsWhite = true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ColorChoice(
                    label: 'NOIRS',
                    sublabel: "L'IA commence",
                    isWhite: false,
                    isSelected: !_humanIsWhite,
                    onTap: () => setState(() => _humanIsWhite = false),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildStartButton(BuildContext context) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {
            context.pop();
            context.push('/game/ai', extra: {
              'playerName': widget.playerName,
              'playerId': widget.playerId,
              'difficulty': _selected,
              'humanIsWhite': _humanIsWhite,
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.background,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.play_arrow_rounded, size: 20),
              const SizedBox(width: 8),
              Text(
                'JOUER EN ${_selected.label}',
                style: GoogleFonts.cinzel(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                ),
              ),
            ],
          ),
        ),
      );
}

// ════════════════════════════════════════════════════════════════
// Color choice card
// ════════════════════════════════════════════════════════════════

class _ColorChoice extends StatelessWidget {
  final String label;
  final String sublabel;
  final bool isWhite;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorChoice({
    required this.label,
    required this.sublabel,
    required this.isWhite,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.gold.withOpacity(0.08)
              : AppColors.surfaceElevated,
          border: Border.all(
            color: isSelected ? AppColors.gold : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isWhite
                    ? RadialGradient(colors: [
                        Colors.white.withOpacity(0.9),
                        const Color(0xFFDDDDDD),
                      ])
                    : const RadialGradient(colors: [
                        Color(0xFF3A2010),
                        Color(0xFF0A0500),
                      ]),
                border: Border.all(
                  color: isSelected
                      ? AppColors.gold
                      : AppColors.gold.withOpacity(0.3),
                  width: isSelected ? 2.5 : 1.5,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                            color: AppColors.gold.withOpacity(0.3),
                            blurRadius: 8)
                      ]
                    : [],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: GoogleFonts.cinzel(
                fontSize: 11,
                letterSpacing: 2,
                color:
                    isSelected ? AppColors.gold : AppColors.textSecondary,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              sublabel,
              style: GoogleFonts.raleway(
                fontSize: 9,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// DifficultyCard (inchangé)
// ════════════════════════════════════════════════════════════════

class _DifficultyCard extends StatelessWidget {
  final AiDifficulty difficulty;
  final bool isSelected;
  final VoidCallback onTap;
  final int animationDelay;

  const _DifficultyCard({
    required this.difficulty,
    required this.isSelected,
    required this.onTap,
    required this.animationDelay,
  });

  Color get _accentColor {
    switch (difficulty) {
      case AiDifficulty.easy:
        return AppColors.success;
      case AiDifficulty.medium:
        return AppColors.gold;
      case AiDifficulty.hard:
        return AppColors.error;
    }
  }

  IconData get _icon {
    switch (difficulty) {
      case AiDifficulty.easy:
        return Icons.sentiment_satisfied_rounded;
      case AiDifficulty.medium:
        return Icons.psychology_rounded;
      case AiDifficulty.hard:
        return Icons.whatshot_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? _accentColor.withOpacity(0.08)
              : AppColors.surface,
          border: Border.all(
            color: isSelected ? _accentColor : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isSelected
                    ? _accentColor.withOpacity(0.15)
                    : AppColors.surfaceElevated,
                border: Border.all(
                  color: isSelected
                      ? _accentColor.withOpacity(0.4)
                      : AppColors.border,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(_icon,
                  color: isSelected
                      ? _accentColor
                      : AppColors.textSecondary,
                  size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        difficulty.label,
                        style: GoogleFonts.cinzel(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? _accentColor
                              : AppColors.textPrimary,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Row(
                        children: List.generate(
                          3,
                          (i) => Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i <= difficulty.index
                                  ? _accentColor
                                  : AppColors.border,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    difficulty.description,
                    style: GoogleFonts.raleway(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Profondeur de calcul : ${difficulty.depth} coups',
                    style: GoogleFonts.raleway(
                      fontSize: 10,
                      color: isSelected
                          ? _accentColor.withOpacity(0.8)
                          : AppColors.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? _accentColor : Colors.transparent,
                border: Border.all(
                  color: isSelected ? _accentColor : AppColors.border,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check_rounded,
                      size: 12, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: animationDelay))
        .fadeIn(duration: 400.ms)
        .slideX(begin: 0.3, duration: 400.ms, curve: Curves.easeOut);
  }
}