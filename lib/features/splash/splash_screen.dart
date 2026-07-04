import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Splash screen affiché au lancement de l'application.
/// Navigue automatiquement vers [nextRoute] après [_duration].
class SplashScreen extends StatefulWidget {
  final String nextRoute;
  const SplashScreen({super.key, this.nextRoute = '/'});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Durée totale avant navigation
  static const Duration _duration = Duration(milliseconds: 2800);

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

    Future.delayed(_duration, () {
      if (!mounted) return;
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      Navigator.of(context).pushReplacementNamed(widget.nextRoute);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080810),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Fond : dégradé radial doré subtil ──────────────
          _buildBackground(),

          // ── Grille de plateau en filigrane ─────────────────
          _BoardWatermark(),

          // ── Contenu central ────────────────────────────────
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                // ── Icône / pion ────────────────────────────
                _buildPieceIcon(),

                const SizedBox(height: 36),

                // ── Titre ───────────────────────────────────
                _buildTitle(),

                const Spacer(flex: 3),

                // ── Indicateur de chargement ────────────────
                _buildLoader(),

                const SizedBox(height: 48),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Background ────────────────────────────────────────────────
  Widget _buildBackground() => Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.2),
            radius: 1.1,
            colors: [
              Color(0xFF14100A), // brun très sombre chaud
              Color(0xFF080810), // quasi-noir bleuté
            ],
          ),
        ),
      );

  // ── Pion central ──────────────────────────────────────────────
  Widget _buildPieceIcon() {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 0.85,
          colors: [
            Color(0xFF4A2C10),
            Color(0xFF1A0A00),
            Color(0xFF080400),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFD4A843),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD4A843).withOpacity(0.45),
            blurRadius: 32,
            spreadRadius: 4,
          ),
          BoxShadow(
            color: const Color(0xFFD4A843).withOpacity(0.15),
            blurRadius: 60,
            spreadRadius: 12,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.star_rounded,
          color: const Color(0xFFD4A843),
          size: 46,
          shadows: [
            Shadow(
              color: const Color(0xFFD4A843).withOpacity(0.8),
              blurRadius: 16,
            ),
          ],
        ),
      ),
    )
        .animate()
        .scale(
          begin: const Offset(0.4, 0.4),
          end: const Offset(1.0, 1.0),
          duration: 700.ms,
          curve: Curves.elasticOut,
        )
        .fadeIn(duration: 400.ms);
  }

  // ── Titre ─────────────────────────────────────────────────────
  Widget _buildTitle() {
    return Column(
      children: [
        Text(
          'DAMES',
          style: GoogleFonts.cinzel(
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFD4A843),
            letterSpacing: 14,
            shadows: [
              Shadow(
                color: const Color(0xFFD4A843).withOpacity(0.35),
                blurRadius: 24,
              ),
            ],
          ),
        )
            .animate(delay: 300.ms)
            .fadeIn(duration: 600.ms)
            .slideY(begin: 0.15, duration: 600.ms, curve: Curves.easeOut),

        const SizedBox(height: 4),

        Text(
          'FRANÇAISES',
          style: GoogleFonts.cinzel(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: const Color(0xFFD4A843).withOpacity(0.65),
            letterSpacing: 10,
          ),
        )
            .animate(delay: 500.ms)
            .fadeIn(duration: 600.ms)
            .slideY(begin: 0.1, duration: 600.ms, curve: Curves.easeOut),

        const SizedBox(height: 20),

        // Ligne décorative
        Container(
          width: 80,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                const Color(0xFFD4A843).withOpacity(0.6),
                Colors.transparent,
              ],
            ),
          ),
        ).animate(delay: 700.ms).fadeIn(duration: 500.ms).scaleX(
              begin: 0,
              duration: 700.ms,
              curve: Curves.easeOut,
            ),
      ],
    );
  }

  // ── Loader ────────────────────────────────────────────────────
  Widget _buildLoader() {
    return Column(
      children: [
        SizedBox(
          width: 120,
          child: LinearProgressIndicator(
            backgroundColor: const Color(0xFF1A1410),
            valueColor: const AlwaysStoppedAnimation(Color(0xFFD4A843)),
            minHeight: 1.5,
          )
              .animate(delay: 900.ms)
              .fadeIn(duration: 400.ms),
        ),
        const SizedBox(height: 14),
        Text(
          'CHARGEMENT…',
          style: GoogleFonts.cinzel(
            fontSize: 9,
            color: const Color(0xFFD4A843).withOpacity(0.4),
            letterSpacing: 4,
          ),
        ).animate(delay: 900.ms).fadeIn(duration: 400.ms),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Filigrane plateau de jeu
// ════════════════════════════════════════════════════════════════

class _BoardWatermark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.04,
      child: CustomPaint(
        painter: _BoardPainter(),
        child: const SizedBox.expand(),
      ),
    ).animate(delay: 200.ms).fadeIn(duration: 1200.ms);
  }
}

class _BoardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cells  = 10;
    final cell   = size.width / cells;
    final paint  = Paint()..color = const Color(0xFFD4A843);

    for (int r = 0; r < cells; r++) {
      for (int c = 0; c < cells; c++) {
        if ((r + c) % 2 == 1) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
