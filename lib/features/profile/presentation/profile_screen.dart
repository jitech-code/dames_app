import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:dames_app/features/auth/domain/entities/app_player.dart';
import 'package:dames_app/features/auth/presentation/bloc/auth_bloc.dart';
import '../../../../core/theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final AppPlayer player;

  const ProfileScreen({super.key, required this.player});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildTopBar(context),
                  _buildProfileHeader(context),
                  const SizedBox(height: 24),
                  _buildStatsGrid(),
                  const SizedBox(height: 24),
                  _buildWinRateBar(),
                  const SizedBox(height: 32),
                  _buildActions(context),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() => Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.8), radius: 1.0,
            colors: [Color(0xFF14100A), AppColors.background],
          ),
        ),
      );

  Widget _buildTopBar(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textSecondary),
            ),
            const Spacer(),
            Text('PROFIL',
                style: GoogleFonts.cinzel(fontSize: 14, color: AppColors.gold, letterSpacing: 4)),
            const Spacer(),
            const SizedBox(width: 48),
          ],
        ),
      );

  Widget _buildProfileHeader(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        // Avatar
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
            ),
            boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.4), blurRadius: 24, spreadRadius: 4)],
          ),
          child: Center(
            child: Text(
              player.username.substring(0, 1).toUpperCase(),
              style: GoogleFonts.cinzel(fontSize: 38, fontWeight: FontWeight.w900, color: AppColors.background),
            ),
          ),
        ).animate().scale(begin: const Offset(0.8, 0.8), duration: 500.ms, curve: Curves.elasticOut),

        const SizedBox(height: 16),
        Text(
          player.username,
          style: GoogleFonts.cinzel(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: 2),
        ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

        const SizedBox(height: 6),
        if (player.rank > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              border: Border.all(color: AppColors.gold.withOpacity(0.3)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Rang #${player.rank}',
              style: GoogleFonts.cinzel(fontSize: 12, color: AppColors.gold, letterSpacing: 1),
            ),
          ).animate(delay: 200.ms).fadeIn(),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.0,
        children: [
          _StatCard(label: 'VICTOIRES', value: '${player.wins}', color: AppColors.gold, icon: Icons.emoji_events_rounded, delay: 0),
          _StatCard(label: 'DÉFAITES', value: '${player.losses}', color: AppColors.error, icon: Icons.sentiment_dissatisfied_rounded, delay: 100),
          _StatCard(label: 'NULS', value: '${player.draws}', color: AppColors.textSecondary, icon: Icons.handshake_rounded, delay: 200),
          _StatCard(label: 'PARTIES', value: '${player.totalGames}', color: AppColors.success, icon: Icons.grid_4x4_rounded, delay: 300),
          _StatCard(label: 'WIN RATE', value: player.winRateDisplay, color: _winRateColor(player.winRate), icon: Icons.trending_up_rounded, delay: 400),
          _StatCard(label: 'RANG', value: player.rank > 0 ? '#${player.rank}' : '-', color: AppColors.goldLight, icon: Icons.military_tech_rounded, delay: 500),
        ],
      ),
    );
  }

  Widget _buildWinRateBar() {
    final rate = player.totalGames > 0 ? player.winRate / 100 : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('PROGRESSION',
                  style: GoogleFonts.cinzel(fontSize: 11, color: AppColors.textMuted, letterSpacing: 2)),
              Text(player.winRateDisplay,
                  style: GoogleFonts.cinzel(fontSize: 11, color: AppColors.gold, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: rate.toDouble(),
              minHeight: 6,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(
                _winRateColor(player.winRate),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${player.wins}V', style: GoogleFonts.raleway(fontSize: 10, color: AppColors.gold)),
              Text('${player.draws}N', style: GoogleFonts.raleway(fontSize: 10, color: AppColors.textMuted)),
              Text('${player.losses}D', style: GoogleFonts.raleway(fontSize: 10, color: AppColors.error)),
            ],
          ),
        ],
      ),
    ).animate(delay: 400.ms).fadeIn(duration: 500.ms).slideY(begin: 0.2, duration: 500.ms);
  }

  Widget _buildActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showLogoutDialog(context),
              icon: const Icon(Icons.logout_rounded, size: 16),
              label: Text('DÉCONNEXION',
                  style: GoogleFonts.cinzel(letterSpacing: 2, fontSize: 13)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: BorderSide(color: AppColors.error.withOpacity(0.4)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ),
        ],
      ),
    ).animate(delay: 600.ms).fadeIn(duration: 400.ms);
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('Déconnexion',
            style: GoogleFonts.cinzel(color: AppColors.textPrimary, fontSize: 16)),
        content: Text('Vos stats sont sauvegardées.\nÀ bientôt ${player.username} !',
            style: GoogleFonts.raleway(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler', style: GoogleFonts.raleway(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthBloc>().add(AuthLogoutRequested());
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text('Quitter',
                style: GoogleFonts.cinzel(color: Colors.white, letterSpacing: 1)),
          ),
        ],
      ),
    );
  }

  Color _winRateColor(double rate) {
    if (rate >= 60) return AppColors.success;
    if (rate >= 40) return AppColors.gold;
    return AppColors.textMuted;
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final int delay;

  const _StatCard({
    required this.label, required this.value,
    required this.color, required this.icon, required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: color.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color.withOpacity(0.7), size: 18),
          const SizedBox(height: 6),
          Text(value,
              style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: GoogleFonts.raleway(fontSize: 8, color: AppColors.textMuted, letterSpacing: 1),
              textAlign: TextAlign.center),
        ],
      ),
    )
        .animate(delay: Duration(milliseconds: delay))
        .fadeIn(duration: 400.ms)
        .scale(begin: const Offset(0.9, 0.9), duration: 400.ms, curve: Curves.easeOut);
  }
}
