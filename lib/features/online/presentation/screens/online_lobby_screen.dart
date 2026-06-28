import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../bloc/online_lobby_bloc.dart';
import '../../../auth/domain/entities/app_player.dart';
import '../../domain/entities/online_game.dart';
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

  /// Couleur sélectionnée dans le color picker (onglet Créer)
  PieceColor _selectedColor = PieceColor.white;

  /// Timer de compte à rebours affiché dans la salle d'attente
  Timer? _countdownTimer;
  Duration _timeLeft = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  // ── Countdown ──────────────────────────────────────────────────
  void _startCountdown(DateTime expiresAt) {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = expiresAt.difference(DateTime.now());
      if (!mounted) return;
      setState(() => _timeLeft = left.isNegative ? Duration.zero : left);
    });
  }

  String get _countdownLabel {
    final s = _timeLeft.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  // ── Build ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return BlocListener<OnlineLobbyBloc, OnlineLobbyState>(
      listener: (context, state) {
        if (state is LobbyWaiting) {
          _startCountdown(state.expiresAt);
        }
        if (state is LobbyGameStarted) {
          _countdownTimer?.cancel();
          context.go('/game/online', extra: {
            'game':             state.game,
            'player':           widget.player,
            'iAmWhite':         state.iAmWhite,
            'myColor':          state.myColor,
            'opponentUsername': state.iAmWhite
                ? state.game.playerBlackUsername ?? 'Adversaire'
                : state.game.playerWhiteUsername ?? 'Adversaire',
          });
        }
        if (state is LobbyRoomExpired) {
          _countdownTimer?.cancel();
          _showExpiredDialog();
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
                        if (state is LobbyLoading)  return _buildLoading();
                        if (state is LobbyCreated || state is LobbyWaiting) {
                          return _buildWaitingRoom(state);
                        }
                        if (state is LobbyRoomExpired) return _buildExpiredView();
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

  // ── Background / TopBar / Header (inchangés) ──────────────────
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
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: AppColors.textSecondary),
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
            child: const Icon(Icons.public_rounded,
                color: AppColors.success, size: 36),
          ),
          const SizedBox(height: 16),
          Text('EN LIGNE',
              style: GoogleFonts.cinzel(
                  fontSize: 24, fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary, letterSpacing: 5)),
          const SizedBox(height: 6),
          Text("Jouez contre n'importe qui dans le monde",
              style: GoogleFonts.raleway(
                  fontSize: 13, color: AppColors.textSecondary)),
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
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: AppColors.surfaceElevated,
            border: Border(bottom: BorderSide(color: AppColors.gold, width: 2)),
          ),
          labelStyle: GoogleFonts.cinzel(
              fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2),
          unselectedLabelStyle:
              GoogleFonts.cinzel(fontSize: 11, letterSpacing: 2),
          labelColor: AppColors.gold,
          unselectedLabelColor: AppColors.textMuted,
          tabs: const [Tab(text: 'CRÉER'), Tab(text: 'REJOINDRE')],
        ),
      ).animate(delay: 300.ms).fadeIn(duration: 500.ms);

  Widget _buildTabContent(BuildContext context, OnlineLobbyState state) =>
      TabBarView(
        controller: _tabController,
        children: [
          _buildCreateTab(context),
          _buildJoinTab(context, state),
        ],
      );

  // ── Onglet CRÉER avec Color Picker ────────────────────────────
  Widget _buildCreateTab(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ── Color picker card ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                children: [
                  Text('CHOISISSEZ VOS PIONS',
                      style: GoogleFonts.cinzel(
                          fontSize: 11, color: AppColors.textMuted,
                          letterSpacing: 3)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _ColorOption(
                          color: PieceColor.white,
                          isSelected: _selectedColor == PieceColor.white,
                          onTap: () =>
                              setState(() => _selectedColor = PieceColor.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ColorOption(
                          color: PieceColor.black,
                          isSelected: _selectedColor == PieceColor.black,
                          onTap: () =>
                              setState(() => _selectedColor = PieceColor.black),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "L'adversaire recevra automatiquement les ${_selectedColor.opposite.label.toLowerCase()}",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.raleway(
                        fontSize: 12, color: AppColors.textMuted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // ── Info expiration ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(
                    color: AppColors.gold.withOpacity(0.2)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined,
                      color: AppColors.gold, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'La room expire après 1 minute si personne ne la rejoint',
                      style: GoogleFonts.raleway(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.read<OnlineLobbyBloc>().add(
                      CreateGameRequested(
                        widget.player.id,
                        _selectedColor,
                      ),
                    ),
                icon: const Icon(Icons.add_rounded),
                label: Text('CRÉER LA PARTIE',
                    style: GoogleFonts.cinzel(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ),
          ],
        ),
      ).animate(delay: 400.ms).fadeIn(duration: 400.ms);

  // ── Onglet REJOINDRE (inchangé) ───────────────────────────────
  Widget _buildJoinTab(BuildContext context, OnlineLobbyState state) =>
      Padding(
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
                  Text('CODE DE LA PARTIE',
                      style: GoogleFonts.cinzel(
                          fontSize: 11, color: AppColors.textMuted,
                          letterSpacing: 3)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _codeController,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    style: GoogleFonts.cinzel(
                        fontSize: 32, color: AppColors.gold,
                        letterSpacing: 10, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      hintText: '······',
                      hintStyle: GoogleFonts.cinzel(
                          fontSize: 32, color: AppColors.textMuted,
                          letterSpacing: 10),
                      counterText: '',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide:
                              const BorderSide(color: AppColors.border)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide:
                              const BorderSide(color: AppColors.gold, width: 2)),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'La couleur de vos pions sera attribuée automatiquement',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.raleway(
                        fontSize: 12, color: AppColors.textMuted),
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
                          JoinGameRequested(
                              _codeController.text, widget.player.id))
                    : null,
                icon: const Icon(Icons.login_rounded),
                label: Text('REJOINDRE',
                    style: GoogleFonts.cinzel(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                  disabledBackgroundColor: AppColors.surfaceElevated,
                ),
              ),
            ),
          ],
        ),
      ).animate(delay: 400.ms).fadeIn(duration: 400.ms);

  // ── Salle d'attente avec countdown ───────────────────────────
  Widget _buildWaitingRoom(OnlineLobbyState state) {
    final roomCode = state is LobbyCreated
        ? state.roomCode
        : (state as LobbyWaiting).roomCode;
    final myColor = state is LobbyCreated
        ? state.myColor
        : (state as LobbyWaiting).myColor;

    final isExpiringSoon = _timeLeft.inSeconds <= 15;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Pulsing dot
          _buildPulsingDot()
              .animate(onPlay: (c) => c.repeat())
              .scaleXY(begin: 0.9, end: 1.1, duration: 1000.ms),

          const SizedBox(height: 24),

          Text("EN ATTENTE D'UN ADVERSAIRE",
              style: GoogleFonts.cinzel(
                  fontSize: 13, color: AppColors.textSecondary,
                  letterSpacing: 2)),

          const SizedBox(height: 8),

          // Couleur choisie
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PieceColorDot(color: myColor, size: 14),
              const SizedBox(width: 8),
              Text(
                'Vous jouez les ${myColor.label.toLowerCase()}',
                style: GoogleFonts.raleway(
                    fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Code de la partie
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(
                  color: AppColors.gold.withOpacity(0.4), width: 1.5),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              children: [
                Text('CODE DE LA PARTIE',
                    style: GoogleFonts.cinzel(
                        fontSize: 10, color: AppColors.textMuted,
                        letterSpacing: 3)),
                const SizedBox(height: 12),
                Text(
                  roomCode,
                  style: GoogleFonts.cinzel(
                    fontSize: 44, fontWeight: FontWeight.w900,
                    color: AppColors.gold, letterSpacing: 12,
                    shadows: [
                      Shadow(
                          color: AppColors.gold.withOpacity(0.4),
                          blurRadius: 16)
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: roomCode));
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('Code copié !',
                          style: GoogleFonts.raleway(
                              color: AppColors.background)),
                      backgroundColor: AppColors.gold,
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text('COPIER',
                      style:
                          GoogleFonts.cinzel(fontSize: 11, letterSpacing: 2)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.gold,
                    side: const BorderSide(color: AppColors.gold, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Countdown timer ──
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isExpiringSoon
                  ? AppColors.error.withOpacity(0.1)
                  : AppColors.surface,
              border: Border.all(
                color: isExpiringSoon
                    ? AppColors.error.withOpacity(0.5)
                    : AppColors.border,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 14,
                  color: isExpiringSoon ? AppColors.error : AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  'Expire dans $_countdownLabel',
                  style: GoogleFonts.cinzel(
                    fontSize: 12,
                    letterSpacing: 1,
                    color: isExpiringSoon
                        ? AppColors.error
                        : AppColors.textMuted,
                    fontWeight: isExpiringSoon
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          OutlinedButton(
            onPressed: () =>
                context.read<OnlineLobbyBloc>().add(LobbyReset()),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.border),
              padding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 32),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4)),
            ),
            child: Text('ANNULER',
                style: GoogleFonts.cinzel(letterSpacing: 2, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // ── Vue expiration ─────────────────────────────────────────────
  Widget _buildExpiredView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.timer_off_rounded,
                      color: AppColors.error, size: 56)
                  .animate()
                  .scale(duration: 400.ms, curve: Curves.elasticOut),
              const SizedBox(height: 24),
              Text('Partie expirée',
                  style: GoogleFonts.cinzel(
                      fontSize: 18,
                      color: AppColors.textPrimary,
                      letterSpacing: 2)),
              const SizedBox(height: 8),
              Text("Personne n'a rejoint dans la minute impartie.",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.raleway(
                      fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () =>
                    context.read<OnlineLobbyBloc>().add(LobbyReset()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                ),
                child: Text('RECRÉER UNE PARTIE',
                    style: GoogleFonts.cinzel(
                        letterSpacing: 2, fontSize: 12)),
              ),
            ],
          ),
        ),
      );

  // ── Dialog expiration (fallback si BlocListener déclenche) ────
  void _showExpiredDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('Partie expirée',
            style: GoogleFonts.cinzel(
                color: AppColors.textPrimary, fontSize: 16)),
        content: Text(
          "Personne n'a rejoint votre partie dans la minute.\nLa room a été fermée automatiquement.",
          style: GoogleFonts.raleway(color: AppColors.textSecondary),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<OnlineLobbyBloc>().add(LobbyReset());
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.background),
            child: Text('OK',
                style: GoogleFonts.cinzel(letterSpacing: 2)),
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
          border:
              Border.all(color: AppColors.success.withOpacity(0.4), width: 2),
        ),
        child: Center(
          child: Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success.withOpacity(0.3),
              border: Border.all(color: AppColors.success, width: 2),
            ),
            child: const Icon(Icons.wifi_rounded,
                color: AppColors.success, size: 24),
          ),
        ),
      );

  Widget _buildLoading() => const Center(
        child:
            CircularProgressIndicator(color: AppColors.gold, strokeWidth: 2),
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
                const Icon(Icons.error_outline,
                    color: AppColors.error, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(message,
                      style: GoogleFonts.raleway(
                          color: AppColors.error, fontSize: 13)),
                ),
              ],
            ),
          ),
        ],
      );

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════
// WIDGETS RÉUTILISABLES
// ═══════════════════════════════════════════════════════════════

