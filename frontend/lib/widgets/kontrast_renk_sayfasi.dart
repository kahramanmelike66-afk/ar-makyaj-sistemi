import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../services/contrast_color_analyzer.dart';
import '../services/skin_tone_analyzer.dart';
import '../theme/app_theme.dart';

/// CIE L*C*h° renk çemberiyle **Ana Kontrast Rengini (180°)**,
/// **Split-Kontrast Vurgu Renklerini (±150°)** ve **Ten–Göz–Kaş Yüz Kontrast
/// Seviyesini (`ΔL*`: Düşük / Orta / Yüksek)** gösteren alt sayfa.
class KontrastRenkSayfasi extends StatefulWidget {
  final MakeupState state;
  final ValueChanged<MakeupState> onApplyContrastMakeup;
  final void Function(MakeupCategory category, Color color) onApplySingleColor;
  final void Function(MakeupCategory category, Color color, String shadeName)?
      onOpenStoreMatch;
  final void Function(String label, SkinToneResult result)? onSelectDemoTone;

  const KontrastRenkSayfasi({
    super.key,
    required this.state,
    required this.onApplyContrastMakeup,
    required this.onApplySingleColor,
    this.onOpenStoreMatch,
    this.onSelectDemoTone,
  });

  @override
  State<KontrastRenkSayfasi> createState() => _KontrastRenkSayfasiState();
}

class _KontrastRenkSayfasiState extends State<KontrastRenkSayfasi> {
  late String _aktifEtiket;
  SkinToneResult? _aktifSonuc;

  static const List<String> _ornekTonlar = [
    'Açık Ten · Soğuk Alt Ton',
    'Buğday Ten · Sıcak Alt Ton',
    'Buğday Ten · Zeytin Alt Ton',
    'Esmer Ten · Sıcak Alt Ton',
  ];

  @override
  void initState() {
    super.initState();
    _aktifEtiket = widget.state.skinToneLabel;
    _aktifSonuc = widget.state.skinAnalysis;
  }

