import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../bloc/online_game_bloc.dart';
import '../../../game/domain/entities/game_entities.dart';
import '../../../game/domain/usecases/game_engine.dart';
import '../../../game/presentation/widgets/game_end_overlay.dart';
import '../../domain/entities/online_game.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/game_constants.dart';

class OnlineGameScreen extends StatefulWidget {
  final OnlineGame game;
  final String myPlayerId;
  final String myUsername;
  final String opponentUsername;
  final bool iAmWhite;

  const OnlineGameScreen({
    super.key,
    required this.game,
    required this.myPlayerId,
    required this.myUsername,
    required this.opponentUsername,
    required this.iAmWhite,
  });

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OnlineGameBloc>().add(OnlineGameInitialized(
        game:             widget.game,
        myPlayerId:       widget.myPlayerId,
        myUsername:       widget.myUsername,
        opponentUsername: widget.opponentUsername,
        iAmWhite:         widget.iAmWhite,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      // Correction : onPopInvokedWithResult remplace onPopInvoked (déprécié depuis v3.22)
      onPopInvokedWithResult: (_, __) => _showExitDialog(context),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<OnlineGameBloc, OnlineGameState>(
          builder: (context, state) {
            return Stack(
              children: [
                _buildBackground(),
                SafeArea(
                  child: Column(
                    children: [
                      _buildTopBar(context, state),
                      const SizedBox(height: 12),
                      _buildOnlineInfoBar(state),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: state.engine != null
                              ? _OnlineBoardWidget(state: state)
                              : const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.gold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStatusBar(state),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                if (state.opponentDisconnected)
                  _buildDisconnectedOverlay(context),
                if (state.phase == OnlineGamePhase.gameOver &&
                    !state.opponentDisconnected)
                  GameEndOverlay(
                    winnerName: state.winnerName,
                    gameStatus: state.engine?.gameStatus ?? GameConstants.resultDraw,
                    currentPlayerName: state.myUsername,
                    onPlayAgain: () => context.go('/online'),
                    onMainMenu:  () => context.go('/'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBackground() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A0A0F), Color(0xFF080F0A), Color(0xFF0A0A0F)],
          ),
        ),
      );

  Widget _buildTopBar(BuildContext context, OnlineGameState state) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            IconButton(
              onPressed: () => _showExitDialog(context),
              icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textSecondary),
            ),
            const Spacer(),
            Column(
              children: [
                Text(
                  'EN LIGNE',
                  style: GoogleFonts.cinzel(
                    fontSize: 14,
                    letterSpacing: 4,
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.success,
                      ),
                    ).animate(onPlay: (c) => c.repeat())
                        .fadeIn(duration: 800.ms)
                        .then()
                        .fadeOut(duration: 800.ms),
                    const SizedBox(width: 4),
                    Text(
                      'Connecté',
                      style: GoogleFonts.raleway(
                        fontSize: 9, color: AppColors.textMuted, letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                state.onlineGame?.roomCode ?? '',
                style: GoogleFonts.cinzel(
                  fontSize: 12, color: AppColors.gold, letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildOnlineInfoBar(OnlineGameState state) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _OnlinePlayerChip(
              name:     widget.iAmWhite ? state.myUsername : state.opponentUsername,
              isWhite:  true,
              isMyTurn: state.engine?.currentPlayer == GameConstants.playerWhite,
              isMe:     widget.iAmWhite,
            ),
            const Spacer(),
            // Correction : _TurnDot reçoit maintenant un Player enum, pas un int
            _TurnDot(currentPlayer: state.engine?.currentPlayer ?? GameConstants.playerWhite),
            const Spacer(),
            _OnlinePlayerChip(
              name:     widget.iAmWhite ? state.opponentUsername : state.myUsername,
              isWhite:  false,
              isMyTurn: state.engine?.currentPlayer == GameConstants.playerBlack,
              isMe:     !widget.iAmWhite,
            ),
          ],
        ),
      );

  Widget _buildStatusBar(OnlineGameState state) {
    String message;
    Color color;

    switch (state.phase) {
      case OnlineGamePhase.myTurn:
        message = 'À votre tour de jouer';
        color   = AppColors.gold;
        break;
      case OnlineGamePhase.opponentTurn:
        message = '${state.opponentUsername} réfléchit...';
        color   = AppColors.textSecondary;
        break;
      case OnlineGamePhase.submitting:
        message = 'Envoi du coup...';
        color   = AppColors.textMuted;
        break;
      default:
        message = '';
        color   = AppColors.textMuted;
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: message.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (state.phase == OnlineGamePhase.opponentTurn)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        color: AppColors.textSecondary, strokeWidth: 1.5,
                      ),
                    ),
                  if (state.phase == OnlineGamePhase.opponentTurn)
                    const SizedBox(width: 8),
                  Text(
                    message,
                    style: GoogleFonts.raleway(
                      fontSize: 13, color: color, letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox(height: 20),
    );
  }

  Widget _buildDisconnectedOverlay(BuildContext context) => Container(
        // Correction : withValues remplace withOpacity (déprécié)
        color: Colors.black.withValues(alpha: 0.9),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wifi_off_rounded, color: AppColors.error, size: 64)
                    .animate()
                    .scale(
                      begin: const Offset(0.5, 0.5),
                      duration: 500.ms,
                      curve: Curves.elasticOut,
                    ),
                const SizedBox(height: 24),
                Text(
                  'Adversaire déconnecté',
                  style: GoogleFonts.cinzel(
                    fontSize: 20, color: AppColors.textPrimary, letterSpacing: 2,
                  ),
                ).animate(delay: 200.ms).fadeIn(),
                const SizedBox(height: 12),
                Text(
                  'Votre adversaire a quitté la partie.',
                  style: GoogleFonts.raleway(fontSize: 14, color: AppColors.textSecondary),
                ).animate(delay: 400.ms).fadeIn(),
                const SizedBox(height: 48),
                ElevatedButton(
                  onPressed: () => context.go('/'),
                  child: Text(
                    'RETOUR AU MENU',
                    style: GoogleFonts.cinzel(letterSpacing: 3, fontSize: 13),
                  ),
                ).animate(delay: 600.ms).fadeIn().slideY(begin: 0.3),
              ],
            ),
          ),
        ),
      );

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(
          'Quitter la partie ?',
          style: GoogleFonts.cinzel(color: AppColors.textPrimary, fontSize: 16),
        ),
        content: Text(
          'Votre adversaire sera déclaré vainqueur si vous quittez.',
          style: GoogleFonts.raleway(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Continuer',
              style: GoogleFonts.raleway(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<OnlineGameBloc>().add(OnlineGameAbandoned());
              Navigator.pop(ctx);
              context.go('/');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(
              'Abandonner',
              style: GoogleFonts.cinzel(color: Colors.white, letterSpacing: 1),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Online Board Widget ──────────────────────────────────────────

class _OnlineBoardWidget extends StatelessWidget {
  final OnlineGameState state;
  const _OnlineBoardWidget({required this.state});

  @override
  Widget build(BuildContext context) {
    final engine = state.engine!;
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: AppColors.success.withValues(alpha: 0.4), width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.success.withValues(alpha: 0.15),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 10,
          ),
          itemCount: 100,
          itemBuilder: (context, index) {
            final row = index ~/ 10;
            final col = index % 10;
            return _buildSquare(context, engine, row, col);
          },
        ),
      ),
    );
  }

  Widget _buildSquare(
      BuildContext context, GameEngine engine, int row, int col) {
    final isDark     = (row + col) % 2 == 1;
    final pos        = Position(row, col);
    final piece      = engine.board[row][col];
    final isSelected = state.selectedPosition == pos;
    final isPossible = state.possibleDestinations.contains(pos);
    final isLastFrom = state.lastMove?.from == pos;
    final isLastTo   = state.lastMove?.to == pos;

    return GestureDetector(
      onTap: isDark && state.isMyTurn
          ? () => context.read<OnlineGameBloc>().add(OnlinePieceSelected(pos))
          : null,
      child: Container(
        color: isDark ? AppColors.boardDark : AppColors.boardLight,
        child: isDark
            ? Stack(
                children: [
                  if (isLastFrom || isLastTo) Container(color: AppColors.lastMove),
                  if (isSelected) Container(color: AppColors.selectedTile),
                  if (isPossible && piece.isEmpty)
                    Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.gold.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  if (isPossible && !piece.isEmpty)
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.error, width: 2),
                        color: AppColors.error.withValues(alpha: 0.2),
                      ),
                    ),
                  if (!piece.isEmpty)
                    _OnlinePiece(piece: piece, isSelected: isSelected),
                ],
              )
            : null,
      ),
    );
  }
}

