import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';

/// Sección expandible estilo iOS (reemplaza el estilo Cyberpunk anterior)
class CyberInfoSection extends StatefulWidget {
  final IconData icon;
  final String title;
  final String content;
  final Color accentColor;

  const CyberInfoSection({
    super.key,
    required this.icon,
    required this.title,
    required this.content,
    this.accentColor = AppColors.teal,
  });

  @override
  State<CyberInfoSection> createState() => _CyberInfoSectionState();
}

class _CyberInfoSectionState extends State<CyberInfoSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(widget.icon,
                        color: widget.accentColor, size: 16),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(widget.title,
                        style: GoogleFonts.lato(
                            fontSize: 15, fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.textMuted, size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Text(widget.content,
                  style: GoogleFonts.lato(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.65)),
            ),
          ],
        ],
      ),
    );
  }
}
