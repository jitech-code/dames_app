// PATCH home_screen.dart pour la Livraison 4
// Changer uniquement le bouton "EN LIGNE" :
// isComingSoon: false  (retirez cette ligne ou mettez false)
// onTap: () => context.push('/online', extra: player),
//
// Remplacer le _GameModeCard "EN LIGNE" par :

/*
_GameModeCard(
  icon: Icons.public_rounded,
  title: 'EN LIGNE',
  subtitle: 'Créer ou rejoindre une partie mondiale',
  delay: 700,
  isComingSoon: false,           // ← CHANGEMENT L4
  onTap: () => context.push('/online', extra: player),  // ← CHANGEMENT L4
),
*/

// ─────────────────────────────────────────────────────────────
// Fichier home_screen.dart complet mis à jour ci-dessous
// ─────────────────────────────────────────────────────────────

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
                  _buildHeader().animate().fadeIn(duration: 700.ms).slideY(begin: -0.2),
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
                            'playerId':   player.id,
                          }),
                        ),
                        const SizedBox(height: 14),
                        _GameModeCard(
                          icon: Icons.public_rounded,
                          title: 'EN LIGNE',
                          subtitle: 'Créer ou rejoindre une partie mondiale',
                          delay: 700,
                          isComingSoon: false,        // ← ACTIF en L4
                          onTap: () => context.push('/online', extra: player),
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
                            onPressed: () => context.push('/leaderboard', extra: player.id),
                            icon: const Icon(Icons.leaderboard_rounded, size: 16, color: AppColors.gold),
                            label: Text('CLASSEMENT',
                                style: GoogleFonts.cinzel(color: AppColors.gold, letterSpacing: 2, fontSize: 11)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.gold, width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: () => context.push('/profile', extra: player),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                          child: const Icon(Icons.person_rounded, color: AppColors.textSecondary),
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
            center: Alignment(0, -0.5), radius: 1.2,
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24, height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [AppColors.goldLight, AppColors.gold]),
                      ),
                      child: Center(child: Text(
                        player.username.substring(0, 1).toUpperCase(),
                        style: GoogleFonts.cinzel(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.background),
                      )),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      player.username.length > 12 ? '${player.username.substring(0, 12)}...' : player.username,
                      style: GoogleFonts.cinzel(fontSize: 12, color: AppColors.textPrimary, letterSpacing: 1),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.emoji_events_rounded, color: AppColors.gold, size: 14),
                  const SizedBox(width: 6),
                  Text('${player.wins} victoires',
                      style: GoogleFonts.raleway(fontSize: 11, color: AppColors.gold, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ).animate(delay: 200.ms).fadeIn(duration: 500.ms);

  Widget _buildHeader() => Column(
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark]),
              boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.4), blurRadius: 20, spreadRadius: 2)],
            ),
            child: const Icon(Icons.grid_4x4_rounded, size: 36, color: AppColors.background),
          ),
          const SizedBox(height: 14),
          Text('DAMES', style: GoogleFonts.cinzel(
            fontSize: 44, fontWeight: FontWeight.w900, color: AppColors.gold, letterSpacing: 12,
            shadows: [Shadow(color: AppColors.gold.withOpacity(0.3), blurRadius: 20)],
          )),
          Text('FRANÇAISES', style: GoogleFonts.cinzel(
            fontSize: 11, color: AppColors.textSecondary, letterSpacing: 8,
          )),
        ],
      );

  void _showLocalDialog(BuildContext context) {
    final p2Controller = TextEditingController(text: 'Joueur 2');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: const BorderSide(color: AppColors.border)),
        title: Text('Partie locale', style: GoogleFonts.cinzel(color: AppColors.gold, fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Joueur 1 : ${player.username}', style: GoogleFonts.raleway(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            TextField(
              controller: p2Controller,
              decoration: const InputDecoration(labelText: 'Nom du Joueur 2'),
              style: GoogleFonts.raleway(color: AppColors.textPrimary),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: Text('Annuler', style: GoogleFonts.raleway(color: AppColors.textSecondary))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/game/local', extra: {
                'player1':   player.username,
                'player1Id': player.id,
                'player2':   p2Controller.text.trim().isEmpty ? 'Joueur 2' : p2Controller.text.trim(),
              });
            },
            child: const Text('Jouer'),
          ),
        ],
      ),
    );
  }
}

class _GameModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int delay;
  final VoidCallback onTap;
  final bool isComingSoon;

  const _GameModeCard({
    required this.icon, required this.title, required this.subtitle,
    required this.delay, required this.onTap, this.isComingSoon = false,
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
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(icon, color: isComingSoon ? AppColors.textMuted : AppColors.gold, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.cinzel(
                    fontSize: 13, fontWeight: FontWeight.w700,
                    color: isComingSoon ? AppColors.textMuted : AppColors.textPrimary, letterSpacing: 1.5,
                  )),
                  const SizedBox(height: 3),
                  Text(subtitle, style: GoogleFonts.raleway(fontSize: 11, color: AppColors.textMuted)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: isComingSoon ? AppColors.textMuted : AppColors.textSecondary, size: 13),
          ],
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: delay))
        .fadeIn(duration: 500.ms)
        .slideX(begin: 0.3, duration: 500.ms, curve: Curves.easeOut);
  }
}
