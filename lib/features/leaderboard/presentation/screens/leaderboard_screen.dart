import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import '../bloc/leaderboard_bloc.dart';
import '../../../auth/domain/entities/app_player.dart';
import '../../../../core/theme/app_theme.dart';

class LeaderboardScreen extends StatefulWidget {
  final String? currentPlayerId;

  const LeaderboardScreen({super.key, this.currentPlayerId});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<LeaderboardBloc>().add(LeaderboardLoadRequested());
  }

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
                _buildHeader(context),
                Expanded(
                  child: BlocBuilder<LeaderboardBloc, LeaderboardState>(
                    builder: (context, state) {
                      if (state is LeaderboardLoading) return _buildSkeleton();
                      if (state is LeaderboardError) return _buildError(state.message);
                      if (state is LeaderboardLoaded) {
                        return _buildList(state);
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF0F0D08), AppColors.background],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textSecondary),
              ),
              const Spacer(),
              Column(
                children: [
                  Text('CLASSEMENT',
                      style: GoogleFonts.cinzel(
                        fontSize: 18, fontWeight: FontWeight.w700,
                        color: AppColors.gold, letterSpacing: 4,
                      )),
                  Text('MONDIAL',
                      style: GoogleFonts.cinzel(
                        fontSize: 10, color: AppColors.textMuted, letterSpacing: 4,
                      )),
                ],
              ),
              const Spacer(),
              IconButton(
                onPressed: () => context.read<LeaderboardBloc>().add(LeaderboardRefreshRequested()),
                icon: const Icon(Icons.refresh_rounded, color: AppColors.textSecondary),
              ),
            ],
          ),
          // Live indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.success),
              ).animate(onPlay: (c) => c.repeat()).fadeIn(duration: 800.ms).then().fadeOut(duration: 800.ms),
              const SizedBox(width: 6),
              Text('Temps réel',
                  style: GoogleFonts.raleway(fontSize: 10, color: AppColors.textMuted, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 16),
          // Column headers
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text('#',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(fontSize: 10, color: AppColors.textMuted, letterSpacing: 1)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('JOUEUR',
                      style: GoogleFonts.cinzel(fontSize: 10, color: AppColors.textMuted, letterSpacing: 1)),
                ),
                SizedBox(
                  width: 50,
                  child: Text('V', textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(fontSize: 10, color: AppColors.gold, letterSpacing: 1)),
                ),
                SizedBox(
                  width: 50,
                  child: Text('D', textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(fontSize: 10, color: AppColors.error.withOpacity(0.7), letterSpacing: 1)),
                ),
                SizedBox(
                  width: 55,
                  child: Text('WIN%', textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(fontSize: 10, color: AppColors.textMuted, letterSpacing: 1)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: AppColors.border),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.2, duration: 500.ms);
  }

  Widget _buildList(LeaderboardLoaded state) {
    if (state.entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.leaderboard_outlined, color: AppColors.textMuted, size: 48),
            const SizedBox(height: 16),
            Text('Aucun joueur encore',
                style: GoogleFonts.cinzel(color: AppColors.textMuted, fontSize: 14)),
            const SizedBox(height: 8),
            Text('Soyez le premier à jouer !',
                style: GoogleFonts.raleway(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async =>
          context.read<LeaderboardBloc>().add(LeaderboardRefreshRequested()),
      color: AppColors.gold,
      backgroundColor: AppColors.surfaceElevated,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: state.entries.length,
        itemBuilder: (context, index) {
          final entry = state.entries[index];
          final isCurrentPlayer = entry.player.id == state.currentPlayerId;
          return _LeaderboardRow(
            rank: entry.rank,
            player: entry.player,
            isCurrentPlayer: isCurrentPlayer,
            animationDelay: (index * 40).clamp(0, 800),
          );
        },
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: 10,
      itemBuilder: (_, i) => Shimmer.fromColors(
        baseColor: AppColors.surface,
        highlightColor: AppColors.surfaceElevated,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.textMuted, size: 48),
          const SizedBox(height: 16),
          Text(message,
              style: GoogleFonts.raleway(color: AppColors.textSecondary, fontSize: 14)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () =>
                context.read<LeaderboardBloc>().add(LeaderboardLoadRequested()),
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final int rank;
  final AppPlayer player;
  final bool isCurrentPlayer;
  final int animationDelay;

  const _LeaderboardRow({
    required this.rank,
    required this.player,
    required this.isCurrentPlayer,
    required this.animationDelay,
  });

  @override
  Widget build(BuildContext context) {
    final isTop3 = rank <= 3;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: isCurrentPlayer
            ? AppColors.gold.withOpacity(0.08)
            : (isTop3 ? AppColors.surfaceElevated : AppColors.surface),
        border: Border.all(
          color: isCurrentPlayer
              ? AppColors.gold.withOpacity(0.4)
              : (isTop3 ? _top3BorderColor() : AppColors.border),
          width: isCurrentPlayer || isTop3 ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Rank
            SizedBox(
              width: 40,
              child: isTop3
                  ? _Top3Badge(rank: rank)
                  : Text(
                      '$rank',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
            ),
            const SizedBox(width: 12),

            // Avatar + name
            Expanded(
              child: Row(
                children: [
                  _Avatar(username: player.username, rank: rank),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                player.username,
                                style: GoogleFonts.cinzel(
                                  fontSize: 13,
                                  fontWeight: isTop3 ? FontWeight.w700 : FontWeight.w500,
                                  color: isCurrentPlayer ? AppColors.gold : AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isCurrentPlayer) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.gold.withOpacity(0.15),
                                  border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text('Vous',
                                    style: GoogleFonts.raleway(
                                        fontSize: 8, color: AppColors.gold, letterSpacing: 1)),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          '${player.totalGames} parties',
                          style: GoogleFonts.raleway(fontSize: 10, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Wins
            SizedBox(
              width: 50,
              child: Text(
                '${player.wins}',
                textAlign: TextAlign.center,
                style: GoogleFonts.cinzel(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold,
                ),
              ),
            ),

            // Losses
            SizedBox(
              width: 50,
              child: Text(
                '${player.losses}',
                textAlign: TextAlign.center,
                style: GoogleFonts.cinzel(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error.withOpacity(0.7),
                ),
              ),
            ),

            // Win rate
            SizedBox(
              width: 55,
              child: Text(
                player.winRateDisplay,
                textAlign: TextAlign.center,
                style: GoogleFonts.raleway(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _winRateColor(player.winRate),
                ),
              ),
            ),
          ],
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: animationDelay))
        .fadeIn(duration: 400.ms)
        .slideX(begin: 0.2, duration: 400.ms, curve: Curves.easeOut);
  }

  Color _top3BorderColor() {
    switch (rank) {
      case 1: return const Color(0xFFFFD700).withOpacity(0.5);
      case 2: return const Color(0xFFC0C0C0).withOpacity(0.4);
      case 3: return const Color(0xFFCD7F32).withOpacity(0.4);
      default: return AppColors.border;
    }
  }

  Color _winRateColor(double rate) {
    if (rate >= 60) return AppColors.success;
    if (rate >= 40) return AppColors.gold;
    return AppColors.textMuted;
  }
}

class _Top3Badge extends StatelessWidget {
  final int rank;
  const _Top3Badge({required this.rank});

  @override
  Widget build(BuildContext context) {
    final colors = {
      1: [const Color(0xFFFFD700), const Color(0xFFB8860B)],
      2: [const Color(0xFFE8E8E8), const Color(0xFF808080)],
      3: [const Color(0xFFCD7F32), const Color(0xFF8B4513)],
    };
    final c = colors[rank] ?? [AppColors.textMuted, AppColors.textMuted];

    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: c, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Center(
        child: Text(
          '$rank',
          style: GoogleFonts.cinzel(
            fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String username;
  final int rank;
  const _Avatar({required this.username, required this.rank});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32, height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surfaceElevated,
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Text(
          username.substring(0, 1).toUpperCase(),
          style: GoogleFonts.cinzel(
            fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gold,
          ),
        ),
      ),
    );
  }
}
