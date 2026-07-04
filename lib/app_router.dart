import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'features/auth/domain/entities/app_player.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/game/domain/usecases/ai_difficulty.dart';
import 'features/game/presentation/bloc/game_bloc.dart';
import 'features/game/presentation/screens/difficulty_selection_screen.dart';
import 'features/game/presentation/screens/game_screen.dart';
import 'features/game/presentation/screens/home_screen.dart';
import 'features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/online/domain/entities/online_game.dart';
import 'features/online/presentation/bloc/online_game_bloc.dart';
import 'features/online/presentation/bloc/online_lobby_bloc.dart';
import 'features/online/presentation/screens/online_game_screen.dart';
import 'features/online/presentation/screens/online_lobby_screen.dart';
import 'features/profile/presentation/profile_screen.dart';
import 'service_locator.dart';
import 'package:dames_app/core/constants/game_constants.dart' hide Player;




final sl = ServiceLocator.instance;

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
       
       GoRoute(
  path: '/splash',
  builder: (context, state) => const SplashScreen(nextRoute: '/'),
),

    // ── Auth ────────────────────────────────────────────────────
    GoRoute(
      path: '/',
      builder: (context, state) => BlocProvider(
        create: (_) => AuthBloc(
          loginOrRegister: sl.loginOrRegister,
          loadCurrent:     sl.loadCurrentPlayer,
          logout:          sl.logout,
        ),
        child: const LoginScreen(),
      ),
    ),

    // ── Home ────────────────────────────────────────────────────
    GoRoute(
      path: '/home',
      builder: (context, state) {
        final player = state.extra as AppPlayer;
        return MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => AuthBloc(
              loginOrRegister: sl.loginOrRegister,
              loadCurrent:     sl.loadCurrentPlayer,
              logout:          sl.logout,
            )..add(AuthCheckRequested())),
          ],
          child: HomeScreen(player: player),
        );
      },
    ),

    // ── Difficulty Selection ────────────────────────────────────
    GoRoute(
      path: '/game/difficulty',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return DifficultySelectionScreen(
          playerName: extra['playerName'] as String,
          playerId:   extra['playerId']   as String,
        );
      },
    ),

    // ── Local 1v1 ───────────────────────────────────────────────
    GoRoute(
      path: '/game/local',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return BlocProvider(
          create: (_) => GameBloc(),
          child: GameScreen(
            player1Name: extra['player1']   as String? ?? 'Joueur 1',
            player2Name: extra['player2']   as String? ?? 'Joueur 2',
            player1Id:   extra['player1Id'] as String?,
            mode:        GameMode.local,
            // ← AJOUT : couleur choisie dans le dialog du HomeScreen
            player1IsWhite: extra['player1IsWhite'] as bool? ?? true,
          ),
        );
      },
    ),

    // ── VS AI ───────────────────────────────────────────────────
    GoRoute(
      path: '/game/ai',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return BlocProvider(
          create: (_) => GameBloc(),
          child: GameScreen(
            player1Name:   extra['playerName'] as String? ?? 'Joueur',
            player2Name:   'Ordinateur',
            player1Id:     extra['playerId']   as String?,
            mode:          GameMode.vsAI,
            aiDifficulty:  extra['difficulty'] as AiDifficulty? ?? AiDifficulty.medium,
            // ← AJOUT : couleur choisie dans DifficultySelectionScreen
            player1IsWhite: extra['humanIsWhite'] as bool? ?? true,
          ),
        );
      },
    ),

    // ── Online Lobby ────────────────────────────────────────────
    GoRoute(
      path: '/online',
      builder: (context, state) {
        final player = state.extra as AppPlayer;
        return BlocProvider(
          create: (_) => OnlineLobbyBloc(repo: sl.onlineGameRepository),
          child: OnlineLobbyScreen(player: player),
        );
      },
    ),

    // ── Online Game ─────────────────────────────────────────────
    GoRoute(
      path: '/game/online',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        final game      = extra['game']             as OnlineGame;
        final player    = extra['player']           as AppPlayer;
        final iAmWhite  = extra['iAmWhite']         as bool;
        final opponent  = extra['opponentUsername'] as String;

        return BlocProvider(
          create: (_) => OnlineGameBloc(repo: sl.onlineGameRepository),
          child: OnlineGameScreen(
            game:             game,
            myPlayerId:       player.id,
            myUsername:       player.username,
            opponentUsername: opponent,
            iAmWhite:         iAmWhite,
          ),
        );
      },
    ),

    // ── Leaderboard ─────────────────────────────────────────────
    GoRoute(
      path: '/leaderboard',
      builder: (context, state) {
        final currentPlayerId = state.extra as String?;
        return BlocProvider(
          create: (_) => LeaderboardBloc(
            getLeaderboard:  sl.getLeaderboard,
            currentPlayerId: currentPlayerId,
          ),
          child: LeaderboardScreen(currentPlayerId: currentPlayerId),
        );
      },
    ),

    // ── Profile ─────────────────────────────────────────────────
    GoRoute(
      path: '/profile',
      builder: (context, state) {
        final player = state.extra as AppPlayer;
        return MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => AuthBloc(
              loginOrRegister: sl.loginOrRegister,
              loadCurrent:     sl.loadCurrentPlayer,
              logout:          sl.logout,
            )),
          ],
          child: ProfileScreen(player: player),
        );
      },
    ),
  ],
);