import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../bloc/game_bloc.dart';
import '../../../auth/domain/entities/app_player.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../core/theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  final AppPlayer player;
  const HomeScreen({super.key, required this.player});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthInitial) context.go('/');
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            _buildBackground(),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context),
                  const SizedBox(height: 24),
                  _buildHeader()
                      .animate()
                      .fadeIn(duration: 700.ms)
                      .slideY(begin: -0.2),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        _GameModeCard(
                          icon: Icons.people_rounded,
                          title: 'LOCAL 1V1',
                          subtitle: 'Affrontez un ami sur cet appareil',
                          delay: 400,
                          onTap: () => _showLocalDialog(context),
                        ),
                        const SizedBox(height: 14),
                        _GameModeCard(
                          icon: Icons.smart_toy_rounded,
                          title: 'VS ORDINATEUR',
                          subtitle: '3 niveaux de difficulté',
                          delay: 550,
                          onTap: () => context.push('/game/difficulty', extra: {
                            'playerName': player.username,
                            'playerId': player.id,
                          }),
                        ),
                        const SizedBox(height: 14),
                        _GameModeCard(
                          icon: Icons.public_rounded,
                          title: 'EN LIGNE',
                          subtitle: 'Créer ou rejoindre une partie mondiale',
                          delay: 700,
                          onTap: () =>
                              context.push('/online', extra: player),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.push('/leaderboard',
                                extra: player.id),
                            icon: const Icon(Icons.leaderboard_rounded,
                                size: 16, color: AppColors.gold),
                            label: Text('CLASSEMENT',
                                style: GoogleFonts.cinzel(
                                    color: AppColors.gold,
                                    letterSpacing: 2,
                                    fontSize: 11)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                  color: AppColors.gold, width: 1.5),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: () =>
                              context.push('/profile', extra: player),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4)),
                          ),
                          child: const Icon(Icons.person_rounded,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ).animate(delay: 900.ms).fadeIn(duration: 400.ms),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackground() => Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.5),
            radius: 1.2,
            colors: [Color(0xFF1A1208), AppColors.background],
          ),
        ),
      );

  Widget _buildTopBar(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () => context.push('/profile', extra: player),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                            colors: [AppColors.goldLight, AppColors.gold]),
                      ),
                      child: Center(
                        child: Text(
                          player.username.substring(0, 1).toUpperCase(),
                          style: GoogleFonts.cinzel(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: AppColors.background),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      player.username.length > 12
                          ? '${player.username.substring(0, 12)}...'
                          : player.username,
                      style: GoogleFonts.cinzel(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          letterSpacing: 1),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border:
                    Border.all(color: AppColors.gold.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.emoji_events_rounded,
                      color: AppColors.gold, size: 14),
                  const SizedBox(width: 6),
                  Text('${player.wins} victoires',
                      style: GoogleFonts.raleway(
                          fontSize: 11,
                          color: AppColors.gold,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ).animate(delay: 200.ms).fadeIn(duration: 500.ms);

  Widget _buildHeader() => Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(colors: [
                AppColors.goldLight,
                AppColors.gold,
                AppColors.goldDark
              ]),
              boxShadow: [
                BoxShadow(
                    color: AppColors.gold.withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: 2)
              ],
            ),
            child: const Icon(Icons.grid_4x4_rounded,
                size: 36, color: AppColors.background),
          ),
          const SizedBox(height: 14),
          Text(
            'DAMES',
            style: GoogleFonts.cinzel(
              fontSize: 44,
              fontWeight: FontWeight.w900,
              color: AppColors.gold,
              letterSpacing: 12,
              shadows: [
                Shadow(
                    color: AppColors.gold.withOpacity(0.3),
                    blurRadius: 20)
              ],
            ),
          ),
          Text('FRANÇAISES',
              style: GoogleFonts.cinzel(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  letterSpacing: 8)),
        ],
      );

  // ── Dialog LOCAL 1V1 avec color picker ──────────────────────
  void _showLocalDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => _LocalGameDialog(player1Name: player.username,
          onStart: (p2Name, player1IsWhite) {
        context.push('/game/local', extra: {
          'player1':        player.username,
          'player1Id':      player.id,
          'player2':        p2Name,
          'player1IsWhite': player1IsWhite,
        });
      }),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Dialog LOCAL avec color picker — StatefulWidget isolé