class _OnlinePiece extends StatelessWidget {
  final Piece piece;
  final bool isSelected;
  const _OnlinePiece({required this.piece, this.isSelected = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: piece.isWhite ? AppColors.pawnWhite : AppColors.pawnBlack,
          border: Border.all(
            color: isSelected
                ? AppColors.gold
                : (piece.isWhite
                    ? AppColors.goldDark
                    : AppColors.gold.withValues(alpha: 0.4)),
            width: isSelected ? 3 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: (isSelected
                      ? AppColors.gold
                      : (piece.isWhite ? Colors.white : Colors.black))
                  .withValues(alpha: 0.4),
              blurRadius: isSelected ? 12 : 4,
            ),
          ],
          gradient: piece.isWhite
              ? RadialGradient(
                  center: const Alignment(-0.3, -0.3),
                  radius: 0.8,
                  colors: [
                    Colors.white.withValues(alpha: 0.9),
                    AppColors.pawnWhite,
                    AppColors.pawnWhite.withValues(alpha: 0.8),
                  ],
                )
              : const RadialGradient(
                  center: Alignment(-0.3, -0.3),
                  radius: 0.8,
                  colors: [
                    Color(0xFF3A2010),
                    AppColors.pawnBlack,
                    Color(0xFF0A0500),
                  ],
                ),
        ),
        child: piece.isKing
            ? const Center(
                child: Icon(Icons.star_rounded, color: AppColors.gold, size: 14),
              )
            : null,
      ),
    );
  }
}

