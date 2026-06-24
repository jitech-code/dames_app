import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../bloc/auth_bloc.dart';
import '../../../../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(AuthCheckRequested());
  }

  void _onPlay() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) {
      context.read<AuthBloc>().add(AuthLoginRequested(name));
    }
  }

  void _onGoogleSignIn() {
    context.read<AuthBloc>().add(AuthGoogleSignInRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          context.go('/home', extra: state.player);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            return Stack(
              children: [
                _buildBackground(),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildIcon().animate().scale(
                            begin: const Offset(0.5, 0.5),
                            duration: 800.ms,
                            curve: Curves.elasticOut,
                          ),

                          const SizedBox(height: 32),

                          Text('DAMES', style: Theme.of(context).textTheme.displayLarge)
                              .animate(delay: 200.ms)
                              .fadeIn(duration: 600.ms),

                          Text(
                            'FRANÇAISES',
                            style: GoogleFonts.cinzel(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              letterSpacing: 10,
                            ),
                          ).animate(delay: 400.ms).fadeIn(duration: 600.ms),

                          const SizedBox(height: 56),

                          _buildDivider().animate(delay: 600.ms).fadeIn(duration: 500.ms),

                          const SizedBox(height: 24),

                          // ── Erreur ──────────────────────────────────────
                          if (state is AuthError)
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                border: Border.all(
                                    color: AppColors.error.withValues(alpha: 0.4)),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: AppColors.error, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      state.message,
                                      style: GoogleFonts.raleway(
                                          color: AppColors.error, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ).animate().fadeIn().slideY(begin: -0.2),

                          // ── Champ pseudo ────────────────────────────────
                          TextField(
                            controller: _controller,
                            autofocus: true,
                            textAlign: TextAlign.center,
                            enabled: state is! AuthLoading,
                            style: GoogleFonts.cinzel(
                              fontSize: 20,
                              color: AppColors.textPrimary,
                              letterSpacing: 3,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Votre nom...',
                              hintStyle: GoogleFonts.cinzel(
                                  color: AppColors.textMuted, letterSpacing: 3),
                            ),
                            onSubmitted: (_) => _onPlay(),
                            onChanged: (_) {
                              if (state is AuthError) {
                                context
                                    .read<AuthBloc>()
                                    .add(AuthCheckRequested());
                              }
                            },
                          )
                              .animate(delay: 700.ms)
                              .fadeIn(duration: 500.ms)
                              .slideY(begin: 0.3, duration: 500.ms),

                          const SizedBox(height: 32),

                          // ── Bouton Jouer ────────────────────────────────
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: state is AuthLoading ? null : _onPlay,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: AppColors.background,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 18),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4)),
                              ),
                              child: state is AuthLoading
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        color: AppColors.background,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text(
                                      'JOUER',
                                      style: GoogleFonts.cinzel(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 6,
                                        color: AppColors.background,
                                      ),
                                    ),
                            ),
                          )
                              .animate(delay: 900.ms)
                              .fadeIn(duration: 500.ms)
                              .slideY(
                                  begin: 0.3,
                                  duration: 500.ms,
                                  curve: Curves.easeOut),

                          const SizedBox(height: 20),

                          // ── Séparateur OU ───────────────────────────────
                          Row(
                            children: [
                              Expanded(
                                  child: Container(
                                      height: 1, color: AppColors.border)),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16),
                                child: Text(
                                  'OU',
                                  style: GoogleFonts.cinzel(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                    letterSpacing: 3,
                                  ),
                                ),
                              ),
                              Expanded(
                                  child: Container(
                                      height: 1, color: AppColors.border)),
                            ],
                          ).animate(delay: 1000.ms).fadeIn(),

                          const SizedBox(height: 20),

                          // ── Bouton Google ───────────────────────────────
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed:
                                  state is AuthLoading ? null : _onGoogleSignIn,
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                side: BorderSide(
                                    color: AppColors.border, width: 1.5),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4)),
                                foregroundColor: AppColors.textPrimary,
                              ),
                              child: state is AuthGoogleLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: AppColors.gold,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        // Logo Google SVG inline (pas de dépendance externe)
                                        _GoogleLogo(),
                                        const SizedBox(width: 12),
                                        Text(
                                          'CONTINUER AVEC GOOGLE',
                                          style: GoogleFonts.cinzel(
                                            fontSize: 13,
                                            letterSpacing: 2,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ).animate(delay: 1050.ms).fadeIn(),

                          const SizedBox(height: 16),

                          Text(
                            'Nouveau joueur ou compte existant',
                            style: GoogleFonts.raleway(
                                fontSize: 11, color: AppColors.textMuted),
                          ).animate(delay: 1100.ms).fadeIn(),
                        ],
                      ),
                    ),
                  ),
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
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.5,
            colors: [Color(0xFF14100A), AppColors.background],
          ),
        ),
      );

  Widget _buildIcon() => Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
          ),
          boxShadow: [
            BoxShadow(
                color: AppColors.gold.withValues(alpha: 0.5),
                blurRadius: 24,
                spreadRadius: 4)
          ],
        ),
        child: const Icon(Icons.military_tech_rounded,
            size: 50, color: AppColors.background),
      );

  Widget _buildDivider() => Row(
        children: [
          Expanded(child: Container(height: 1, color: AppColors.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'ENTREZ VOTRE PSEUDO',
              style: GoogleFonts.cinzel(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  letterSpacing: 2),
            ),
          ),
          Expanded(child: Container(height: 1, color: AppColors.border)),
        ],
      );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

// ── Logo Google (SVG inline, sans dépendance) ─────────────────────
class _GoogleLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2;

    // Fond blanc
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()..color = Colors.white,
    );

    // Arc rouge (G)
    final rectFull = Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.72);
    canvas.drawArc(rectFull, -0.26, 3.67, false,
        Paint()
          ..color = const Color(0xFFEA4335)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.28);

    // Arc vert
    canvas.drawArc(rectFull, 3.4, 1.4, false,
        Paint()
          ..color = const Color(0xFF34A853)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.28);

    // Arc bleu
    canvas.drawArc(rectFull, 4.8, 0.84, false,
        Paint()
          ..color = const Color(0xFF4285F4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.28);

    // Barre horizontale bleue
    canvas.drawRect(
      Rect.fromLTWH(cx, cy - r * 0.11, r * 0.72, r * 0.22),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}