import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/board_widget.dart';
import '../widgets/game_info_bar.dart';
import '../widgets/game_end_overlay.dart';
import '../widgets/ai_thinking_indicator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/game_constants.dart';
import '../../domain/usecases/ai_difficulty.dart';       // ← AiDifficulty
import '../bloc/game_bloc.dart' hide GameMode;            // ← hide GameMode pour éviter l'ambiguïté

class GameScreen extends StatefulWidget {
  final String player1Name;
  final String player2Name;
  final String? player1Id;
  final String? player2Id;
  final GameMode mode;
  final AiDifficulty? aiDifficulty;

  /// true = player1 joue les BLANCS (commence en premier)
  /// false = player1 joue les NOIRS (l'IA ou player2 joue blanc et démarre)
  final bool player1IsWhite;

  const GameScreen({
    super.key,
    required this.player1Name,
    required this.player2Name,
    this.player1Id,
    this.player2Id,
    required this.mode,
    this.aiDifficulty,
    this.player1IsWhite = true,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GameBloc>().add(GameStarted(
        player1Name: widget.player1Name,
        player2Name: widget.player2Name,
        mode: widget.mode,
        aiDifficulty: widget.aiDifficulty ?? AiDifficulty.medium,
        player1IsWhite: widget.player1IsWhite,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<GameBloc, GameState>(
        builder: (context, state) {
          return Stack(
            children: [
              _buildBackground(),
              SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(context, state),
                    const SizedBox(height: 12),
                    _buildPlayerInfo(),
                    const SizedBox(height: 12),

                    // Board
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: BoardWidget(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // AI thinking indicator
                    if (state.phase == GamePhase.aiThinking &&
                        state.aiThinkingMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: AiThinkingIndicator(
                          message: state.aiThinkingMessage!,
                          difficulty: state.aiDifficulty,
                        ),
                      ),

                    if (state.phase != GamePhase.aiThinking)
                      _buildStatusMessage(state),

                    const SizedBox(height: 16),
                  ],
                ),
              ),

              // Game end overlay
              if (state.phase == GamePhase.animating ||
                  state.phase == GamePhase.gameOver)
                GameEndOverlay(
                  winnerName: state.winnerName,
                  gameStatus: state.engine?.gameStatus ?? GameConstants.resultDraw,
                  currentPlayerName: state.currentPlayerName,
                  onPlayAgain: () =>
                      context.read<GameBloc>().add(GameRestarted()),
                  onMainMenu: () => context.pop(), // ← revient au Home, pas au login
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBackground() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A0A0F),
              Color(0xFF0F0A08),
              Color(0xFF0A0A0F),
            ],
          ),
        ),
      );

  Widget _buildTopBar(BuildContext context, GameState state) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            IconButton(
              onPressed: () => _showExitDialog(context),
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: AppColors.textSecondary),
            ),
            const Spacer(),
            Column(
              children: [
                Text(
                  'DAMES FRANÇAISES',
                  style: GoogleFonts.cinzel(
                    fontSize: 13,
                    letterSpacing: 3,
                    color: AppColors.gold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (state.mode == GameMode.vsAI)
                  Text(
                    'IA · ${state.aiDifficulty.label}',
                    style: GoogleFonts.raleway(
                      fontSize: 9,
                      color: AppColors.textMuted,
                      letterSpacing: 2,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            IconButton(
              onPressed: state.phase == GamePhase.aiThinking
                  ? null
                  : () => _showRestartDialog(context),
              icon: Icon(
                Icons.refresh_rounded,
                color: state.phase == GamePhase.aiThinking
                    ? AppColors.textMuted
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );

  Widget _buildPlayerInfo() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: GameInfoBar(),
      );

  Widget _buildStatusMessage(GameState state) {
    if (state.engine == null) return const SizedBox(height: 32);

    String message;
    Color color;

    final isP1Turn = state.player1IsWhite
        ? state.engine!.currentPlayer == GameConstants.playerWhite
        : state.engine!.currentPlayer == GameConstants.playerBlack;

    if (state.phase == GamePhase.playing) {
      if (state.mode == GameMode.vsAI && !isP1Turn) {
        message = '';
        color = AppColors.textMuted;
      } else {
        message = 'À ${state.currentPlayerName} de jouer';
        color = AppColors.gold;
      }
    } else {
      message = '';
      color = AppColors.textMuted;
    }

    return SizedBox(
      height: 32,
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: message.isNotEmpty
              ? Text(
                  message,
                  key: ValueKey(message),
                  style: GoogleFonts.raleway(
                    fontSize: 13,
                    color: color,
                    letterSpacing: 0.5,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('Quitter ?',
            style: GoogleFonts.cinzel(
                color: AppColors.textPrimary, fontSize: 16)),
        content: Text('La partie sera perdue.',
            style: GoogleFonts.raleway(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler',
                style: GoogleFonts.raleway(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);   // ferme le dialog
              context.pop();        // ← revient à l'écran précédent (Home), pas au login
            },
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
  }

  void _showRestartDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('Recommencer ?',
            style: GoogleFonts.cinzel(
                color: AppColors.textPrimary, fontSize: 16)),
        content: Text('La partie actuelle sera abandonnée.',
            style: GoogleFonts.raleway(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler',
                style: GoogleFonts.raleway(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<GameBloc>().add(GameRestarted());
            },
            child: const Text('Recommencer'),
          ),
        ],
      ),
    );
  }
}