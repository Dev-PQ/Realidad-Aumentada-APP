import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/dance_entity.dart';
import '../../widgets/audio_guide_button.dart';
import '../../widgets/cyber_info_section.dart';
import '../../widgets/dance_image.dart';
import '../ar/ar_screen.dart';

class DanceDetailScreen extends StatefulWidget {
  final DanceEntity danza;
  const DanceDetailScreen({super.key, required this.danza});

  @override
  State<DanceDetailScreen> createState() => _DanceDetailScreenState();
}

class _DanceDetailScreenState extends State<DanceDetailScreen> {
  int _imgIndex = 0;

  @override
  void initState() {
    super.initState();
    // La 1.ª imagen ya se carga como hero; se precargan las demás para que
    // el carrusel avance sin cortes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final url in widget.danza.imageUrls.skip(1)) {
        precacheImage(
          CachedNetworkImageProvider(url),
          context,
          onError: (_, __) {},
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.danza;
    final catColor = AppColors.forCategory(d.categoria);

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: ElevatedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ArScreen(danza: d))),
            icon: const Icon(Icons.view_in_ar),
            label: Text('Ver en realidad aumentada',
                style: GoogleFonts.lato(
                    fontSize: 16, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // ── SliverAppBar con carrusel ─────────────────────────────────
          SliverAppBar(
            expandedHeight: 340,
            pinned: true,
            backgroundColor: AppColors.surface,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _CircleBtn(
                icon: Icons.arrow_back,
                onTap: () => Navigator.pop(context),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: _CircleBtn(
                  icon: Icons.view_in_ar,
                  color: AppColors.teal,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ArScreen(danza: d))),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CarouselSlider.builder(
                    itemCount: d.imageUrls.length,
                    itemBuilder: (_, i, __) => DanceImage(
                      path: d.imageUrls[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (_) => Container(
                          color: AppColors.surface2,
                          child: Icon(Icons.festival,
                              size: 80, color: AppColors.gold)),
                    ),
                    options: CarouselOptions(
                      height: 340,
                      viewportFraction: 1.0,
                      autoPlay: d.imageUrls.length > 1,
                      autoPlayInterval: const Duration(seconds: 4),
                      onPageChanged: (i, _) =>
                          setState(() => _imgIndex = i),
                    ),
                  ),
                  // overlay inferior
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            AppColors.ink.withValues(alpha: 0.92),
                            AppColors.ink.withValues(alpha: 0),
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 56, 20, 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.name,
                                    style: GoogleFonts.lato(
                                        color: Colors.white, fontSize: 24,
                                        height: 1.15,
                                        fontWeight: FontWeight.w800)),
                                if (d.alternativeName.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 3),
                                    child: Text(d.alternativeName,
                                        style: GoogleFonts.lato(
                                            color: AppColors.goldLight,
                                            fontSize: 14,
                                            fontStyle: FontStyle.italic)),
                                  ),
                              ],
                            ),
                          ),
                          if (d.imageUrls.length > 1)
                            AnimatedSmoothIndicator(
                              activeIndex: _imgIndex,
                              count: d.imageUrls.length,
                              effect: const WormEffect(
                                dotHeight: 6, dotWidth: 6,
                                activeDotColor: AppColors.gold,
                                dotColor: Colors.white38,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Contenido ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // chips info
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: [
                      _InfoChip(
                          icon: Icons.category,
                          label: d.categoria,
                          color: catColor),
                      _InfoChip(
                          icon: Icons.location_on,
                          label: d.distrito,
                          color: AppColors.teal),
                      _InfoChip(
                          icon: Icons.place,
                          label: d.locationName,
                          color: AppColors.textMuted,
                          small: true),
                    ],
                  ),

                  // badge Patrimonio Cultural si aplica
                  if (d.isPatrimonioCultural) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.35),
                            width: 1),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.verified_rounded,
                              color: AppColors.gold, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Patrimonio Cultural Inmaterial de la Nación',
                                  style: GoogleFonts.lato(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.gold),
                                ),
                                Text(
                                  d.resolucion,
                                  style: GoogleFonts.lato(
                                      fontSize: 11,
                                      color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // sección label
                  _SectionLabel(title: 'Descripción'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Text(d.description,
                        style: GoogleFonts.lato(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            height: 1.65)),
                  ),

                  const SizedBox(height: 16),
                  AudioGuideButton(danza: d),

                  const SizedBox(height: 16),
                  CyberInfoSection(
                    icon: Icons.checkroom_outlined,
                    title: 'Vestimenta',
                    content: d.vestimenta,
                    accentColor: AppColors.gold,
                  ),
                  const SizedBox(height: 10),
                  CyberInfoSection(
                    icon: Icons.history_edu_outlined,
                    title: 'Orígenes',
                    content: d.origenes,
                    accentColor: AppColors.teal,
                  ),

                  const SizedBox(height: 24),
                  const _SectionLabel(title: 'Dónde verla'),
                  const SizedBox(height: 8),
                  _LocationCard(danza: d),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.color = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4)
            ],
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      );
}

class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: GoogleFonts.lato(
          fontSize: 16, color: AppColors.textPrimary,
          fontWeight: FontWeight.w800,
        ),
      );
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool small;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: small ? 8 : 10, vertical: small ? 4 : 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: GoogleFonts.lato(
                    fontSize: small ? 11 : 12,
                    color: color,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

/// Mini mapa con los dos puntos de la danza (origen y Plaza de Armas) y la
/// descripción de cada uno.
class _LocationCard extends StatelessWidget {
  final DanceEntity danza;
  const _LocationCard({required this.danza});

  @override
  Widget build(BuildContext context) {
    final origin = danza.originLocation;
    final plaza = danza.location;
    final color = AppColors.forCategory(danza.categoria);
    final points = [if (origin != null) origin, plaza];

    Marker pin(LatLng p, IconData icon, Color c) => Marker(
          point: p,
          width: 34,
          height: 34,
          child: Container(
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: AppColors.cardShadow,
            ),
            child: Icon(icon, color: Colors.white, size: 17),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 170,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: plaza,
                initialZoom: 15,
                initialCameraFit: origin == null
                    ? null
                    : CameraFit.coordinates(
                        coordinates: points,
                        padding: const EdgeInsets.all(40),
                        maxZoom: 16,
                      ),
                interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.unsaac.danzas_cusco_ar',
                ),
                if (origin != null)
                  PolylineLayer(polylines: [
                    Polyline(
                        points: points,
                        strokeWidth: 3,
                        color: color.withValues(alpha: 0.6)),
                  ]),
                MarkerLayer(markers: [
                  if (origin != null) pin(origin, Icons.home_work, color),
                  pin(plaza, Icons.festival, AppColors.magenta),
                ]),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                if (origin != null)
                  _PlaceRow(
                      icon: Icons.home_work,
                      color: color,
                      title: 'Lugar de origen',
                      subtitle: danza.locationName),
                if (origin != null) const SizedBox(height: 10),
                const _PlaceRow(
                    icon: Icons.festival,
                    color: AppColors.magenta,
                    title: 'Exhibición en realidad aumentada',
                    subtitle: 'Plaza de Armas del Cusco'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  const _PlaceRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.lato(
                        fontSize: 12, color: AppColors.textMuted)),
                Text(subtitle,
                    style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
              ],
            ),
          ),
        ],
      );
}
