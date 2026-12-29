import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../theme/app_theme.dart';
import '../widgets/kozmetik_renk_swatches.dart';

/// Old Money (kaşmir krem & espresso) estetiğinde kozmetik katalog ekranı.
class KatalogEkrani extends StatefulWidget {
  final Set<String> favoriStilIdleri;
  final ValueChanged<String> onToggleFavori;
  final ValueChanged<MakeupState> onKameradaDene;

  const KatalogEkrani({
    super.key,
    required this.favoriStilIdleri,
    required this.onToggleFavori,
    required this.onKameradaDene,
  });

  @override
  State<KatalogEkrani> createState() => _KatalogEkraniState();
}

class _KatalogEkraniState extends State<KatalogEkrani> {
  bool _sadeceFavoriler = false;
  late Set<String> _yerelFavoriler;

  @override
  void initState() {
    super.initState();
    _yerelFavoriler = Set<String>.from(widget.favoriStilIdleri);
  }

  void _favoriDegistir(String id) {
    setState(() {
      if (_yerelFavoriler.contains(id)) {
        _yerelFavoriler.remove(id);
      } else {
        _yerelFavoriler.add(id);
      }
    });
    widget.onToggleFavori(id);
  }

  @override
  Widget build(BuildContext context) {
    final gosterilenStiller = _sadeceFavoriler
        ? MakeupCatalog.presets
            .where((p) => _yerelFavoriler.contains(p.id))
            .toList()
        : MakeupCatalog.presets;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.creamBg,
        appBar: AppBar(
          title: const Text(
            'Kozmetik Kataloğu',
            style: TextStyle(fontFamily: 'serif'),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: AppTheme.oldMoneyBackdrop),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
            children: [
              // Tümü / Favorilerim filtresi
              Row(
                children: [
                  ChoiceChip(
                    label: Text(
                      'Tüm Stiller',
                      style: TextStyle(
                        color: !_sadeceFavoriler
                            ? AppTheme.ivoryText
                            : AppTheme.espressoInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: !_sadeceFavoriler,
                    backgroundColor: AppTheme.creamSurface,
                    selectedColor: AppTheme.heritageEspresso,
                    side: const BorderSide(color: AppTheme.creamBorder),
                    onSelected: (_) => setState(() => _sadeceFavoriler = false),
                  ),
                  const SizedBox(width: 10),
                  ChoiceChip(
                    avatar: Icon(
                      Icons.favorite_rounded,
                      size: 16,
                      color: _sadeceFavoriler
                          ? AppTheme.champagneLight
                          : AppTheme.roseAccent,
                    ),
                    label: Text(
                      'Favorilerim (${_yerelFavoriler.length})',
                      style: TextStyle(
                        color: _sadeceFavoriler
                            ? AppTheme.ivoryText
                            : AppTheme.espressoInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: _sadeceFavoriler,
                    backgroundColor: AppTheme.creamSurface,
                    selectedColor: AppTheme.heritageEspresso,
                    side: const BorderSide(color: AppTheme.creamBorder),
                    onSelected: (_) => setState(() => _sadeceFavoriler = true),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              const Text(
                'Hazır Makyaj Stilleri',
                style: TextStyle(
                  fontFamily: 'serif',
                  color: AppTheme.espressoInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              if (gosterilenStiller.isEmpty)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppTheme.creamSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.creamBorder),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.favorite_border_rounded,
                        color: AppTheme.taupeMuted,
                        size: 34,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Henüz favori stil eklemedin.',
                        style: TextStyle(
                          color: AppTheme.taupeMuted,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...gosterilenStiller.map((preset) {
                  final isFav = _yerelFavoriler.contains(preset.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _StilDetayKarti(
                      preset: preset,
                      isFavori: isFav,
                      onToggleFavori: () => _favoriDegistir(preset.id),
                      onDene: () => widget.onKameradaDene(
                        const MakeupState().applyPreset(preset),
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 16),

              const Text(
                'Kozmetik Ürün Paletleri',
                style: TextStyle(
                  fontFamily: 'serif',
                  color: AppTheme.espressoInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Herhangi bir tona dokunarak canlı AR kamerada doğrudan kendi yüzünde deneyebilirsin.',
                style: TextStyle(color: AppTheme.taupeMuted, fontSize: 12),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Fondöten (${MakeupCatalog.foundationColors.length} Ten Tonu)',
                renkler: MakeupCatalog.foundationColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.foundation,
                    lipColor: null,
                    foundationColor: renk.color,
                    foundationIntensity: 0.42,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Kapatıcı (${MakeupCatalog.concealerColors.length} Göz Altı Tonu)',
                renkler: MakeupCatalog.concealerColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.concealer,
                    lipColor: null,
                    concealerColor: renk.color,
                    concealerIntensity: 0.45,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Kontür / Bronzer (${MakeupCatalog.contourColors.length} Ton)',
                renkler: MakeupCatalog.contourColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.contour,
                    lipColor: null,
                    contourColor: renk.color,
                    contourIntensity: 0.48,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Kaş (${MakeupCatalog.eyebrowColors.length} Doğal Ton)',
                renkler: MakeupCatalog.eyebrowColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.eyebrow,
                    lipColor: null,
                    eyebrowColor: renk.color,
                    eyebrowIntensity: 0.50,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Göz Farı (${MakeupCatalog.eyeshadowColors.length} Ton)',
                renkler: MakeupCatalog.eyeshadowColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.eyeshadow,
                    lipColor: null,
                    eyeshadowColor: renk.color,
                    eyeshadowIntensity: 0.52,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Allık (${MakeupCatalog.blushColors.length} Ton)',
                renkler: MakeupCatalog.blushColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.blush,
                    lipColor: null,
                    blushColor: renk.color,
                    blushIntensity: 0.48,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Dudak Kalemi (${MakeupCatalog.lipLinerColors.length} Ton)',
                renkler: MakeupCatalog.lipLinerColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.lipLiner,
                    lipColor: null,
                    lipLinerColor: renk.color,
                    lipLinerIntensity: 0.58,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _PaletBolumu(
                baslik: 'Ruj (${MakeupCatalog.lipColors.length} Kozmetik Ton)',
                renkler: MakeupCatalog.lipColors,
                onRenkSec: (renk) => widget.onKameradaDene(
                  MakeupState(
                    selectedCategory: MakeupCategory.lip,
                    lipColor: renk.color,
                    lipIntensity: 0.62,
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

class _StilDetayKarti extends StatelessWidget {
  final MakeupPreset preset;
  final bool isFavori;
  final VoidCallback onToggleFavori;
  final VoidCallback onDene;

  const _StilDetayKarti({
    required this.preset,
    required this.isFavori,
    required this.onToggleFavori,
    required this.onDene,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.creamSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.creamBorder),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espressoInk.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset.name,
                      style: const TextStyle(
                        color: AppTheme.espressoInk,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preset.description,
                      style: const TextStyle(
                        color: AppTheme.taupeMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isFavori ? 'Favorilerden çıkar' : 'Favorilere ekle',
                onPressed: onToggleFavori,
                icon: Icon(
                  isFavori
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFavori ? AppTheme.roseAccent : AppTheme.taupeMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (preset.foundationColor != null)
                      _TonEtiketi(ad: 'Ten', color: preset.foundationColor!),
                    _TonEtiketi(ad: 'Ruj', color: preset.lipColor),
                    _TonEtiketi(ad: 'Allık', color: preset.blushColor),
                    _TonEtiketi(ad: 'Far', color: preset.eyeshadowColor),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.heritageEspresso,
                  foregroundColor: AppTheme.ivoryText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                ),
                onPressed: onDene,
                child: const Text('Kamerada Dene'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TonEtiketi extends StatelessWidget {
  final String ad;
  final Color color;

  const _TonEtiketi({required this.ad, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.creamElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.creamBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            ad,
            style: const TextStyle(
              color: AppTheme.espressoInk,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaletBolumu extends StatelessWidget {
  final String baslik;
  final List<MakeupColorOption> renkler;
  final ValueChanged<MakeupColorOption> onRenkSec;

  const _PaletBolumu({
    required this.baslik,
    required this.renkler,
    required this.onRenkSec,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          baslik,
          style: const TextStyle(
            color: AppTheme.antiqueBronze,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 98,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: renkler.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final secenek = renkler[index];
              return KozmetikRenkKarti(
                option: secenek,
                selected: false,
                compact: false,
                lightBackground: true,
                onTap: () => onRenkSec(secenek),
              );
            },
          ),
        ),
      ],
    );
  }
}
