import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/dance_entity.dart';
import '../../blocs/dance/dance_bloc.dart';
import '../../blocs/dance/dance_event.dart';
import '../../blocs/dance/dance_state.dart';
import '../../widgets/dance_image.dart';
import '../ar/ar_screen.dart';
import '../ar/ar_world_screen.dart';
import '../map/map_screen.dart';
import 'dance_detail_screen.dart';

// ── Paleta Claro (iOS-style) ──────────────────────────────────────────────────
class _Light {
  static const Color bg         = AppColors.background;
  static const Color surface    = Color(0xFFFFFFFF);
  static const Color surface2   = AppColors.surface2;
  static const Color label      = Color(0xFF1C1C1E);
  static const Color label2     = Color(0xFF3C3C43);
  static const Color label3     = Color(0xFF8E8E93);
  static const Color separator  = Color(0xFFE5E5EA);
  static const Color gold   = AppColors.gold;
  static const Color teal   = AppColors.teal;
  static const Color orange = Color(0xFFFF9500);
  static const Color blue   = Color(0xFF007AFF);

  static const Map<String, Color> categoryColors = {
    'Festiva'     : Color(0xFFFF9500),
    'Ancestral'   : Color(0xFF8E44AD),
    'Comunitaria' : Color(0xFF34C759),
    'Ritual'      : Color(0xFFFF3B30),
    'Naturaleza'  : Color(0xFF30D158),
  };

  static Color forCategory(String cat) =>
      categoryColors[cat] ?? const Color(0xFF007AFF);
}

class DancesListScreen extends StatefulWidget {
  const DancesListScreen({super.key});

  @override
  State<DancesListScreen> createState() => _DancesListScreenState();
}

class _DancesListScreenState extends State<DancesListScreen> {
  bool _isGridView = true;
  final _searchCtrl = TextEditingController();
  bool _showSearch = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      // Override local al tema oscuro — esta pantalla usa estilo claro
      data: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _Light.teal),
        scaffoldBackgroundColor: _Light.bg,
        fontFamily: GoogleFonts.lato().fontFamily,
      ),
      child: Scaffold(
        backgroundColor: _Light.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              _buildActionButtons(context),
              _buildToolbar(),
              BlocBuilder<DanceBloc, DanceState>(
                builder: (context, state) {
                  if (state is! DanceLoaded) return const SizedBox.shrink();
                  return _CategoryChips(
                    categories: state.categories,
                    selected: state.categoria,
                    onSelect: (c) =>
                        context.read<DanceBloc>().add(FilterByCategory(c)),
                  );
                },
              ),
              BlocBuilder<DanceBloc, DanceState>(
                builder: (context, state) {
                  if (state is! DanceLoaded) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Text(
                      '${state.filtered.length} danzas',
                      style: GoogleFonts.lato(
                          fontSize: 13, color: _Light.label3),
                    ),
                  );
                },
              ),
              Expanded(
                child: BlocBuilder<DanceBloc, DanceState>(
                  builder: (context, state) {
                    if (state is DanceLoading || state is DanceInitial) {
                      return const Center(
                          child: CircularProgressIndicator(color: _Light.teal));
                    }
                    if (state is DanceLoaded) {
                      if (state.filtered.isEmpty) return _buildEmpty();
                      return _isGridView
                          ? _buildGrid(context, state.filtered)
                          : _buildList(context, state.filtered);
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header grande al estilo iOS ─────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Danzas',
            style: GoogleFonts.lato(
              fontSize: 34, fontWeight: FontWeight.w800,
              color: _Light.label, letterSpacing: -0.5,
            ),
          ),
          Text(
            'del Cusco',
            style: GoogleFonts.lato(
              fontSize: 34, fontWeight: FontWeight.w800,
              color: _Light.gold, letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Botones de acción al estilo Files ────────────────────────────────────
  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Column(
        children: [
          _ActionButton(
            icon: Icons.map_outlined,
            label: 'Explorar en el Mapa',
            iconColor: _Light.blue,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const MapScreen())),
          ),
          const SizedBox(height: 10),
          _ActionButton(
            icon: Icons.camera_alt_outlined,
            label: 'Escáner AR — Detectar danzas',
            iconColor: _Light.orange,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ArWorldScreen())),
          ),
        ],
      ),
    );
  }

  // ── Barra de herramientas ────────────────────────────────────────────────
  Widget _buildToolbar() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
          child: Row(
            children: [
              if (_showSearch) ...[
                Expanded(
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: _Light.surface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      style: GoogleFonts.lato(
                          fontSize: 14, color: _Light.label),
                      onChanged: (v) =>
                          context.read<DanceBloc>().add(SearchDances(v)),
                      decoration: InputDecoration(
                        hintText: 'Buscar danza...',
                        hintStyle: GoogleFonts.lato(
                            color: _Light.label3, fontSize: 14),
                        prefixIcon: const Icon(Icons.search,
                            size: 18, color: _Light.label3),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.cancel,
                                    size: 16, color: _Light.label3),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  context
                                      .read<DanceBloc>()
                                      .add(const SearchDances(''));
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 9),
                        isDense: true,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _showSearch = false);
                    _searchCtrl.clear();
                    context.read<DanceBloc>().add(const SearchDances(''));
                  },
                  child: Text('Cancelar',
                      style: GoogleFonts.lato(
                          color: _Light.blue, fontSize: 15)),
                ),
              ] else ...[
                const Spacer(),
                _ToolbarIcon(
                  icon: Icons.search,
                  onTap: () => setState(() => _showSearch = true),
                ),
                const SizedBox(width: 4),
                _ToolbarIcon(
                  icon: _isGridView ? Icons.view_list : Icons.grid_view,
                  onTap: () => setState(() => _isGridView = !_isGridView),
                ),
                const SizedBox(width: 4),
                _ToolbarIcon(icon: Icons.more_horiz, onTap: () {}),
              ],
            ],
          ),
        ),
        Divider(height: 1, color: _Light.separator),
      ],
    );
  }

  // ── Grid (estilo documento iOS) ──────────────────────────────────────────
  Widget _buildGrid(BuildContext context, List<DanceEntity> dances) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.8,
      ),
      itemCount: dances.length,
      itemBuilder: (_, i) => _DanceDocCard(
        danza: dances[i],
        onTap: () => Navigator.push(context,
            MaterialPageRoute(
                builder: (_) => DanceDetailScreen(danza: dances[i]))),
      ),
    );
  }

  // ── Lista estilo iOS ─────────────────────────────────────────────────────
  Widget _buildList(BuildContext context, List<DanceEntity> dances) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: dances.length,
      separatorBuilder: (_, __) => Divider(
          height: 1, indent: 80, endIndent: 0, color: _Light.separator),
      itemBuilder: (_, i) => _DanceListRow(
        danza: dances[i],
        onTap: () => Navigator.push(context,
            MaterialPageRoute(
                builder: (_) => DanceDetailScreen(danza: dances[i]))),
        onArTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ArScreen(danza: dances[i]))),
      ),
    );
  }

  Widget _buildEmpty() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 60, color: _Light.label3),
            const SizedBox(height: 12),
            Text('Sin resultados',
                style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _Light.label2)),
            const SizedBox(height: 4),
            Text('Intenta con otro término',
                style: GoogleFonts.lato(fontSize: 13, color: _Light.label3)),
          ],
        ),
      );
}

