import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            backgroundColor: AppColors.surface,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.teal),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.teal.withValues(alpha: 0.08),
                          AppColors.gold.withValues(alpha: 0.06),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72, height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            boxShadow: AppColors.cardShadow,
                            border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.4),
                                width: 2),
                          ),
                          child: const Icon(Icons.festival,
                              size: 36, color: AppColors.gold),
                        ),
                        const SizedBox(height: 12),
                        Text('Créditos',
                            style: GoogleFonts.lato(
                                fontSize: 22, fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(height: 1, color: AppColors.separator),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CreditCard(
                    icon: Icons.school,
                    title: 'Proyecto de Tesis',
                    iconColor: AppColors.teal,
                    rows: const [
                      _Row('Título',
                          'Implementación de un Aplicativo Móvil con Realidad Aumentada y Geolocalización para la Visualización de Danzas Folclóricas Tradicionales de la Región Cusco'),
                      _Row('Año', '2026'),
                      _Row('Nivel', 'Tesis de Pregrado'),
                      _Row('Modalidad', 'Trabajo de Investigación'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CreditCard(
                    icon: Icons.people,
                    title: 'Autores',
                    iconColor: AppColors.blue,
                    rows: const [
                      _Row('Tesista 1',
                          'Br. Pacco Quispe, Deivi\nCódigo: 113564\n113564@unsaac.edu.pe'),
                      _Row('Tesista 2',
                          'Br. Yunguri Chaiña, Oscar Armando\nCódigo: 113570\n113570@unsaac.edu.pe'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CreditCard(
                    icon: Icons.supervisor_account,
                    title: 'Asesor de Tesis',
                    iconColor: AppColors.purple,
                    rows: const [
                      _Row('Asesor',
                          'Dr. Villafuerte Serna, Rony'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CreditCard(
                    icon: Icons.account_balance,
                    title: 'Institución',
                    iconColor: AppColors.orange,
                    rows: const [
                      _Row('Universidad',
                          'Universidad Nacional de San Antonio Abad del Cusco (UNSAAC)'),
                      _Row('Facultad',
                          'Ingeniería Electrica, Electrónica, Informática y Mecanica'),
                      _Row('Escuela Profesional',
                          'Ingeniería Informática y de Sistemas'),
                      _Row('Ciudad', 'Cusco, Perú'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CreditCard(
                    icon: Icons.build,
                    title: 'Stack Tecnológico',
                    iconColor: AppColors.green,
                    rows: const [
                      _Row('Framework', 'Flutter 3.x (Dart)'),
                      _Row('Arquitectura', 'Clean Architecture + BLoC'),
                      _Row('AR Engine', 'ARCore / model_viewer_plus'),
                      _Row('Mapas', 'OpenStreetMap + flutter_map'),
                      _Row('Geolocalización', 'Geolocator'),
                      _Row('Plataforma', 'Android 8.0+ (API 26+)'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CreditCard(
                    icon: Icons.library_books,
                    title: 'Fuentes de Información',
                    iconColor: AppColors.red,
                    rows: const [
                      _Row('Patrimonio',
                          'Ministerio de Cultura del Perú'),
                      _Row('Regional',
                          'Dirección Desconcentrada de Cultura Cusco'),
                      _Row('Historia',
                          'Centro Bartolomé de las Casas, Cusco'),
                      _Row('Noticias',
                          'Agencia Andina — andina.pe'),
                      _Row('Turismo',
                          'iPeru — iperu.org'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // aviso patrimonial
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline,
                            color: AppColors.gold, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Las danzas folclóricas del Cusco son Patrimonio Cultural Inmaterial de la Nación. Esta aplicación busca preservar y difundir estas expresiones culturales mediante tecnología de Realidad Aumentada.',
                            style: GoogleFonts.lato(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.55),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  Center(
                    child: Column(
                      children: [
                        Text('© 2026 UNSAAC',
                            style: GoogleFonts.lato(
                                fontSize: 13,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('Cusco — Perú',
                            style: GoogleFonts.lato(
                                fontSize: 12, color: AppColors.textMuted)),
                        const SizedBox(height: 6),
                        Text(
                          'Las danzas folclóricas son Patrimonio Cultural\nInmaterial de la Nación del Perú.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lato(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreditCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;
  final List<_Row> rows;

  const _CreditCard({
    required this.icon,
    required this.title,
    required this.iconColor,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: iconColor, size: 16),
                ),
                const SizedBox(width: 10),
                Text(title,
                    style: GoogleFonts.lato(
                        fontSize: 15, fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: rows),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 105,
              child: Text(label,
                  style: GoogleFonts.lato(
                      fontSize: 12, color: AppColors.textMuted,
                      fontWeight: FontWeight.w600)),
            ),
            Expanded(
              child: Text(value,
                  style: GoogleFonts.lato(
                      fontSize: 13, color: AppColors.textSecondary)),
            ),
          ],
        ),
      );
}
