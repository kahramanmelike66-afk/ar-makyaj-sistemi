import 'package:material_ui/material_ui.dart';
import '../models/makeup_palette.dart';
import '../theme/app_theme.dart';

/// Gerçek kozmetik kataloglarındaki gibi ışıltılı/saten/mat yüzey derinliğine,
/// ton koduna ve alt ton/bitiş etiketine sahip renk paleti kutusu.
class KozmetikRenkKarti extends StatelessWidget {
  final MakeupColorOption? option;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final bool lightBackground;

  const KozmetikRenkKarti({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
    this.compact = true,
    this.lightBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = compact ? 68.0 : 82.0;
    final swatchSize = compact ? 44.0 : 54.0;

    if (option == null) {
      return GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: swatchSize,
                height: swatchSize,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppTheme.roseGold : Colors.white30,
                    width: selected ? 2.4 : 1.2,
                  ),
                ),
                child: const Icon(
                  Icons.block_rounded,
                  color: Colors.white70,
                  size: 20,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Kapalı',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              const Text(
                'Doğal',
                maxLines: 1,
                style: TextStyle(color: Colors.white38, fontSize: 9.5),
              ),
            ],
          ),
        ),
      );
    }

    final opt = option!;
    final isLightColor = opt.color.computeLuminance() > 0.55;
    final codeColor = isLightColor ? Colors.black87 : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Lüks kozmetik kompaktı gibi çift halkalı şampanya altın çerçeve
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: swatchSize + 4,
              height: swatchSize + 4,
              padding: EdgeInsets.all(selected ? 2.6 : 1.3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: selected
                    ? AppTheme.goldGradient
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.roseGold.withValues(alpha: 0.38),
                          Colors.white.withValues(alpha: 0.12),
                        ],
                      ),
                boxShadow: [
                  BoxShadow(
                    color: selected
                        ? AppTheme.roseGold.withValues(alpha: 0.45)
                        : Colors.black.withValues(alpha: 0.48),
                    blurRadius: selected ? 12 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _buildCosmeticGradient(opt.color, opt.finish),
                  border: Border.all(
                    color: AppTheme.background.withValues(alpha: 0.65),
                    width: selected ? 1.5 : 0.8,
                  ),
                ),
                child: Stack(
                  children: [
                    // Üst sol kozmetik ışık yansıması (gerçek krem/ruj/far dokusu)
                    if (opt.finish != MakeupFinish.matte)
                      Positioned(
                        left: swatchSize * 0.16,
                        top: swatchSize * 0.13,
                        child: Container(
                          width: swatchSize * 0.34,
                          height: swatchSize * 0.15,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: opt.finish == MakeupFinish.luminous
                                  ? 0.44
                                  : 0.24,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    // Katalog ton kodu (01, 02, 101...)
                    Center(
                      child: Text(
                        opt.code,
                        style: TextStyle(
                          color: codeColor.withValues(alpha: 0.92),
                          fontSize: compact ? 10.2 : 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              opt.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: lightBackground
                    ? (selected ? AppTheme.espressoInk : AppTheme.espressoInk.withValues(alpha: 0.85))
                    : (selected ? AppTheme.champagneLight : Colors.white70),
                fontSize: 10.4,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            Text(
              opt.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: lightBackground
                    ? AppTheme.taupeMuted
                    : (selected ? AppTheme.roseGold : Colors.white38),
                fontSize: 9.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mat, saten ve ışıltılı bitişlere göre gerçek kozmetik yüzey degradeleri üretir.
  RadialGradient _buildCosmeticGradient(Color base, MakeupFinish finish) {
    final hsl = HSLColor.fromColor(base);
    final lighter = hsl
        .withLightness((hsl.lightness + (finish == MakeupFinish.luminous ? 0.16 : 0.08)).clamp(0.0, 1.0))
        .toColor();
    final darker = hsl
        .withLightness((hsl.lightness - (finish == MakeupFinish.matte ? 0.08 : 0.13)).clamp(0.0, 1.0))
        .toColor();

    return RadialGradient(
      center: const Alignment(-0.32, -0.35),
      radius: 0.95,
      colors: [lighter, base, darker],
      stops: const [0.0, 0.58, 1.0],
    );
  }
}