// ── Botón de acción (estilo Files iOS) ───────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _Light.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8, offset: const Offset(0, 2),
            ),
          ],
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
            Text(
              label,
              style: GoogleFonts.lato(
                  fontSize: 16, color: _Light.label,
                  fontWeight: FontWeight.w500),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: _Light.label3, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Ícono de toolbar ──────────────────────────────────────────────────────────
class _ToolbarIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ToolbarIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            color: _Light.surface2,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: _Light.label2),
        ),
      );
}

// ── Chips de categoría ────────────────────────────────────────────────────────
class _CategoryChips extends StatelessWidget {
  final List<String> categories;
  final String? selected;
  final ValueChanged<String?> onSelect;

  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          _Chip(
            label: 'Todas',
            selected: selected == null,
            color: _Light.teal,
            onTap: () => onSelect(null),
          ),
          ...categories.map((c) => _Chip(
                label: c,
                selected: selected == c,
                color: _Light.forCategory(c),
                onTap: () => onSelect(selected == c ? null : c),
              )),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _Chip(
      {required this.label,
      required this.selected,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color : _Light.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? color : _Light.separator, width: 1),
          boxShadow: selected
              ? [BoxShadow(color: color.withValues(alpha: 0.2), blurRadius: 6)]
              : [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 2)
                ],
        ),
        child: Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 13,
            color: selected ? Colors.white : _Light.label2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// ── Tarjeta del catálogo: la foto ocupa toda la tarjeta ───────────────────────
class _DanceDocCard extends StatelessWidget {
  final DanceEntity danza;
  final VoidCallback onTap;
  const _DanceDocCard({required this.danza, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final catColor = _Light.forCategory(danza.categoria);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.18),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              DanceImage(
                path:
                    danza.imageUrls.isNotEmpty ? danza.imageUrls.first : '',
                fit: BoxFit.cover,
                decodeWidth: 600,
                errorBuilder: (_) => Container(
                  color: catColor.withValues(alpha: 0.15),
                  child: Center(
                    child: Icon(Icons.festival, color: catColor, size: 40),
                  ),
                ),
              ),
              // Degradado índigo para que el texto se lea sobre cualquier foto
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
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        danza.distrito,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.lato(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.75)),
                      ),
                    ],
                  ),
                ),
              ),
              // Categoría
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: catColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    danza.categoria,
                    style: GoogleFonts.lato(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Fila de lista iOS ─────────────────────────────────────────────────────────
class _DanceListRow extends StatelessWidget {
  final DanceEntity danza;
  final VoidCallback onTap;
  final VoidCallback onArTap;
  const _DanceListRow(
      {required this.danza, required this.onTap, required this.onArTap});

  @override
  Widget build(BuildContext context) {
    final catColor = _Light.forCategory(danza.categoria);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: _Light.surface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            // thumbnail cuadrado
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4, offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: DanceImage(
                  path: danza.imageUrls.isNotEmpty
                      ? danza.imageUrls.first
                      : '',
                  fit: BoxFit.cover,
                  decodeWidth: 200,
                  errorBuilder: (_) => Container(
                    color: catColor.withValues(alpha: 0.1),
                    child: Icon(Icons.festival, color: catColor, size: 28),
                  ),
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
                      Container(
                        width: 9, height: 9,
                        decoration: BoxDecoration(
                          color: catColor, shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        danza.categoria,
                        style: GoogleFonts.lato(
                            fontSize: 12,
                            color: catColor,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    danza.name,
                    style: GoogleFonts.lato(
                      fontSize: 15, fontWeight: FontWeight.w600,
                      color: _Light.label,
                    ),
                  ),
                  Text(
                    '${danza.distrito} · ${danza.locationName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lato(
                        fontSize: 12, color: _Light.label3),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onArTap,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _Light.teal.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.view_in_ar,
                    size: 18, color: _Light.teal),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