/// Carte de sélection de couleur de pion
class _ColorOption extends StatelessWidget {
  final PieceColor color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorOption({
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isWhite = color == PieceColor.white;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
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
            // Pion visuel
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isWhite ? const Color(0xFFEEEEEE) : const Color(0xFF1A0A00),
                border: Border.all(
                  color: isSelected ? AppColors.gold : AppColors.gold.withOpacity(0.4),
                  width: isSelected ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isSelected ? AppColors.gold : Colors.transparent)
                        .withOpacity(0.4),
                    blurRadius: 10,
                  ),
                ],
                gradient: isWhite
                    ? RadialGradient(
                        center: const Alignment(-0.3, -0.3),
                        radius: 0.8,
                        colors: [
                          Colors.white.withOpacity(0.9),
                          const Color(0xFFDDDDDD),
                        ],
                      )
                    : const RadialGradient(
                        center: Alignment(-0.3, -0.3),
                        radius: 0.8,
                        colors: [
                          Color(0xFF3A2010),
                          Color(0xFF0A0500),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              color.label.toUpperCase(),
              style: GoogleFonts.cinzel(
                fontSize: 11,
                letterSpacing: 2,
                color: isSelected ? AppColors.gold : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.gold, size: 14),
            ],
          ],
        ),
      ),
    );
  }
}

/// Petit indicateur coloré de pion (réutilisé dans la salle d'attente)
class _PieceColorDot extends StatelessWidget {
  final PieceColor color;
  final double size;
  const _PieceColorDot({required this.color, this.size = 10});

  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color == PieceColor.white
              ? const Color(0xFFEEEEEE)
              : const Color(0xFF1A0A00),
          border: Border.all(
              color: AppColors.gold.withOpacity(0.6), width: 1.5),
        ),
      );
}