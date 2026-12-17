import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/bench/bench.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/di/injection.dart';
import '../../../domain/repositories/dance_repository.dart';
import '../home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;

  double _progreso = 0;
  bool _listo = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _scale = Tween<double>(begin: 0.88, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _ctrl.forward();
    _precargar();
  }

  /// Descarga catálogo y multimedias al iniciar; "Empezar" se habilita al
  /// terminar. Solo el catálogo es obligatorio (si falla, se ofrece reintentar).
  Future<void> _precargar() async {
    setState(() {
      _error = null;
      _progreso = 0;
    });
    try {
      await sl<DanceRepository>().preloadAll(onProgress: (p) {
        if (mounted) setState(() => _progreso = p);
      });
      if (!mounted) return;
      setState(() => _listo = true);
      // Solo en compilaciones de medición con --dart-define=BENCH_AUTO=true:
      // pasa sola al inicio para automatizar los arranques en frío.
      if (Bench.autoNavegar) _navegar();
    } catch (e) {
      if (mounted) {
        setState(() => _error =
            'No se pudo conectar con el servicio. Revisa tu conexión e intenta de nuevo.');
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _navegar() => Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final buttonLabel = _error != null
        ? 'Reintentar'
        : (_listo ? 'Empezar' : 'Descargando  ${(_progreso * 100).round()}%');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Fondo oscuro: íconos claros en la barra de estado mientras dura el splash.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.ink, Color(0xFF2E1B6B), Color(0xFF1B2F7A)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // Logo: único elemento animado.
                  ScaleTransition(
                    scale: _scale,
                    child: FadeTransition(
                      opacity: _fade,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.magenta.withValues(alpha: 0.25),
                              blurRadius: 60,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          width: 280,
                          height: 280,
                          cacheWidth: 560,
                          semanticLabel: 'Danzas del Cusco, realidad aumentada',
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _fade,
                    child: Text(
                      'Conoce las danzas del Cusco donde nacieron y revívelas en realidad aumentada.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.lato(
                        fontSize: 15,
                        height: 1.5,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Progreso o error
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.lato(
                            fontSize: 13, color: const Color(0xFFFFB4C0)),
                      ),
                    )
                  else if (!_listo)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _progreso,
                          minHeight: 5,
                          color: AppColors.gold,
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                        ),
                      ),
                    ),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _error != null
                          ? _precargar
                          : (_listo ? _navegar : null),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.ink,
                        disabledBackgroundColor:
                            Colors.white.withValues(alpha: 0.12),
                        disabledForegroundColor:
                            Colors.white.withValues(alpha: 0.6),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: Text(
                        buttonLabel,
                        style: GoogleFonts.lato(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),
                  Text(
                    'UNSAAC  ·  Tesis de Grado 2026',
                    style: GoogleFonts.lato(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
