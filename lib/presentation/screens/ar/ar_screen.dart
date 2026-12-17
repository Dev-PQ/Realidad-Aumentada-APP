import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../core/bench/bench.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/di/injection.dart';
import '../../../core/utils/media_source.dart';
import '../../../domain/entities/dance_entity.dart';
import '../../../domain/repositories/dance_repository.dart';
import '../../widgets/audio_guide_button.dart';
import '../dances/dance_detail_screen.dart';

class ArScreen extends StatefulWidget {
  final DanceEntity danza;
  const ArScreen({super.key, required this.danza});

  @override
  State<ArScreen> createState() => _ArScreenState();
}

class _ArScreenState extends State<ArScreen> {
  final AudioPlayer _musicPlayer = AudioPlayer();
  bool _musicOn = false;
  bool _narrationActive = false;

  /// Ruta del modelo 3D ya resuelta (asset del bundle o archivo del servicio).
  /// `null` mientras se resuelve → se muestra un indicador de carga.
  String? _modelSrc;

  bool get _hasMusic => widget.danza.musicPath != null;

  /// Cronómetro de la tabla de carga del módulo de RA: arranca al entrar a
  /// la pantalla y registra (en tiempos acumulados) tres etapas con [Bench]:
  /// `ra_ruta_modelo`, `ra_visor_montado` y `ra_modelo_cargado` (evento
  /// `load` de `<model-viewer>`, fin real de la carga del `.glb`).
  final Stopwatch _swAr = Stopwatch();
  bool _loadRegistrado = false;

  /// Origen del modelo para el registro: recurso del APK o archivo descargado.
  String get _origenModelo =>
      (_modelSrc ?? '').startsWith('file:') ? 'archivo_descargado' : 'servicio_remoto';

  @override
  void initState() {
    super.initState();
    _swAr.start();
    _musicPlayer.setReleaseMode(ReleaseMode.loop);
    _resolveModel();
    if (_hasMusic) {
      _musicOn = true;
      _playMusic();
    }
  }

  Future<void> _resolveModel() async {
    final src = await sl<DanceRepository>().resolveArModel(widget.danza.id);
    _modelSrc = src;
    Bench.record('ra_ruta_modelo', widget.danza.id, _swAr.elapsed,
        extra: _origenModelo);
    if (mounted) {
      setState(() {});
      // Cuadro en que el ModelViewer (WebView) queda montado; la carga real
      // del .glb (lectura, procesamiento del glTF y subida a la GPU) sigue
      // después y se registra con el evento `load` (ver javascriptChannels).
      WidgetsBinding.instance.addPostFrameCallback((_) => Bench.record(
          'ra_visor_montado', widget.danza.id, _swAr.elapsed,
          extra: _origenModelo));
    }
  }

  @override
  void dispose() {
    _musicPlayer.dispose();
    super.dispose();
  }

  Future<void> _playMusic() async {
    if (!_hasMusic) return;
    try {
      final path = await sl<DanceRepository>().resolveAudio(widget.danza.id);
      await _musicPlayer.play(audioSourceFor(path));
    } catch (_) {
      if (mounted) {
        setState(() => _musicOn = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Música tradicional aún no disponible')),
        );
      }
    }
  }

  Future<void> _toggleMusic() async {
    if (!_hasMusic) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Música tradicional aún no disponible')),
      );
      return;
    }
    if (_musicOn) {
      await _musicPlayer.pause();
    } else if (!_narrationActive) {
      await _musicPlayer.resume();
    }
    setState(() => _musicOn = !_musicOn);
  }

  /// La audioguía llama a esto para pausar la música mientras narra,
  /// y para reanudarla al terminar (si el usuario la tenía activada).
  Future<void> _onNarrationStateChanged(bool isNarrating) async {
    _narrationActive = isNarrating;
    if (!_hasMusic) return;
    if (isNarrating) {
      await _musicPlayer.pause();
    } else if (_musicOn) {
      await _musicPlayer.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final danza = widget.danza;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          SafeArea(
            bottom: false,
            child: Container(
              color: AppColors.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 6),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back,
                              color: AppColors.teal),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(danza.name,
                                  style: GoogleFonts.lato(
                                      color: AppColors.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600)),
                              if (danza.alternativeName.isNotEmpty)
                                Text(danza.alternativeName,
                                    style: GoogleFonts.lato(
                                        color: AppColors.gold,
                                        fontSize: 12)),
                            ],
                          ),
                        ),
                        // toggle música
                        IconButton(
                          icon: Icon(
                            _musicOn ? Icons.music_note : Icons.music_off,
                            color: _musicOn
                                ? AppColors.teal
                                : AppColors.textMuted,
                          ),
                          onPressed: _toggleMusic,
                        ),
                        // badge AR
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppColors.teal.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.view_in_ar,
                                  color: AppColors.teal, size: 14),
                              const SizedBox(width: 4),
                              Text('AR',
                                  style: GoogleFonts.lato(
                                      color: AppColors.teal,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.info_outline,
                              color: AppColors.teal),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    DanceDetailScreen(danza: danza)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                ],
              ),
            ),
          ),

          // ── Visor 3D / AR ────────────────────────────────────────────
          Expanded(
            child: _modelSrc == null
                ? const ColoredBox(
                    color: Color(0xFF1A2535),
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white70),
                    ),
                  )
                : ModelViewer(
                    src: _modelSrc!,
                    iosSrc: defaultTargetPlatform == TargetPlatform.iOS
                        ? (danza.iosArModelPath ?? _modelSrc)
                        : null,
                    alt: danza.displayName,
                    ar: true,
                    arModes: const ['scene-viewer', 'webxr', 'quick-look'],
                    arScale: ArScale.auto,
                    arPlacement: ArPlacement.floor,
                    autoRotate: true,
                    autoPlay: true,
                    cameraControls: true,
                    shadowIntensity: 1.0,
                    shadowSoftness: 0.8,
                    environmentImage: 'neutral',
                    backgroundColor: const Color(0xFF1A2535),
                    // Tabla 4.3: reenvía el evento nativo `load` de
                    // <model-viewer> (glTF parseado + texturas listas) a
                    // Dart, para medir el fin real de la carga del .glb en
                    // vez de solo el montaje del WebView.
                    javascriptChannels: {
                      JavascriptChannel('FlutterBench', onMessageReceived: (msg) {
                        if (_loadRegistrado) return;
                        _loadRegistrado = true;
                        Bench.record(
                            'ra_modelo_cargado', danza.id, _swAr.elapsed,
                            extra: _origenModelo);
                      }),
                    },
                    relatedJs: '''
                      document.querySelector('model-viewer').addEventListener('load', function () {
                        if (window.FlutterBench) { FlutterBench.postMessage('loaded'); }
                      });
                    ''',
                  ),
          ),

          // ── Controles inferiores ─────────────────────────────────────
          Container(
            color: AppColors.surface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Divider(height: 1),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    child: Column(
                      children: [
                        AudioGuideButton(
                          danza: danza,
                          onPlayStateChanged: _onNarrationStateChanged,
                        ),
                        const SizedBox(height: 10),
                        // hint
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface2,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.touch_app,
                                  color: AppColors.textMuted, size: 14),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Arrastra para rotar  ·  Pellizca para zoom  ·  Toca AR',
                                  style: GoogleFonts.lato(
                                      color: AppColors.textMuted,
                                      fontSize: 11),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      DanceDetailScreen(danza: danza)),
                            ),
                            icon: const Icon(Icons.info_outline, size: 18),
                            label: Text('Ver Información Cultural',
                                style: GoogleFonts.lato(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.teal,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 13),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
