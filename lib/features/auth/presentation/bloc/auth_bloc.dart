import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/app_player.dart';
import '../../domain/usecases/auth_usecases.dart';
import '../../../../core/services/supabase_service.dart';

// ─── EVENTS ────────────────────────────────────────────────────

abstract class AuthEvent extends Equatable {
  @override List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {}

class AuthLoginRequested extends AuthEvent {
  final String username;
  AuthLoginRequested(this.username);
  @override List<Object?> get props => [username];
}

class AuthGoogleSignInRequested extends AuthEvent {}

class AuthLogoutRequested extends AuthEvent {}

// ─── STATES ────────────────────────────────────────────────────

abstract class AuthState extends Equatable {
  @override List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

/// État spécifique au chargement Google — permet d'afficher
/// un spinner uniquement sur le bouton Google sans bloquer le champ pseudo.
class AuthGoogleLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final AppPlayer player;
  AuthAuthenticated(this.player);
  @override List<Object?> get props => [player.id];
}

class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
  @override List<Object?> get props => [message];
}

// ─── BLOC ──────────────────────────────────────────────────────

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginOrRegisterUseCase _loginOrRegister;
  final LoadCurrentPlayerUseCase _loadCurrent;
  final LogoutUseCase _logout;

  AuthBloc({
    required LoginOrRegisterUseCase loginOrRegister,
    required LoadCurrentPlayerUseCase loadCurrent,
    required LogoutUseCase logout,
  })  : _loginOrRegister = loginOrRegister,
        _loadCurrent = loadCurrent,
        _logout = logout,
        super(AuthInitial()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginRequested>(_onLogin);
    on<AuthGoogleSignInRequested>(_onGoogleSignIn);
    on<AuthLogoutRequested>(_onLogout);
  }

  // ── Vérification au démarrage ───────────────────────────────

  Future<void> _onCheck(
      AuthCheckRequested event, Emitter<AuthState> emit) async {
    try {
      final player = await _loadCurrent.execute();
      if (player != null) {
        emit(AuthAuthenticated(player));
      }
      // Sinon on reste sur AuthInitial → écran de login visible
    } catch (_) {
      // Pas de session locale → on affiche le login normalement
    }
  }

  // ── Login par pseudo ────────────────────────────────────────

  Future<void> _onLogin(
      AuthLoginRequested event, Emitter<AuthState> emit) async {
    if (event.username.length < 2 || event.username.length > 20) {
      emit(AuthError('Le pseudo doit contenir entre 2 et 20 caractères.'));
      return;
    }

    emit(AuthLoading());
    try {
      final player = await _loginOrRegister.execute(event.username);
      emit(AuthAuthenticated(player));
    } catch (e) {
      emit(AuthError(_friendlyError(e)));
    }
  }

  // ── Google Sign-In via Supabase OAuth ──────────────────────

  Future<void> _onGoogleSignIn(
      AuthGoogleSignInRequested event, Emitter<AuthState> emit) async {
    emit(AuthGoogleLoading());
    try {
      // Supabase ouvre la popup Google et retourne une session
      await SupabaseService.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'http://localhost', // remplacer par votre URL de prod
      );

      // Après redirect, récupérer la session active
      final session = SupabaseService.client.auth.currentSession;
      if (session == null) {
        emit(AuthError('Connexion Google annulée.'));
        return;
      }

      final googleUser = session.user;
      // On utilise le display name Google ou l'email comme pseudo
      final rawName = googleUser.userMetadata?['full_name'] as String? ??
          googleUser.userMetadata?['name'] as String? ??
          googleUser.email?.split('@').first ??
          'Joueur';

      // Nettoyer le nom : max 20 chars, alphanumérique + espaces
      final username = _sanitizeUsername(rawName);

      // Créer ou récupérer le joueur dans notre table players
      final player = await _loginOrRegister.execute(username);
      emit(AuthAuthenticated(player));
    } on AuthException catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError(_friendlyError(e)));
    }
  }

  // ── Logout ──────────────────────────────────────────────────

  Future<void> _onLogout(
      AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _logout.execute();
    // Déconnexion Supabase OAuth si session active
    await SupabaseService.client.auth.signOut();
    emit(AuthInitial());
  }

  // ── Helpers ─────────────────────────────────────────────────

  String _sanitizeUsername(String raw) {
    // Garder lettres, chiffres, espaces, tirets — tronquer à 20
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9 \-_]'), '').trim();
    return cleaned.isEmpty ? 'Joueur' : cleaned.substring(0, cleaned.length.clamp(0, 20));
  }

  String _friendlyError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('network') || msg.contains('socket') || msg.contains('connection')) {
      return 'Erreur de connexion. Vérifiez votre réseau.';
    }
    if (msg.contains('unique') || msg.contains('duplicate')) {
      return 'Ce pseudo est déjà pris.';
    }
    return 'Une erreur est survenue. Réessayez.';
  }
}