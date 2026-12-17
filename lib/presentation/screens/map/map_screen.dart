import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/bench/bench.dart';
import '../../../core/bench/geo_log.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/di/injection.dart';
import '../../../domain/entities/dance_entity.dart';
import '../../../domain/usecases/get_all_dances_usecase.dart';
import '../../widgets/dance_image.dart';
import '../dances/dance_detail_screen.dart';
import '../ar/ar_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapCtrl = MapController();
  List<DanceEntity> _dances = [];
  DanceEntity? _selected;
  LatLng? _userPos;
  String? _categoria; // null = todas

  List<DanceEntity> get _visible => _categoria == null
      ? _dances
      : _dances.where((d) => d.categoria == _categoria).toList();

  /// Centra la danza: encuadra origen y Plaza de Armas a la vez (si hay
  /// origen); si no, solo la plaza.
  void _focus(DanceEntity danza) {
    final o = danza.originLocation;
    if (o == null) {
      _mapCtrl.move(danza.location, 16);
      return;
    }
    _mapCtrl.fitCamera(CameraFit.coordinates(
      coordinates: [o, danza.location],
      padding: const EdgeInsets.fromLTRB(60, 60, 60, 220),
      maxZoom: 16,
    ));
  }
  static const LatLng _cusco = LatLng(-13.5167, -71.9782); // Frente a la Catedral, Plaza de Armas

  @override
  void initState() {
    super.initState();
    _loadDances();
    _getLocation();
  }

  Future<void> _loadDances() async {
    final all = await sl<GetAllDancesUseCase>()();
    if (mounted) setState(() => _dances = all);
  }

  Future<void> _getLocation() async {
    // El cronómetro arranca recién al pedir la posición, para no incluir el
    // tiempo que el usuario tarda en responder el diálogo de permisos.
    final sw = Stopwatch();
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.whileInUse || p == LocationPermission.always) {
        sw.start();
        final pos = await Geolocator.getCurrentPosition();
        sw.stop();
        Bench.record('gps_primer_fix_mapa', 'getCurrentPosition', sw.elapsed,
            extra: 'precision ${pos.accuracy.toStringAsFixed(1)} m');
        GeoLog.registrar('gps_primer_fix_mapa',
            latitud: pos.latitude,
            longitud: pos.longitude,
            precision: pos.accuracy,
            velocidad: pos.speed,
            tiempo: sw.elapsed);
        if (mounted) setState(() => _userPos = LatLng(pos.latitude, pos.longitude));
      }
    } catch (e) {
      if (sw.isRunning) {
        sw.stop();
        Bench.record('gps_primer_fix_mapa', 'getCurrentPosition', sw.elapsed,
            ok: false, extra: '$e');
      }
    }
  }

  Widget _buildFilters() {
    final cats = _dances.map((d) => d.categoria).toSet().toList()..sort();
    Widget chip(String label, String? value) {
      final sel = _categoria == value;
      final color = value == null ? AppColors.teal : AppColors.forCategory(value);
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: sel,
          showCheckmark: false,
          selectedColor: color,
          backgroundColor: AppColors.surface,
          side: BorderSide(color: sel ? color : AppColors.borderDim),
          labelStyle: GoogleFonts.lato(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: sel ? Colors.white : AppColors.textSecondary),
          onSelected: (_) => setState(() {
            _categoria = value;
            if (_selected != null &&
                value != null &&
                _selected!.categoria != value) {
              _selected = null;
            }
          }),
        ),
      );
    }

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [chip('Todas', null), for (final c in cats) chip(c, c)],
      ),
    );
  }

  /// Marcador de una danza: [origin] = su lugar de origen; si no, el punto
  /// de exhibición RA en la Plaza de Armas. Ambos seleccionan la misma danza.
  Marker _marker(DanceEntity danza, LatLng point, {required bool origin}) {
    final isSel = _selected?.id == danza.id;
    final color = AppColors.forCategory(danza.categoria);
    final circle = origin ? (isSel ? 38.0 : 30.0) : (isSel ? 46.0 : 36.0);
    return Marker(
      point: point,
      width: origin ? (isSel ? 44 : 36) : (isSel ? 52 : 42),
      height: origin ? (isSel ? 52 : 44) : (isSel ? 60 : 50),
      child: GestureDetector(
        onTap: () {
          setState(() => _selected = danza);
          _focus(danza);
        },
        child: Column(
          children: [
            Container(
              width: circle,
              height: circle,
              decoration: BoxDecoration(
                // Origen: círculo relleno de color; Plaza: círculo claro.
                color: (origin || isSel) ? color : AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                    color: origin ? Colors.white : color,
                    width: isSel ? 2 : 1.5),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: isSel ? 10 : 4,
                  ),
                ],
              ),
              child: Icon(origin ? Icons.home_work : Icons.festival,
                  color: (origin || isSel) ? Colors.white : color,
                  size: circle * 0.5),
            ),
            Container(width: 2, height: isSel ? 10 : 8, color: color),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // ── AppBar ───────────────────────────────────────────────────
          SafeArea(
            bottom: false,
            child: Container(
              color: AppColors.surface,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 8),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back,
                              color: AppColors.teal),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text('Explorar Danzas',
                              style: GoogleFonts.lato(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.my_location,
                              color: AppColors.teal),
                          onPressed: () => _mapCtrl.move(
                              _userPos ?? _cusco, 18),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (_dances.isNotEmpty) _buildFilters(),
                ],
              ),
            ),
          ),

          // ── Mapa ─────────────────────────────────────────────────────
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapCtrl,
                  options: MapOptions(
                    initialCenter: _cusco,
                    initialZoom: 18,
                    onTap: (_, __) => setState(() => _selected = null),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'com.unsaac.danzas_cusco_ar',
                    ),
                    if (_userPos != null)
                      MarkerLayer(markers: [
                        Marker(
                          point: _userPos!,
                          width: 24, height: 24,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.blue,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white, width: 2.5),
                              boxShadow: AppColors.cardShadow,
                            ),
                          ),
                        ),
                      ]),
                    // Línea origen → Plaza de Armas de la danza seleccionada.
                    if (_selected?.originLocation != null)
                      PolylineLayer(polylines: [
                        Polyline(
                          points: [_selected!.originLocation!, _selected!.location],
                          strokeWidth: 3,
                          color: AppColors.forCategory(_selected!.categoria)
                              .withValues(alpha: 0.6),
                        ),
                      ]),
                    // Origen (círculo con casa) y Plaza de Armas (festival).
                    MarkerLayer(
                      markers: [
                        for (final danza in _visible)
                          if (danza.originLocation != null)
                            _marker(danza, danza.originLocation!, origin: true),
                        for (final danza in _visible)
                          _marker(danza, danza.location, origin: false),
                      ],
                    ),
                  ],
                ),

                // ── Leyenda ───────────────────────────────────────────
                const Positioned(top: 10, left: 10, child: _MapLegend()),

                // ── Popup ─────────────────────────────────────────────
                if (_selected != null)
                  Positioned(
                    bottom: 20, left: 16, right: 16,
                    child: _DancePopup(
                      danza: _selected!,
                      onClose: () => setState(() => _selected = null),
                      onInfo: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  DanceDetailScreen(danza: _selected!))),
                      onAr: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ArScreen(danza: _selected!))),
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