// ── Player Chips ─────────────────────────────────────────────────

class _OnlinePlayerChip extends StatelessWidget {
  final String name;
  final bool isWhite;
  final bool isMyTurn;
  final bool isMe;
  const _OnlinePlayerChip({
    required this.name,
    required this.isWhite,
    required this.isMyTurn,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isMyTurn ? AppColors.surfaceElevated : AppColors.surface,
        border: Border.all(
          color: isMyTurn ? AppColors.success : AppColors.border,
          width: isMyTurn ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isWhite ? AppColors.pawnWhite : AppColors.pawnBlack,
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name.length > 10 ? '${name.substring(0, 10)}...' : name,
                style: GoogleFonts.cinzel(
                  fontSize: 11,
                  color: isMyTurn ? AppColors.textPrimary : AppColors.textSecondary,
                  fontWeight: isMyTurn ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              if (isMe)
                Text(
                  '(Vous)',
                  style: GoogleFonts.raleway(fontSize: 8, color: AppColors.gold),
                ),
            ],
          ),
          if (isMyTurn) ...[
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.success,
              ),
            )
                .animate(onPlay: (c) => c.repeat())
                .fadeIn(duration: 700.ms)
                .then()
                .fadeOut(duration: 700.ms),
          ],
        ],
      ),
    );
  }
}

// Correction : _TurnDot reçoit un [Player] enum (plus un int)
class _TurnDot extends StatelessWidget {
  final Player currentPlayer;
  const _TurnDot({required this.currentPlayer});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: currentPlayer == GameConstants.playerWhite
              ? AppColors.pawnWhite
              : AppColors.pawnBlack,
          border: Border.all(color: AppColors.success, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.success.withValues(alpha: 0.4),
              blurRadius: 8,
            ),
          ],
        ),
      );
}