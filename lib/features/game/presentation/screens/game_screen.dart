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
  final AiDifficulty? aiDifficulty;                      // ← type fort, plus dynamic

  const GameScreen({
    super.key,
    required this.player1Name,
    required this.player2Name,
    this.player1Id,
    this.player2Id,
    required this.mode,
    this.aiDifficulty,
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
                        child: BoardWidget(),                // ← pas const (BoardWidget n'est pas const)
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
                      _buildMoveLog(state),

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
                  onMainMenu: () => context.go('/'),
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

  // GameInfoBar n'est pas const — on l'instancie normalement
  Widget _buildPlayerInfo() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: GameInfoBar(),
      );

  Widget _buildMoveLog(GameState state) {
    if (state.engine == null || state.engine!.moveHistory.isEmpty) {
      return const SizedBox(height: 32);
    }
    final history = state.engine!.moveHistory;
    final lastFew =
        history.length > 4 ? history.sublist(history.length - 4) : history;
    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: lastFew.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final move = lastFew[i];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Text(
              '(${move.from.row},${move.from.col})→'
              '(${move.to.row},${move.to.col})'
              '${move.isCapture ? " ×${move.captures.length}" : ""}',
              style: GoogleFonts.raleway(
                fontSize: 9,
                color: AppColors.textMuted,
              ),
            ),
          );
        },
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
              Navigator.pop(ctx);
              context.go('/');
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