  void _copyHex(String hex, String label) {
    Clipboard.setData(ClipboardData(text: hex));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label kopyalandı: $hex'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final skin = _aktifSonuc ?? SkinToneAnalyzer.sampleForLabel(_aktifEtiket);
    final report = skin.effectiveContrastReport;
    final primary = report.primaryContrast;

    final levelColor = switch (report.level) {
      FacialContrastLevel.low => const Color(0xFFD9C3A3),
      FacialContrastLevel.medium => Colors.amberAccent,
      FacialContrastLevel.high => AppTheme.roseAccent,
    };

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: AppTheme.borderSubtle),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),

                // Başlık
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.roseGold.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.roseGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Icon(
                        Icons.contrast_rounded,
                        color: AppTheme.roseGold,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kontrast Rengim & Yüz Kontrastı',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$_aktifEtiket · Ten ${report.skinHueDeg.round()}° L*C*h°',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.roseGold,
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Ana Kontrast Rengi Hero Kartı (180°)
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        primary.color.withValues(alpha: 0.28),
                        AppTheme.surfaceElevated,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.roseGold.withValues(alpha: 0.42),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: primary.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.color.withValues(alpha: 0.50),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ANA KONTRAST RENGİN · Δh = 180°',
                                  style: TextStyle(
                                    color: AppTheme.roseGold,
                                    fontSize: 10.2,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  primary.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    GestureDetector(
                                      onTap: () => _copyHex(
                                        primary.hexCode,
                                        primary.name,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.35),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Colors.white24,
                                          ),
                                        ),
                                        child: Text(
                                          '${primary.hexCode} · Kopyala',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (widget.onOpenStoreMatch != null)
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.of(context).pop();
                                          widget.onOpenStoreMatch!(
                                            MakeupCategory.eyeshadow,
                                            primary.color,
                                            'Kontrast: ${primary.name}',
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.roseGold
                                                .withValues(alpha: 0.24),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Text(
                                            'Mağazada Bul',
                                            style: TextStyle(
                                              color: AppTheme.roseGold,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        primary.usageTip,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.8,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Split-Kontrast Vurgu Renkleri (±150°)
                Row(
                  children: report.splitContrasts.map((accent) {
                    final isLast = accent == report.splitContrasts.last;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: isLast ? 0 : 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            widget.onApplySingleColor(
                              MakeupCategory.eyeshadow,
                              accent.color,
                            );
                            Navigator.of(context).pop();
                          },
                          onLongPress: () =>
                              _copyHex(accent.hexCode, accent.name),
                          child: Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: accent.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white70,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        accent.role,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.roseGold,
                                          fontSize: 9.2,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        accent.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.2,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${accent.hexCode} · Far Dene',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 9.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),

                const SizedBox(height: 12),

                // Yüz Kontrast Seviyesi Kartı (Düşük / Orta / Yüksek)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: levelColor.withValues(alpha: 0.40),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Yüz Kontrastın: ${report.level.title}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: levelColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'ΔL* ${report.deltaL.toStringAsFixed(1)}',
                              style: TextStyle(
                                color: levelColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (report.contrastScore / 100.0).clamp(0.1, 1.0),
                          minHeight: 8,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation<Color>(levelColor),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Ten ↔ Göz ↔ Kaş/Saç renk üçlüsü
                      Row(
                        children: [
                          _OzellikNoktasi(
                            label: 'Ten',
                            color: report.skinColor,
                          ),
                          const SizedBox(width: 10),
                          _OzellikNoktasi(
                            label: 'Göz',
                            color: report.eyeColor,
                          ),
                          const SizedBox(width: 10),
                          _OzellikNoktasi(
                            label: 'Kaş / Saç',
                            color: report.hairBrowColor,
                          ),
                          const Spacer(),
                          Text(
                            report.hasLiveFeatureSample
                                ? 'Canlı Ölçüm'
                                : 'Tahmini Profil',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        report.level.intensityRecommendation,
                        style: TextStyle(
                          color: levelColor,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        report.level.makeupRule,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.6,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Kontrast seviyesine göre 5'li makyaj önerisi
                const Text(
                  'Kontrastına Özel Makyaj Tonları (Dokun & Dene)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _KontrastUrunKarti(
                        kategori: 'Ruj',
                        secenek: report.recommendedLip,
                        onTap: () {
                          widget.onApplySingleColor(
                            MakeupCategory.lip,
                            report.recommendedLip.color,
                          );
                          Navigator.of(context).pop();
                        },
                      ),
                      _KontrastUrunKarti(
                        kategori: 'Dudak Kal.',
                        secenek: report.recommendedLipLiner,
                        onTap: () {
                          widget.onApplySingleColor(
                            MakeupCategory.lipLiner,
                            report.recommendedLipLiner.color,
                          );
                          Navigator.of(context).pop();
                        },
                      ),
                      _KontrastUrunKarti(
                        kategori: 'Göz Farı',
                        secenek: report.recommendedEyeshadow,
                        onTap: () {
                          widget.onApplySingleColor(
                            MakeupCategory.eyeshadow,
                            report.recommendedEyeshadow.color,
                          );
                          Navigator.of(context).pop();
                        },
                      ),
                      _KontrastUrunKarti(
                        kategori: 'Allık',
                        secenek: report.recommendedBlush,
                        onTap: () {
                          widget.onApplySingleColor(
                            MakeupCategory.blush,
                            report.recommendedBlush.color,
                          );
                          Navigator.of(context).pop();
                        },
                      ),
                      _KontrastUrunKarti(
                        kategori: 'Kontür',
                        secenek: report.recommendedContour,
                        onTap: () {
                          widget.onApplySingleColor(
                            MakeupCategory.contour,
                            report.recommendedContour.color,
                          );
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                FilledButton.icon(
                  onPressed: () {
                    final nextState = report.buildRecommendedMakeupState(
                      skinToneLabel: _aktifEtiket,
                      skinAnalysis: _aktifSonuc ?? skin,
                    );
                    widget.onApplyContrastMakeup(nextState);
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Kontrast Makyajını Yüzümde Dene'),
                ),

                const SizedBox(height: 14),

                const Text(
                  'Farklı Cilt Profillerinde Kontrastı İncele',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 11.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: _ornekTonlar.map((ton) {
                    final selected = _aktifEtiket == ton;
                    return ChoiceChip(
                      label: Text(
                        ton,
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: selected,
                      selectedColor: AppTheme.roseAccent,
                      backgroundColor: AppTheme.surfaceElevated,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        final sample = SkinToneAnalyzer.sampleForLabel(ton);
                        setState(() {
                          _aktifEtiket = ton;
                          _aktifSonuc = sample;
                        });
                        widget.onSelectDemoTone?.call(ton, sample);
                      },
                    );
                  }).toList(growable: false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OzellikNoktasi extends StatelessWidget {
  final String label;
  final Color color;

  const _OzellikNoktasi({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white60, width: 1.2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _KontrastUrunKarti extends StatelessWidget {
  final String kategori;
  final MakeupColorOption secenek;
  final VoidCallback onTap;

  const _KontrastUrunKarti({
    required this.kategori,
    required this.secenek,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            width: 92,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: secenek.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54, width: 1.3),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  kategori,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.roseGold,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  secenek.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
