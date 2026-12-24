import 'package:material_ui/material_ui.dart';
import '../models/makeup_state.dart';
import '../services/face_shape_analyzer.dart';
import '../theme/app_theme.dart';

/// Canlı yüz ovalinden hesaplanan Yüz Şekli Analizi ve kişiye özel makyaj
/// uygulama rehberini sunan alt sayfa (BottomSheet).
class YuzSekliRehberSayfasi extends StatefulWidget {
  final MakeupState state;
  final ValueChanged<FaceShapeResult> onSelectFaceShape;
  final VoidCallback onTryBlushNow;

  const YuzSekliRehberSayfasi({
    super.key,
    required this.state,
    required this.onSelectFaceShape,
    required this.onTryBlushNow,
  });

  @override
  State<YuzSekliRehberSayfasi> createState() => _YuzSekliRehberSayfasiState();
}

class _YuzSekliRehberSayfasiState extends State<YuzSekliRehberSayfasi> {
  late FaceShapeResult _activeResult;
  late bool _isLive;

  @override
  void initState() {
    super.initState();
    _isLive = widget.state.faceShapeResult != null;
    _activeResult = widget.state.faceShapeResult ??
        FaceShapeAnalyzer.sampleForType(FaceShapeType.oval);
  }

  void _selectDemo(FaceShapeType type) {
    final sample = FaceShapeAnalyzer.sampleForType(type);
    setState(() {
      _activeResult = sample;
      _isLive = false;
    });
    widget.onSelectFaceShape(sample);
  }

  @override
  Widget build(BuildContext context) {
    final result = _activeResult;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppTheme.roseGold.withValues(alpha: 0.35)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.face_retouching_natural,
                    color: AppTheme.roseGold,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Yüz Şekli Analizi & Rehber',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Ana yüz şekli sonuç kartı
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.roseAccent.withValues(alpha: 0.22),
                            AppTheme.surfaceElevated,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.roseGold.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppTheme.roseAccent.withValues(alpha: 0.25),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppTheme.roseGold,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  result.shape.icon,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          result.shape.title,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.greenAccent
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '%${result.confidencePercent}',
                                            style: const TextStyle(
                                              color: Colors.greenAccent,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _isLive
                                          ? 'Canlı ML Kit yüz konturu ölçümü'
                                          : 'Örnek profil seçili (kamerada yüz görünce güncellenir)',
                                      style: const TextStyle(
                                        color: AppTheme.roseGold,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            result.summary,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _OranKutusu(
                                label: 'Boy / En',
                                value: result.heightToWidthRatio.toStringAsFixed(2),
                              ),
                              const SizedBox(width: 8),
                              _OranKutusu(
                                label: 'Alın / Çene',
                                value: result.foreheadToJawRatio.toStringAsFixed(2),
                              ),
                              const SizedBox(width: 8),
                              _OranKutusu(
                                label: 'Elmacık / Çene',
                                value: result.cheekToJawRatio.toStringAsFixed(2),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // AR Allık otomatik adaptasyon bilgisi
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.greenAccent.withValues(alpha: 0.30),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.auto_fix_high_rounded,
                            color: Colors.greenAccent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'AR Allık Konumu Otomatik Uyarlandı',
                                  style: TextStyle(
                                    color: Colors.greenAccent,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  result.blushProfile.techniqueLabel,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Yüz Şeklinize Özel Makyaj Rehberi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),

                    _IpucuKarti(
                      icon: Icons.blur_on_rounded,
                      title: 'Allık Yerleşimi',
                      body: result.blushTip,
                    ),
                    const SizedBox(height: 8),
                    _IpucuKarti(
                      icon: Icons.auto_fix_normal_rounded,
                      title: 'Kaş Formu',
                      body: result.browTip,
                    ),
                    const SizedBox(height: 8),
                    _IpucuKarti(
                      icon: Icons.visibility_outlined,
                      title: 'Göz Farı Tekniği',
                      body: result.eyeTip,
                    ),
                    const SizedBox(height: 8),
                    _IpucuKarti(
                      icon: Icons.spa_outlined,
                      title: 'Dudak Vurgusu',
                      body: result.lipTip,
                    ),

                    const SizedBox(height: 16),

                    FilledButton.icon(
                      onPressed: () {
                        widget.onSelectFaceShape(result);
                        widget.onTryBlushNow();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.camera_front_rounded),
                      label: Text('${result.shape.title} Allık Konumunu Kamerada Dene'),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Diğer Yüz Şekillerini İncele (Demo)',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: FaceShapeType.values.map((type) {
                        final selected = result.shape == type;
                        return ChoiceChip(
                          label: Text(type.title),
                          selected: selected,
                          selectedColor: AppTheme.roseAccent,
                          backgroundColor: AppTheme.surfaceElevated,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => _selectDemo(type),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OranKutusu extends StatelessWidget {
  final String label;
  final String value;

  const _OranKutusu({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppTheme.background.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white60, fontSize: 10.5),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IpucuKarti extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _IpucuKarti({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.roseGold, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.2,
                    height: 1.4,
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
