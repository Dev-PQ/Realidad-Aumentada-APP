import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/bench/bench.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/di/injection.dart';
import '../../../domain/entities/dance_entity.dart';
import '../../blocs/dance/dance_bloc.dart';
import '../../blocs/dance/dance_event.dart';
import '../../blocs/dance/dance_state.dart';
import '../../widgets/dance_image.dart';
import '../dances/dance_detail_screen.dart';
import '../dances/dances_list_screen.dart';
import '../map/map_screen.dart';
import '../ar/ar_world_screen.dart';
import '../credits/credits_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  void setTab(int i) => setState(() => _currentIndex = i);

  /// Precarga en segundo plano —sin bloquear la UI— la primera imagen de cada
  /// danza y calienta la caché de su modelo 3D / audio, para que abrir una
  /// danza (o desplazar la lista) no tenga esperas. Se dispara una sola vez,
  /// al llegar la lista.
  void _prefetchMedia(BuildContext context, List<DanceEntity> dances) {
    for (final d in dances) {
      if (d.imageUrls.isNotEmpty) {
        precacheImage(
          CachedNetworkImageProvider(d.imageUrls.first),
          context,
          onError: (_, __) {},
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        // Tiempo desde que se solicita el catálogo hasta el primer cuadro
        // dibujado con los datos ya cargados (Tabla de carga del catálogo).
        Bench.start('catalogo_ui');
        return sl<DanceBloc>()..add(const LoadDances());
      },
      child: BlocListener<DanceBloc, DanceState>(
        listenWhen: (prev, curr) =>
            (curr is DanceLoaded && prev is! DanceLoaded) || curr is DanceError,
        listener: (context, state) {
          final ok = state is DanceLoaded;
          final extra = state is DanceLoaded
              ? '${state.dances.length} danzas'
              : (state is DanceError ? 'DanceError: ${state.message}' : '');
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final d = Bench.stop('catalogo_ui');
            if (d != null) {
              Bench.record('catalogo_ui', 'primer_cuadro_con_datos', d,
                  ok: ok, extra: extra);
            }
          });
          if (state is DanceLoaded) _prefetchMedia(context, state.dances);
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: IndexedStack(
            index: _currentIndex,
            children: [
              _MenuTab(onTabChange: setTab),
              const DancesListScreen(),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: 'Inicio',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.festival_outlined),
                activeIcon: Icon(Icons.festival),
                label: 'Danzas',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Tab inicio ────────────────────────────────────────────────────────────────
class _MenuTab extends StatelessWidget {
  final ValueChanged<int> onTabChange;
  const _MenuTab({required this.onTabChange});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // ── Portada con el logo ────────────────────────────────────────
        SliverAppBar(
          expandedHeight: 250,
          pinned: true,
          backgroundColor: AppColors.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          flexibleSpace: const FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            background: _HeroHeader(),
          ),
          title: Text(
            'Danzas del Cusco',
            style: GoogleFonts.lato(
                fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          titleSpacing: 20,
        ),

        // ── Acciones principales ───────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: _BigAction(
                    icon: Icons.camera_alt_rounded,
                    title: 'Escáner RA',
                    subtitle: 'Busca danzas cerca de ti',
                    filled: true,
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => const ArWorldScreen())),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BigAction(
                    icon: Icons.map_rounded,
                    title: 'Mapa',
                    subtitle: 'Origen y plaza de cada danza',
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const MapScreen())),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Danzas destacadas ──────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Danzas destacadas',
                    style: GoogleFonts.lato(
                        fontSize: 19, fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                GestureDetector(
                  onTap: () => onTabChange(1),
                  child: Text('Ver todas',
                      style: GoogleFonts.lato(
                          fontSize: 14, color: AppColors.teal,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: BlocBuilder<DanceBloc, DanceState>(
            builder: (context, state) {
              if (state is! DanceLoaded) {
                // Marcadores de posición mientras llegan los datos.
                return SizedBox(
                  height: 230,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: 3,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, __) => Container(
                      width: 170,
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                );
              }
              final preview = state.dances.take(6).toList();
              return SizedBox(
                height: 230,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: preview.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _FeaturedCard(
                    danza: preview[i],
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                DanceDetailScreen(danza: preview[i]))),
                  ),
                ),
              );
            },
          ),
        ),

        // ── Más ────────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
            child: Column(
              children: [
                _ActionButton(
                  icon: Icons.festival_outlined,
                  iconColor: AppColors.teal,
                  label: 'Ver todas las danzas',
                  onTap: () => onTabChange(1),
                ),
                const SizedBox(height: 10),
                _ActionButton(
                  icon: Icons.info_outline,
                  iconColor: AppColors.gold,
                  label: 'Créditos del proyecto',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const CreditsScreen())),
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }
}

// ── Portada: degradado de marca + logo (sin imágenes externas) ───────────────
class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.ink, Color(0xFF3A2380), Color(0xFF1B2F7A)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
      child: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Patrimonio cultural inmaterial',
                      style: GoogleFonts.lato(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.75))),
                  const SizedBox(height: 2),
                  Text('Danzas del\nCusco',
                      style: GoogleFonts.lato(
                          fontSize: 30,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5)),
                  const SizedBox(height: 10),
                  Container(width: 44, height: 3, color: AppColors.gold),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Image.asset(
              'assets/icon/app_icon.png',
              width: 120,
              height: 120,
              cacheWidth: 300,
              semanticLabel: 'Logo de Danzas del Cusco',
            ),
          ],
        ),
      ),
    );
  }
}

// ── Acción grande (Escáner RA / Mapa) ─────────────────────────────────────────
class _BigAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool filled;
  final VoidCallback onTap;

  const _BigAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : AppColors.textPrimary;
    final sub = filled
        ? Colors.white.withValues(alpha: 0.8)
        : AppColors.textMuted;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 132,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: filled
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.magenta, Color(0xFF7B2FB5)],
                )
              : null,
          color: filled ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: filled
              ? [
                  BoxShadow(
                      color: AppColors.magenta.withValues(alpha: 0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 6)),
                ]
              : AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 28, color: filled ? Colors.white : AppColors.teal),
            const Spacer(),
            Text(title,
                style: GoogleFonts.lato(
                    fontSize: 17, fontWeight: FontWeight.w800, color: fg)),
            const SizedBox(height: 2),
            Text(subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lato(fontSize: 12, height: 1.25, color: sub)),
          ],
        ),
      ),
    );
  }
}

// ── Tarjeta de danza destacada ────────────────────────────────────────────────
class _FeaturedCard extends StatelessWidget {
  final DanceEntity danza;
  final VoidCallback onTap;
  const _FeaturedCard({required this.danza, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forCategory(danza.categoria);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 170,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 5)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              DanceImage(
                path: danza.imageUrls.isNotEmpty ? danza.imageUrls.first : '',
                fit: BoxFit.cover,
                decodeWidth: 520,
                errorBuilder: (_) => Container(
                  color: color.withValues(alpha: 0.15),
                  child: Icon(Icons.festival, color: color, size: 40),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 36, 12, 12),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        danza.name.replaceFirst('Danza ', ''),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.lato(
                            fontSize: 15,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(danza.distrito,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.lato(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.75))),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(danza.categoria,
                      style: GoogleFonts.lato(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Botón de acción iOS ───────────────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppColors.buttonShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: GoogleFonts.lato(
                      fontSize: 16, color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500)),
            ),
            const Icon(Icons.chevron_right,
                color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }
}