// ════════════════════════════════════════════════════════════════

class _LocalGameDialog extends StatefulWidget {
  final String player1Name;
  final void Function(String p2Name, bool player1IsWhite) onStart;

  const _LocalGameDialog({
    required this.player1Name,
    required this.onStart,
  });

  @override
  State<_LocalGameDialog> createState() => _LocalGameDialogState();
}

class _LocalGameDialogState extends State<_LocalGameDialog> {
  final _p2Controller = TextEditingController(text: 'Joueur 2');
  bool _player1IsWhite = true; // Joueur 1 choisit sa couleur

  @override
  void dispose() {
    _p2Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: const BorderSide(color: AppColors.border),
      ),
      title: Text('Partie locale 1v1',
          style: GoogleFonts.cinzel(color: AppColors.gold, fontSize: 16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Nom joueur 2 ──
          TextField(
            controller: _p2Controller,
            decoration: InputDecoration(
              labelText: 'Nom du Joueur 2',
              labelStyle:
                  GoogleFonts.raleway(color: AppColors.textSecondary),
            ),
            style: GoogleFonts.raleway(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 24),

          // ── Color picker ──
          Text(
            'COULEUR DE ${widget.player1Name.toUpperCase()}',
            style: GoogleFonts.cinzel(
                fontSize: 10,
                color: AppColors.textMuted,
                letterSpacing: 3),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _LocalColorOption(
                  label: 'BLANCS',
                  isWhite: true,
                  isSelected: _player1IsWhite,
                  onTap: () => setState(() => _player1IsWhite = true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LocalColorOption(
                  label: 'NOIRS',
                  isWhite: false,
                  isSelected: !_player1IsWhite,
                  onTap: () => setState(() => _player1IsWhite = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_player1IsWhite ? _p2Controller.text.trim().isEmpty ? "Joueur 2" : _p2Controller.text.trim() : widget.player1Name} commence en premier',
            style: GoogleFonts.raleway(
                fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Annuler',
              style:
                  GoogleFonts.raleway(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            final p2Name = _p2Controller.text.trim().isEmpty
                ? 'Joueur 2'
                : _p2Controller.text.trim();
            widget.onStart(p2Name, _player1IsWhite);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.background,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4)),
          ),
          child: Text('JOUER',
              style: GoogleFonts.cinzel(
                  fontWeight: FontWeight.w800, letterSpacing: 2)),
        ),
      ],
    );
  }
}

// ── Mini color option pour le dialog ────────────────────────────
class _LocalColorOption extends StatelessWidget {
  final String label;
  final bool isWhite;
  final bool isSelected;
  final VoidCallback onTap;

  const _LocalColorOption({
    required this.label,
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
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.gold.withOpacity(0.08)
              : AppColors.surface,
          border: Border.all(
            color: isSelected ? AppColors.gold : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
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
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.cinzel(
                fontSize: 10,
                letterSpacing: 2,
                color: isSelected
                    ? AppColors.gold
                    : AppColors.textSecondary,
                fontWeight: isSelected
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.gold, size: 12),
            ],
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// GameModeCard (inchangé)
// ════════════════════════════════════════════════════════════════

class _GameModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int delay;
  final VoidCallback onTap;
  final bool isComingSoon;

  const _GameModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.delay,
    required this.onTap,
    this.isComingSoon = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isComingSoon ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(icon,
                  color: isComingSoon
                      ? AppColors.textMuted
                      : AppColors.gold,
                  size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.cinzel(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isComingSoon
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: GoogleFonts.raleway(
                          fontSize: 11, color: AppColors.textMuted)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: isComingSoon
                    ? AppColors.textMuted
                    : AppColors.textSecondary,
                size: 13),
          ],
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: delay))
        .fadeIn(duration: 500.ms)
        .slideX(
            begin: 0.3, duration: 500.ms, curve: Curves.easeOut);
  }
}