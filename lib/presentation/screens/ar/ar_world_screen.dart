import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../../../core/bench/bench.dart';
import '../../../core/bench/geo_log.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/di/injection.dart';
import '../../../domain/entities/dance_entity.dart';
import '../../../domain/repositories/dance_repository.dart';
import '../../../domain/usecases/get_all_dances_usecase.dart';
import 'ar_screen.dart';

/// Campo de visión horizontal asumido para la cámara trasera del
/// dispositivo, usado para decidir si la danza cercana "cabe" en la
/// vista actual y en qué punto horizontal dibujar su avatar.
const double _cameraHalfFov = 32.0;

/// Filtro de distancia (m) del flujo de posiciones. Por defecto 5 m; para
/// medir la latencia de actualización del receptor sin depender del
/// desplazamiento, compilar con `--dart-define=BENCH_GPS_FILTRO=0`.
const int _gpsDistanceFilter =
    int.fromEnvironment('BENCH_GPS_FILTRO', defaultValue: 5);

class ArWorldScreen extends StatefulWidget {
  const ArWorldScreen({super.key});

  @override
  State<ArWorldScreen> createState() => _ArWorldScreenState();
}

class _ArWorldScreenState extends State<ArWorldScreen>
    with TickerProviderStateMixin {
  CameraController? _camera;
  StreamSubscription<Position>? _posStream;
  StreamSubscription<CompassEvent>? _compassStream;
  Position? _position;
  double? _heading;
  DanceEntity? _nearbyDance;
  double _nearbyDistance = double.infinity;
  List<DanceEntity> _allDances = [];

  /// Modo demostración: reubica los puntos de danza cerca de la posición
  /// actual del equipo, para poder probar el escáner sin viajar a los
  /// puntos reales en Cusco.
  bool _demoMode = false;
  Map<String, LatLng> _demoLocations = {};

  late final AnimationController _pulseAnim;
  late final AnimationController _radarAnim;

  static const double _detectionRadius = 500.0;

  // Colores del visor AR (fondo oscuro sobre cámara)
  static const Color _scanColor  = Color(0xFF00C9FF); // cian cámara
  static const Color _alertColor = Color(0xFFFFD700); // dorado alerta

  @override
  void initState() {
    super.initState();
    _loadDances();
    _pulseAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _radarAnim = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat();
    _initCamera();
    _startLocation();
    _startCompass();
  }

  Future<void> _loadDances() async {
    final all = await sl<GetAllDancesUseCase>()();
    if (mounted) setState(() => _allDances = all);
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty || !mounted) {
        return;
      }
      final ctrl = CameraController(cameras.first, ResolutionPreset.high,
          enableAudio: false);
      await ctrl.initialize();
      if (!mounted) {
        ctrl.dispose();
        return;
      }
      setState(() => _camera = ctrl);
    } catch (_) {}
  }

  Future<void> _startLocation() async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm != LocationPermission.whileInUse &&
        perm != LocationPermission.always) {
      return;
    }
    final swGps = Stopwatch()..start();
    var firstFix = true;
    _posStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high, distanceFilter: _gpsDistanceFilter),
    ).listen((pos) {
      // Precisión y velocidad permiten interpretar los tiempos: con filtro
      // de distancia, el intervalo entre posiciones depende de cuánto se
      // desplaza el usuario y no solo del receptor GNSS.
      final extra = 'precision ${pos.accuracy.toStringAsFixed(1)} m; '
          'velocidad ${pos.speed.toStringAsFixed(2)} m/s; '
          'filtro $_gpsDistanceFilter m';
      final escenario =
          firstFix ? 'gps_primer_fix_escaner' : 'gps_intervalo_actualizacion';
      final tiempo = swGps.elapsed;
      Bench.record(escenario, 'getPositionStream', tiempo, extra: extra);
      GeoLog.registrar(escenario,
          latitud: pos.latitude,
          longitud: pos.longitude,
          precision: pos.accuracy,
          velocidad: pos.speed,
          tiempo: tiempo);
      firstFix = false;
      swGps.reset();
      _onPosition(pos);
    }, onError: (Object e) {
      Bench.record('gps_primer_fix_escaner', 'getPositionStream', swGps.elapsed,
          ok: false, extra: '$e');
    });
  }

  /// Escucha el magnetómetro para saber hacia dónde apunta el dispositivo
  /// y así ubicar el avatar 3D flotante en el punto de la pantalla que
  /// corresponde a la dirección real de la danza (efecto Pokémon GO).
  void _startCompass() {
    if (FlutterCompass.events == null) return;
    _compassStream = FlutterCompass.events!.listen((event) {
      if (!mounted || event.heading == null) return;
      // El magnetómetro puede emitir a alta frecuencia; sólo reconstruimos
      // la UI cuando el rumbo cambia de forma perceptible para no saturar
      // el hilo principal con setState continuos.
      final heading = event.heading!;
      if (_heading != null && (heading - _heading!).abs() < 1.5) return;
      setState(() => _heading = heading);
    });
  }

  /// Rumbo (0-360°, norte = 0) desde la posición actual hacia la danza
  /// cercana detectada, o null si falta GPS o no hay ninguna cerca.
  double? get _bearingToNearby {
    if (_nearbyDance == null || _position == null) return null;
    final loc = _locFor(_nearbyDance!);
    final bearing = Geolocator.bearingBetween(
        _position!.latitude, _position!.longitude, loc.latitude, loc.longitude);
    return (bearing + 360) % 360;
  }

  /// Diferencia angular entre el rumbo hacia el objetivo y hacia dónde
  /// apunta el dispositivo, normalizada a -180..180 (0 = de frente,
  /// negativo = a la izquierda, positivo = a la derecha).
  double _relativeBearing(double target, double heading) {
    return (target - heading + 540) % 360 - 180;
  }

  /// Escala del avatar flotante según la cercanía: más grande mientras
  /// más cerca esté el usuario del punto de la danza.
  double get _avatarScale {
    if (_nearbyDistance.isInfinite) return 1.0;
    final t = 1 - (_nearbyDistance / _detectionRadius).clamp(0.0, 1.0);
    return 0.6 + t * 0.6;
  }

  void _onPosition(Position pos) {
    if (_demoMode && _demoLocations.isEmpty) {
      _demoLocations = _generateDemoLocations(pos);
    }
    DanceEntity? nearest;
    double minDist = double.infinity;
    for (final d in _allDances) {
      final loc = _locFor(d, pos);
      final dist = Geolocator.distanceBetween(
          pos.latitude, pos.longitude, loc.latitude, loc.longitude);
      if (dist < minDist) {
        minDist = dist;
        nearest = d;
      }
    }
    if (!mounted) return;
    setState(() {
      _position = pos;
      _nearbyDistance = minDist;
      _nearbyDance = minDist <= _detectionRadius ? nearest : null;
    });
  }

  /// Ubicación a usar para los cálculos de distancia: la simulada junto al
  /// equipo si el modo demo está activo; si no, el punto de la danza más
  /// cercano a [pos] (o a la posición actual): su lugar de origen o la Plaza
  /// de Armas, de modo que la danza se active cerca de cualquiera de los dos.
  LatLng _locFor(DanceEntity d, [Position? pos]) {
    if (_demoMode) return _demoLocations[d.id] ?? d.location;
    final p = pos ?? _position;
    final o = d.originLocation;
    if (p == null || o == null) return d.location;
    double dist(LatLng l) => Geolocator.distanceBetween(
        p.latitude, p.longitude, l.latitude, l.longitude);
    return dist(o) < dist(d.location) ? o : d.location;
  }

  /// Nombre del punto de [d] que usa [_locFor]: el origen o la Plaza de Armas.
  String _placeLabel(DanceEntity d) {
    if (_demoMode || d.originLocation == null) return d.locationName;
    return _locFor(d) == d.originLocation
        ? d.locationName
        : 'Plaza de Armas del Cusco';
  }

  /// Genera una ubicación por danza a corta distancia de [pos], repartidas
  /// en distintas direcciones para poder distinguirlas al desplazarse unos
  /// metros, todas dentro del radio de detección.
  Map<String, LatLng> _generateDemoLocations(Position pos) {
    final locations = <String, LatLng>{};
    for (var i = 0; i < _allDances.length; i++) {
      final bearing = (360 / _allDances.length) * i;
      final distance = 5.0 + (i * 5);
      locations[_allDances[i].id] =
          _destinationPoint(pos.latitude, pos.longitude, bearing, distance);
    }
    return locations;
  }

  /// Punto destino dado un origen, un rumbo (grados) y una distancia (m),
  /// usando la fórmula esférica estándar de navegación.
  LatLng _destinationPoint(
      double lat, double lon, double bearingDeg, double distanceM) {
    const earthRadius = 6371000.0;
    final brng = bearingDeg * math.pi / 180;
    final lat1 = lat * math.pi / 180;
    final lon1 = lon * math.pi / 180;
    final lat2 = math.asin(math.sin(lat1) * math.cos(distanceM / earthRadius) +
        math.cos(lat1) * math.sin(distanceM / earthRadius) * math.cos(brng));
    final lon2 = lon1 +
        math.atan2(
            math.sin(brng) * math.sin(distanceM / earthRadius) * math.cos(lat1),
            math.cos(distanceM / earthRadius) - math.sin(lat1) * math.sin(lat2));
    return LatLng(lat2 * 180 / math.pi, lon2 * 180 / math.pi);
  }

  void _toggleDemoMode() {
    _demoMode = !_demoMode;
    _demoLocations = !_demoMode
        ? {}
        : (_position != null ? _generateDemoLocations(_position!) : {});
    if (_position != null) {
      _onPosition(_position!);
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _pulseAnim.dispose();
    _radarAnim.dispose();
    _camera?.dispose();
    _posStream?.cancel();
    _compassStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildCamera(),
          Container(color: Colors.black.withValues(alpha: 0.35)),
          if (_nearbyDance != null) _buildFloatingAvatar(context),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: _nearbyDance != null
                      ? _buildFoundWidget(_nearbyDance!)
                      : _buildScanningWidget(),
                ),
                _buildRadarBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openAr(DanceEntity danza) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => ArScreen(danza: danza)));
  }

  /// Dibuja el avatar 3D de la danza cercana en el punto de la pantalla
  /// que corresponde a su dirección real (según brújula), o una flecha
  /// indicando hacia dónde girar si queda fuera del encuadre actual.
  Widget _buildFloatingAvatar(BuildContext context) {
    final danza = _nearbyDance!;
    final heading = _heading;
    final bearing = _bearingToNearby;

    // Sin brújula disponible: mejor esfuerzo, centrar el avatar.
    if (heading == null || bearing == null) {
      return Center(
        child: _AvatarBubble(
            key: ValueKey(danza.id),
            danza: danza,
            scale: _avatarScale,
            pulseAnim: _pulseAnim,
            onTap: () => _openAr(danza)),
      );
    }

    final relative = _relativeBearing(bearing, heading);
    final size = MediaQuery.of(context).size;

    if (relative.abs() <= _cameraHalfFov) {
      final t = (relative / _cameraHalfFov).clamp(-1.0, 1.0);
      final avatarSize = 130.0 * _avatarScale;
      final dx = t * (size.width / 2 - avatarSize / 2 - 12);
      return Positioned(
        top: size.height * 0.26,
        left: size.width / 2 + dx - avatarSize / 2,
        child: _AvatarBubble(
            key: ValueKey(danza.id),
            danza: danza,
            scale: _avatarScale,
            pulseAnim: _pulseAnim,
            onTap: () => _openAr(danza)),
      );
    }

    final pointsRight = relative > 0;
    return Positioned(
      top: size.height * 0.32,
      left: pointsRight ? null : 16,
      right: pointsRight ? 16 : null,
      child: _DirectionHint(danza: danza, pointsRight: pointsRight),
    );
  }

  Widget _buildCamera() {
    if (_camera?.value.isInitialized == true) return CameraPreview(_camera!);
    return Container(
      color: const Color(0xFF0A1020),
      child: const Center(
          child: CircularProgressIndicator(color: Color(0xFF00C9FF))),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ESCÁNER AR',
                  style: GoogleFonts.lato(
                      color: _scanColor,
                      fontSize: 14, fontWeight: FontWeight.w700,
                      letterSpacing: 1)),
              Text('Apunta la cámara a tu entorno',
                  style: GoogleFonts.lato(
                      color: Colors.white60, fontSize: 11)),
            ],
          ),
          const Spacer(),
          IconButton(
            tooltip: _demoMode
                ? 'Modo demo activo — puntos reubicados junto a ti'
                : 'Activar modo demo (reubicar puntos aquí)',
            icon: Icon(
              _demoMode ? Icons.pin_drop : Icons.pin_drop_outlined,
              color: _demoMode ? AppColors.gold : Colors.white70,
            ),
            onPressed: _toggleDemoMode,
          ),
          _GpsChip(hasPosition: _position != null),
        ],
      ),
    );
  }

  Widget _buildScanningWidget() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _radarAnim,
            builder: (_, __) => SizedBox(
              width: 200, height: 200,
              child: CustomPaint(
                  painter: _RadarPainter(_radarAnim.value, _scanColor)),
            ),
          ),
          const SizedBox(height: 24),
          Text('Escaneando entorno...',
              style: GoogleFonts.lato(
                  color: Colors.white, fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            _position == null
                ? 'Obteniendo señal GPS...'
                : 'Camina hacia un punto de danza',
            style: GoogleFonts.lato(color: Colors.white60, fontSize: 13),
          ),
          if (_demoMode) ...[
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
              ),
              child: Text('MODO DEMO — puntos simulados junto a ti',
                  style: GoogleFonts.lato(
                      color: AppColors.gold,
                      fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ],
          if (_nearbyDistance < double.infinity) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _scanColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: _scanColor.withValues(alpha: 0.5)),
              ),
              child: Text(
                'Más cercana: ${_nearbyDistance < 1000 ? '${_nearbyDistance.toStringAsFixed(0)} m' : '${(_nearbyDistance / 1000).toStringAsFixed(1)} km'}',
                style: GoogleFonts.lato(color: _scanColor, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFoundWidget(DanceEntity danza) {
    // El avatar 3D flotante (posicionado por brújula) ya cumple el rol
    // visual central; esta tarjeta se ubica en la parte inferior del
    // área disponible para no solaparlo, con los datos y el acceso a RA.
    return Align(
      alignment: const Alignment(0, 0.75),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _alertColor.withValues(alpha: 0.7)),
              boxShadow: [
                BoxShadow(
                    color: _alertColor.withValues(alpha: 0.2),
                    blurRadius: 16)
              ],
            ),
            child: Column(
              children: [
                Text('¡DANZA DETECTADA!',
                    style: GoogleFonts.lato(
                        color: _alertColor, fontSize: 11,
                        fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                const SizedBox(height: 8),
                Text(danza.name,
                    style: GoogleFonts.lato(
                        color: Colors.white, fontSize: 16,
                        fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center),
                if (danza.alternativeName.isNotEmpty)
                  Text(danza.alternativeName,
                      style: GoogleFonts.lato(
                          color: _alertColor, fontSize: 12)),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on,
                        color: Colors.white54, size: 13),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _nearbyDistance < 1000
                            ? '${_nearbyDistance.toStringAsFixed(0)} m · ${_placeLabel(danza)}'
                            : '${(_nearbyDistance / 1000).toStringAsFixed(1)} km · ${_placeLabel(danza)}',
                        style: GoogleFonts.lato(
                            color: Colors.white60, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ArScreen(danza: danza))),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: _alertColor,
                boxShadow: [
                  BoxShadow(
                      color: _alertColor.withValues(alpha: 0.4),
                      blurRadius: 16)
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.view_in_ar,
                      color: Colors.black, size: 20),
                  const SizedBox(width: 10),
                  Text('ACTIVAR RA',
                      style: GoogleFonts.lato(
                          color: Colors.black, fontSize: 14,
                          fontWeight: FontWeight.w800, letterSpacing: 1)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarBar() {
    final sorted = [..._allDances];
    if (_position != null) {
      sorted.sort((a, b) {
        final locA = _locFor(a);
        final locB = _locFor(b);
        final da = Geolocator.distanceBetween(_position!.latitude,
            _position!.longitude, locA.latitude, locA.longitude);
        final db = Geolocator.distanceBetween(_position!.latitude,
            _position!.longitude, locB.latitude, locB.longitude);
        return da.compareTo(db);
      });
    }
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PUNTOS DE DANZA',
              style: GoogleFonts.lato(
                  color: Colors.white38, fontSize: 9, letterSpacing: 2,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: sorted.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = sorted[i];
                final loc = _locFor(d);
                final dist = _position != null
                    ? Geolocator.distanceBetween(_position!.latitude,
                        _position!.longitude, loc.latitude, loc.longitude)
                    : null;
                final isNear = dist != null && dist <= _detectionRadius;
                final isActive = _nearbyDance?.id == d.id;
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: isActive
                        ? _alertColor.withValues(alpha: 0.2)
                        : isNear
                            ? AppColors.green.withValues(alpha: 0.15)
                            : Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isActive
                          ? _alertColor
                          : isNear
                              ? AppColors.green
                              : Colors.white24,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.alternativeName.isNotEmpty
                            ? d.alternativeName
                            : d.name.split(' ').take(2).join(' '),
                        style: GoogleFonts.lato(
                          color: isActive
                              ? _alertColor
                              : isNear
                                  ? AppColors.green
                                  : Colors.white60,
                          fontSize: 11, fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        dist != null
                            ? (dist < 1000
                                ? '${dist.toStringAsFixed(0)} m'
                                : '${(dist / 1000).toStringAsFixed(1)} km')
                            : '— m',
                        style: GoogleFonts.lato(
                            color:
                                isActive ? Colors.white70 : Colors.white38,
                            fontSize: 10),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GpsChip extends StatelessWidget {
  final bool hasPosition;
  const _GpsChip({required this.hasPosition});

  @override
  Widget build(BuildContext context) {
    final color = hasPosition ? AppColors.green : AppColors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(hasPosition ? Icons.gps_fixed : Icons.gps_not_fixed,
              color: color, size: 12),
          const SizedBox(width: 4),
          Text(hasPosition ? 'GPS OK' : 'GPS...',
              style: GoogleFonts.lato(
                  color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _RadarPainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    final ring = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawCircle(center, radius, ring);
    canvas.drawCircle(center, radius * 0.65,
        ring..color = color.withValues(alpha: 0.2));
    canvas.drawCircle(center, radius * 0.3,
        ring..color = color.withValues(alpha: 0.15));

    final sweepAngle = math.pi * 2 * progress;
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: sweepAngle - 0.8,
        endAngle: sweepAngle,
        colors: [Colors.transparent, color.withValues(alpha: 0.4)],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, sweepPaint);

    final line = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        center,
        Offset(center.dx + radius * math.cos(sweepAngle),
            center.dy + radius * math.sin(sweepAngle)),
        line);

    // corchetes de esquina
    const double c = 20.0, m = 6.0;
    final bp = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawLine(Offset(m, m + c), Offset(m, m), bp)
      ..drawLine(Offset(m, m), Offset(m + c, m), bp)
      ..drawLine(Offset(size.width - m, m + c), Offset(size.width - m, m), bp)
      ..drawLine(Offset(size.width - m, m),
          Offset(size.width - m - c, m), bp)
      ..drawLine(Offset(m, size.height - m - c),
          Offset(m, size.height - m), bp)
      ..drawLine(Offset(m, size.height - m),
          Offset(m + c, size.height - m), bp)
      ..drawLine(Offset(size.width - m, size.height - m - c),
          Offset(size.width - m, size.height - m), bp)
      ..drawLine(Offset(size.width - m, size.height - m),
          Offset(size.width - m - c, size.height - m), bp);
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.progress != progress || old.color != color;
}

/// Avatar 3D de la danza cercana, dibujado sobre el feed de cámara en el
/// punto que corresponde a su dirección real. Tocarlo abre el visor AR
/// completo.
class _AvatarBubble extends StatefulWidget {
  final DanceEntity danza;
  final double scale;
  final Animation<double> pulseAnim;
  final VoidCallback onTap;

  const _AvatarBubble({
    super.key,
    required this.danza,
    required this.scale,
    required this.pulseAnim,
    required this.onTap,
  });

  @override
  State<_AvatarBubble> createState() => _AvatarBubbleState();
}

class _AvatarBubbleState extends State<_AvatarBubble> {
  static const Color _alertColor = Color(0xFFFFD700);

  /// Archivo local del modelo (descargado/en caché). Hasta tenerlo no se monta
  /// el ModelViewer: cargar un .glb remoto en una WebView junto a la cámara
  /// satura el hilo principal.
  String? _localSrc;

  DanceEntity get danza => widget.danza;
  double get scale => widget.scale;
  Animation<double> get pulseAnim => widget.pulseAnim;
  VoidCallback get onTap => widget.onTap;

  @override
  void initState() {
    super.initState();
    sl<DanceRepository>().resolveArModel(danza.id).then((src) {
      if (mounted && src.startsWith('file:')) setState(() => _localSrc = src);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = 130.0 * scale;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulseAnim,
            // El círculo con el ModelViewer (WebView nativo) se construye
            // una sola vez aquí como `child`; solo los anillos de pulso se
            // reconstruyen en cada frame de la animación. Reconstruir el
            // ModelViewer en cada frame recrea la WebView y congela la app.
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: _alertColor.withValues(alpha: 0.5),
                      blurRadius: 30,
                      spreadRadius: 4),
                ],
              ),
              child: ClipOval(
                child: IgnorePointer(
                  // El ModelViewer capta gestos de arrastre/zoom; lo
                  // ignoramos aquí para que el tap abra el visor AR completo.
                  child: _localSrc == null
                      ? const Center(child: CircularProgressIndicator())
                      : ModelViewer(
                    key: ValueKey(danza.id),
                    src: _localSrc!,
                    alt: danza.displayName,
                    autoRotate: true,
                    autoPlay: true,
                    cameraControls: false,
                    disableZoom: true,
                    disablePan: true,
                    ar: false,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),
            ),
            builder: (_, child) {
              final pulse = pulseAnim.value;
              return Stack(
                alignment: Alignment.center,
                children: [
                  ...List.generate(2, (i) {
                    final ringSize = size + 20 + (i * 24) + (pulse * 18);
                    return Container(
                      width: ringSize,
                      height: ringSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _alertColor.withValues(
                              alpha: (0.4 - i * 0.15) * (1 - pulse * 0.4)),
                          width: 1.5,
                        ),
                      ),
                    );
                  }),
                  child!,
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _alertColor.withValues(alpha: 0.7)),
            ),
            child: Text(
              danza.alternativeName.isNotEmpty
                  ? danza.alternativeName
                  : danza.name,
              style: GoogleFonts.lato(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Indicador que aparece en el borde de la pantalla cuando la danza
/// detectada queda fuera del encuadre actual de la cámara, guiando al
/// usuario a girar hacia ella.
class _DirectionHint extends StatelessWidget {
  final DanceEntity danza;
  final bool pointsRight;

  const _DirectionHint({required this.danza, required this.pointsRight});

  static const Color _alertColor = Color(0xFFFFD700);

  @override
  Widget build(BuildContext context) {
    final label = danza.alternativeName.isNotEmpty
        ? danza.alternativeName
        : danza.name;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _alertColor, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!pointsRight)
            const Icon(Icons.chevron_left, color: _alertColor, size: 26),
          Text('Gira hacia\n$label',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700)),
          if (pointsRight)
            const Icon(Icons.chevron_right, color: _alertColor, size: 26),
        ],
      ),
    );
  }
}
