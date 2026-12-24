import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Canlı kamera üzerinde sol tarafı orijinal (Öncesi), sağ tarafı makyajlı
/// (Sonrası) olarak ayıran parmakla kaydırılabilir ayna çizgisi.
class BolunmusKarsilastirmaCizgisi extends StatelessWidget {
  final double position; // 0.1 - 0.9
  final ValueChanged<double> onPositionChanged;

  const BolunmusKarsilastirmaCizgisi({
    super.key,
    required this.position,
    required this.onPositionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final dividerX = width * position;
        final handleY = height * 0.44;

        void updateFromLocalX(double dx) {
          if (width <= 0) return;
          onPositionChanged((dx / width).clamp(0.1, 0.9));
        }

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (details) =>
              updateFromLocalX(details.localPosition.dx),
          onTapDown: (details) => updateFromLocalX(details.localPosition.dx),
          child: Stack(
            children: [
              // Dikey ayna çizgisi
              Positioned(
                left: dividerX - 1,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 2,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.15),
                        AppTheme.roseGold,
                        Colors.white,
                        AppTheme.roseGold,
                        Colors.white.withValues(alpha: 0.15),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ),

              // Sol / Sağ etiketler
              Positioned(
                left: (dividerX - 78).clamp(12.0, width - 160.0),
                top: handleY - 46,
                child: const _AynaEtiketi(text: 'Öncesi'),
              ),
              Positioned(
                left: (dividerX + 14).clamp(12.0, width - 86.0),
                top: handleY - 46,
                child: const _AynaEtiketi(text: 'Sonrası', highlighted: true),
              ),

              // Ortadaki kaydırma tutamacı
              Positioned(
                left: dividerX - 20,
                top: handleY - 20,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppTheme.roseAccent, AppTheme.roseGold],
                    ),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.roseAccent.withValues(alpha: 0.55),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.compare_arrows_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AynaEtiketi extends StatelessWidget {
  final String text;
  final bool highlighted;

  const _AynaEtiketi({required this.text, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted
            ? AppTheme.roseAccent.withValues(alpha: 0.85)
            : Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