class _DancePopup extends StatelessWidget {
  final DanceEntity danza;
  final VoidCallback onClose;
  final VoidCallback onInfo;
  final VoidCallback onAr;

  const _DancePopup({
    required this.danza,
    required this.onClose,
    required this.onInfo,
    required this.onAr,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forCategory(danza.categoria);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // barra de color superior por categoría
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: DanceImage(
                    path: danza.imageUrls.isNotEmpty
                        ? danza.imageUrls.first
                        : '',
                    width: 80, height: 80, fit: BoxFit.cover,
                    decodeWidth: 260,
                    errorBuilder: (_) => Container(
                      width: 80, height: 80,
                      color: color.withValues(alpha: 0.1),
                      child: Icon(Icons.festival, color: color, size: 36),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(danza.displayName,
                                style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary)),
                          ),
                          GestureDetector(
                            onTap: onClose,
                            child: const Icon(Icons.close,
                                size: 18, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.home_work,
                              size: 12, color: AppColors.textMuted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text('Origen: ${danza.locationName}',
                                style: GoogleFonts.lato(
                                    fontSize: 11,
                                    color: AppColors.textMuted),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.festival,
                              size: 12, color: AppColors.textMuted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text('Exhibición RA: Plaza de Armas',
                                style: GoogleFonts.lato(
                                    fontSize: 11,
                                    color: AppColors.textMuted),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: onInfo,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.teal,
                                side: const BorderSide(
                                    color: AppColors.teal, width: 1),
                                minimumSize: const Size(0, 34),
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text('Info',
                                  style: GoogleFonts.lato(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: onAr,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.teal,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 34),
                                padding: EdgeInsets.zero,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text('Ver AR',
                                  style: GoogleFonts.lato(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                    ],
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

/// Explica los dos tipos de marcador del mapa.
class _MapLegend extends StatelessWidget {
  const _MapLegend();

  @override
  Widget build(BuildContext context) {
    // Misma forma que en el mapa: origen = círculo relleno; plaza = círculo
    // claro con borde. El color depende de la categoría de cada danza.
    Widget row(IconData icon, bool filled, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: filled ? AppColors.ink : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ink, width: 1.5),
                ),
                child: Icon(icon,
                    size: 13, color: filled ? Colors.white : AppColors.ink),
              ),
              const SizedBox(width: 8),
              Text(text,
                  style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row(Icons.home_work, true, 'Lugar de origen'),
          row(Icons.festival, false, 'Plaza de Armas (RA)'),
        ],
      ),
    );
  }
}
