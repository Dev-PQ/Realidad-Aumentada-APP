import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/di/injection.dart';
import '../../core/utils/media_source.dart';
import '../../domain/entities/dance_entity.dart';
import '../../domain/repositories/dance_repository.dart';

/// Audioguía de la danza:
/// - Quechua: grabación real, se reproduce automáticamente una vez al
///   entrar a la pantalla (sin control manual del usuario).
/// - Español: TTS, se activa solo con el botón de play. Al presionarlo,
///   la grabación en quechua se pausa para escuchar la narración en
///   español, y se retoma al terminar.
class AudioGuideButton extends StatefulWidget {
  final DanceEntity danza;
  /// Se invoca con `true` mientras haya narración sonando (quechua o
  /// español) y con `false` cuando ambas están detenidas, para que la
  /// pantalla contenedora pueda pausar/reanudar otro audio (p. ej. la
  /// música de fondo) y evitar que se superpongan.
  final ValueChanged<bool>? onPlayStateChanged;

  const AudioGuideButton({
    super.key,
    required this.danza,
    this.onPlayStateChanged,
  });

  @override
  State<AudioGuideButton> createState() => _AudioGuideButtonState();
}

class _AudioGuideButtonState extends State<AudioGuideButton> {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _quPlayer = AudioPlayer();
  bool _esPlaying = false;
  bool _quPlaying = false;
  bool _quWasPlayingBeforeEs = false;

  bool get _quAvailable => widget.danza.audioQuPath != null;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('es-ES');
    _tts.setSpeechRate(0.48);
    _tts.setCompletionHandler(() async {
      if (mounted) setState(() => _esPlaying = false);
      if (_quWasPlayingBeforeEs) {
        _quWasPlayingBeforeEs = false;
        await _resumeQu();
      } else {
        widget.onPlayStateChanged?.call(false);
      }
    });
    _quPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _quPlaying = false);
      if (!_esPlaying) widget.onPlayStateChanged?.call(false);
    });
    _playQu();
  }

  @override
  void dispose() {
    _tts.stop();
    _quPlayer.dispose();
    super.dispose();
  }

  Future<void> _playQu() async {
    if (!_quAvailable) return;
    widget.onPlayStateChanged?.call(true);
    setState(() => _quPlaying = true);
    try {
      final path = await sl<DanceRepository>().resolveAudio(widget.danza.id);
      await _quPlayer.play(audioSourceFor(path));
    } catch (_) {
      if (mounted) setState(() => _quPlaying = false);
      widget.onPlayStateChanged?.call(false);
    }
  }

  Future<void> _resumeQu() async {
    if (!_quAvailable) return;
    setState(() => _quPlaying = true);
    widget.onPlayStateChanged?.call(true);
    await _quPlayer.resume();
  }

  Future<void> _toggleEs() async {
    if (_esPlaying) {
      await _tts.stop();
      setState(() => _esPlaying = false);
      if (_quWasPlayingBeforeEs) {
        _quWasPlayingBeforeEs = false;
        await _resumeQu();
      } else {
        widget.onPlayStateChanged?.call(false);
      }
      return;
    }

    _quWasPlayingBeforeEs = _quPlaying;
    if (_quPlaying) {
      await _quPlayer.pause();
      setState(() => _quPlaying = false);
    }
    setState(() => _esPlaying = true);
    widget.onPlayStateChanged?.call(true);
    await _tts.speak(widget.danza.description);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _toggleEs,
            child: Container(
              width: 44, height: 44,
              decoration: const BoxDecoration(
                color: AppColors.teal,
                shape: BoxShape.circle,
              ),
              child: Icon(_esPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Audioguía en español',
                    style: GoogleFonts.lato(
                        fontSize: 13, fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  !_quAvailable
                      ? 'Narración quechua no disponible aún'
                      : (_quPlaying
                          ? 'Narración quechua reproduciéndose…'
                          : 'Narración quechua'),
                  style: GoogleFonts.lato(
                      fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
