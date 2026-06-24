import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../bloc/online_lobby_bloc.dart';
import '../../../auth/domain/entities/app_player.dart';
import '../../../../core/theme/app_theme.dart';

class OnlineLobbyScreen extends StatefulWidget {
  final AppPlayer player;
  const OnlineLobbyScreen({super.key, required this.player});

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _codeController = TextEditingController();
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<OnlineLobbyBloc, OnlineLobbyState>(
      listener: (context, state) {
        if (state is LobbyGameStarted) {
          context.go('/game/online', extra: {
            'game':             state.game,
            'player':           widget.player,
            'iAmWhite':         state.isWhite,
            'opponentUsername': state.isWhite
                ? state.game.playerBlackUsername ?? 'Adversaire'
                : state.game.playerWhiteUsername ?? 'Adversaire',
          });
        }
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
                  _buildHeader().animate().fadeIn(duration: 600.ms).slideY(begin: -0.2),
                  const SizedBox(height: 32),
                  _buildTabs(),
                  const SizedBox(height: 24),
                  Expanded(
                    child: BlocBuilder<OnlineLobbyBloc, OnlineLobbyState>(
                      builder: (context, state) {
                        if (state is LobbyLoading) return _buildLoading();
                        if (state is LobbyCreated || state is LobbyWaiting) {
                          return _buildWaitingRoom(state);
                        }
                        if (state is LobbyError) return _buildWithError(state.message);
                        return _buildTabContent(context, state);
                      },
                    ),
                  ),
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
            center: Alignment(0, -0.4), radius: 1.3,
            colors: [Color(0xFF0A0F14), AppColors.background],
          ),
        ),
      );

  Widget _buildTopBar(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        child: Row(
          children: [
            IconButton(
              onPressed: () {
                context.read<OnlineLobbyBloc>().add(LobbyReset());
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textSecondary),
            ),
          ],
        ),
      );

  Widget _buildHeader() => Column(
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.success.withOpacity(0.3),
                AppColors.surfaceElevated,
              ]),
              border: Border.all(color: AppColors.success.withOpacity(0.4)),
            ),
            child: const Icon(Icons.public_rounded, color: AppColors.success, size: 36),
          ),
          const SizedBox(height: 16),
          Text('EN LIGNE', style: GoogleFonts.cinzel(
            fontSize: 24, fontWeight: FontWeight.w700,
            color: AppColors.textPrimary, letterSpacing: 5,
          )),
          const SizedBox(height: 6),
          Text('Jouez contre n\'importe qui dans le monde',
              style: GoogleFonts.raleway(fontSize: 13, color: AppColors.textSecondary)),
        ],
      );

  Widget _buildTabs() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(4),
        ),
        child: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.gold,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: AppColors.surfaceElevated,
            border: Border(bottom: BorderSide(color: AppColors.gold, width: 2)),
          ),
          labelStyle: GoogleFonts.cinzel(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2),
          unselectedLabelStyle: GoogleFonts.cinzel(fontSize: 11, letterSpacing: 2),
          labelColor: AppColors.gold,
          unselectedLabelColor: AppColors.textMuted,
          tabs: const [
            Tab(text: 'CRÉER'),
            Tab(text: 'REJOINDRE'),
          ],
        ),
      ).animate(delay: 300.ms).fadeIn(duration: 500.ms);

  Widget _buildTabContent(BuildContext context, OnlineLobbyState state) {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildCreateTab(context),
        _buildJoinTab(context, state),
      ],
    );
  }

  Widget _buildCreateTab(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                children: [
                  const Icon(Icons.add_circle_outline_rounded, color: AppColors.gold, size: 48),
                  const SizedBox(height: 16),
                  Text('Créer une partie', style: GoogleFonts.cinzel(
                    fontSize: 16, color: AppColors.textPrimary, letterSpacing: 1,
                  )),
                  const SizedBox(height: 8),
                  Text(
                    'Un code unique sera généré.\nPartagez-le avec votre adversaire.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.raleway(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.read<OnlineLobbyBloc>().add(
                    CreateGameRequested(widget.player.id)),
                icon: const Icon(Icons.add_rounded),
                label: Text('CRÉER LA PARTIE',
                    style: GoogleFonts.cinzel(fontWeight: FontWeight.w800, letterSpacing: 3, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ),
          ],
        ),
      ).animate(delay: 400.ms).fadeIn(duration: 400.ms);

  Widget _buildJoinTab(BuildContext context, OnlineLobbyState state) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                children: [
                  Text('CODE DE LA PARTIE', style: GoogleFonts.cinzel(
                    fontSize: 11, color: AppColors.textMuted, letterSpacing: 3,
                  )),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _codeController,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    style: GoogleFonts.cinzel(
                      fontSize: 32, color: AppColors.gold,
                      letterSpacing: 10, fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      hintText: '······',
                      hintStyle: GoogleFonts.cinzel(
                        fontSize: 32, color: AppColors.textMuted, letterSpacing: 10,
                      ),
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: const BorderSide(color: AppColors.gold, width: 2),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _codeController.text.length == 6
                    ? () => context.read<OnlineLobbyBloc>().add(
                          JoinGameRequested(_codeController.text, widget.player.id))
                    : null,
                icon: const Icon(Icons.login_rounded),
                label: Text('REJOINDRE',
                    style: GoogleFonts.cinzel(fontWeight: FontWeight.w800, letterSpacing: 3, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  disabledBackgroundColor: AppColors.surfaceElevated,
                ),
              ),
            ),
          ],
        ),
      ).animate(delay: 400.ms).fadeIn(duration: 400.ms);

  Widget _buildWaitingRoom(OnlineLobbyState state) {
    final roomCode = state is LobbyCreated
        ? state.roomCode
        : (state as LobbyWaiting).roomCode;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated waiting indicator
          _buildPulsingDot()
              .animate(onPlay: (c) => c.repeat()).scaleXY(begin: 0.9, end: 1.1, duration: 1000.ms),

          const SizedBox(height: 32),

          Text('EN ATTENTE D\'UN ADVERSAIRE',
              style: GoogleFonts.cinzel(fontSize: 13, color: AppColors.textSecondary, letterSpacing: 2)),

          const SizedBox(height: 32),

          // Room code display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.gold.withOpacity(0.4), width: 1.5),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              children: [
                Text('CODE DE LA PARTIE',
                    style: GoogleFonts.cinzel(fontSize: 10, color: AppColors.textMuted, letterSpacing: 3)),
                const SizedBox(height: 12),
                Text(
                  roomCode,
                  style: GoogleFonts.cinzel(
                    fontSize: 44, fontWeight: FontWeight.w900, color: AppColors.gold,
                    letterSpacing: 12,
                    shadows: [Shadow(color: AppColors.gold.withOpacity(0.4), blurRadius: 16)],
                  ),
                ),
                const SizedBox(height: 16),
                // Copy button
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: roomCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Code copié !',
                            style: GoogleFonts.raleway(color: AppColors.background)),
                        backgroundColor: AppColors.gold,
                        duration: const Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text('COPIER',
                      style: GoogleFonts.cinzel(fontSize: 11, letterSpacing: 2)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.gold,
                    side: const BorderSide(color: AppColors.gold, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          Text('Partagez ce code avec votre adversaire',
              style: GoogleFonts.raleway(fontSize: 12, color: AppColors.textMuted)),

          const Spacer(),

          OutlinedButton(
            onPressed: () {
              context.read<OnlineLobbyBloc>().add(LobbyReset());
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 32),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
            child: Text('ANNULER',
                style: GoogleFonts.cinzel(letterSpacing: 2, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildPulsingDot() => Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.success.withOpacity(0.15),
          border: Border.all(color: AppColors.success.withOpacity(0.4), width: 2),
        ),
        child: Center(
          child: Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success.withOpacity(0.3),
              border: Border.all(color: AppColors.success, width: 2),
            ),
            child: const Icon(Icons.wifi_rounded, color: AppColors.success, size: 24),
          ),
        ),
      );

  Widget _buildLoading() => const Center(
        child: CircularProgressIndicator(color: AppColors.gold, strokeWidth: 2),
      );

  Widget _buildWithError(String message) => Column(
        children: [
          Expanded(child: _buildTabContent(context, LobbyInitial())),
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.1),
              border: Border.all(color: AppColors.error.withOpacity(0.4)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(message,
                    style: GoogleFonts.raleway(color: AppColors.error, fontSize: 13))),
              ],
            ),
          ),
        ],
      );

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    super.dispose();
  }
}
