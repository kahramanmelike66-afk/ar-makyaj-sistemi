import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_state.dart';
import '../models/mua_technique_guide.dart';
import '../theme/app_theme.dart';

/// Kamera üzerinde açılan **MUA Teknikleri & Bakım Rehberi** alt sayfası.
///
/// Aktif 8 makyaj kategorisinin profesyonel Makeup Artist yerleşim haritasını,
/// yüz şekline özel uyarlamalarını ve 6 güzellik/bakım sırrını sunar.
class MuaTeknikSayfasi extends StatefulWidget {
  final MakeupState state;
  final ValueChanged<MakeupCategory> onTryCategoryOnCamera;

  const MuaTeknikSayfasi({
    super.key,
    required this.state,
    required this.onTryCategoryOnCamera,
  });

  @override
  State<MuaTeknikSayfasi> createState() => _MuaTeknikSayfasiState();
}

class _MuaTeknikSayfasiState extends State<MuaTeknikSayfasi> {
  int _activeTab = 0; // 0: Makyaj Teknikleri, 1: Bakım & Hazırlık
  late MakeupCategory _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.state.selectedCategory == MakeupCategory.preset
        ? MakeupCategory.contour
        : widget.state.selectedCategory;
  }

  @override
  Widget build(BuildContext context) {
    final coachNote = MuaGuideCatalog.buildPersonalizedCoachNote(widget.state);
    final guide = MuaGuideCatalog.guideFor(_selectedCategory);
    final activeShape = widget.state.faceShapeResult?.shape;
    final shapeTip =
        activeShape != null ? guide.faceShapeTips[activeShape] : null;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.89,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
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
                        Icons.auto_fix_high_rounded,
                        color: AppTheme.roseGold,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MUA Teknikleri & Bakım Rehberi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Makeup Artist diliyle adım adım yerleşim & bakım sırları',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.roseGold,
                              fontSize: 11.2,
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

                const SizedBox(height: 12),

                // Sana Özel MUA Koçu Notu
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.roseAccent.withValues(alpha: 0.18),
                        AppTheme.surfaceElevated,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.roseGold.withValues(alpha: 0.36),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.record_voice_over_outlined,
                            color: AppTheme.roseGold,
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Sana Özel MUA Koçu',
                            style: TextStyle(
                              color: AppTheme.roseGold,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        coachNote,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Sekme geçişi: Makyaj Teknikleri (8) | Bakım & Hazırlık (6)
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Makyaj Teknikleri (8)'),
                        selected: _activeTab == 0,
                        selectedColor: AppTheme.roseAccent,
                        backgroundColor: AppTheme.surfaceElevated,
                        labelStyle: TextStyle(
                          color: _activeTab == 0 ? Colors.white : Colors.white70,
                          fontSize: 11.8,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _activeTab = 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Bakım & Hazırlık (6)'),
                        selected: _activeTab == 1,
                        selectedColor: AppTheme.roseAccent,
                        backgroundColor: AppTheme.surfaceElevated,
                        labelStyle: TextStyle(
                          color: _activeTab == 1 ? Colors.white : Colors.white70,
                          fontSize: 11.8,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _activeTab = 1),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (_activeTab == 0) ...[
                  // 8 aktif kategori seçicisi
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: MuaGuideCatalog.techniques.map((t) {
                        final selected = t.category == _selectedCategory;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            avatar: Icon(
                              t.category.icon,
                              size: 14,
                              color: selected ? Colors.white : AppTheme.roseGold,
                            ),
                            label: Text(t.category.label),
                            selected: selected,
                            selectedColor: AppTheme.roseAccent,
                            backgroundColor: AppTheme.surfaceElevated,
                            visualDensity: VisualDensity.compact,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : Colors.white70,
                              fontSize: 11.2,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedCategory = t.category),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Seçili teknik detay kartı
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guide.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          guide.subtitle,
                          style: const TextStyle(
                            color: AppTheme.roseGold,
                            fontSize: 11.8,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Yerleşim Haritası
                        _BolumKutusu(
                          icon: Icons.place_outlined,
                          title: 'Nereye & Nasıl Uygulanır?',
                          body: guide.placementMap,
                          accentColor: AppTheme.roseGold,
                        ),

                        // Yüz Şekline Özel Not (varsa)
                        if (shapeTip != null && activeShape != null) ...[
                          const SizedBox(height: 10),
                          _BolumKutusu(
                            icon: activeShape.icon,
                            title: '${activeShape.title} İçin Özel Not',
                            body: shapeTip,
                            accentColor: Colors.greenAccent,
                          ),
                        ],

                        const SizedBox(height: 12),
                        const Text(
                          'Adım Adım Uygulama',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 7),
                        ...List.generate(guide.steps.length, (i) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 21,
                                  height: 21,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppTheme.roseAccent
                                        .withValues(alpha: 0.25),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppTheme.roseGold
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    guide.steps[i],
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      height: 1.38,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 8),
                        _BolumKutusu(
                          icon: Icons.brush_outlined,
                          title: 'Fırça & Araç Önerisi',
                          body: guide.brushAndTool,
                          accentColor: Colors.cyanAccent,
                        ),
                        const SizedBox(height: 9),
                        _BolumKutusu(
                          icon: Icons.auto_awesome_rounded,
                          title: 'Pro MUA Sırrı',
                          body: guide.proSecret,
                          accentColor: AppTheme.roseGold,
                        ),
                        const SizedBox(height: 9),
                        _BolumKutusu(
                          icon: Icons.warning_amber_rounded,
                          title: 'Yapılan Sık Hata',
                          body: guide.commonMistake,
                          accentColor: Colors.amberAccent,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onTryCategoryOnCamera(guide.category);
                    },
                    icon: const Icon(Icons.camera_front_rounded),
                    label: const Text('Bu Katmanı Kamerada Dene'),
                  ),
                ] else ...[
                  ...MuaGuideCatalog.beautyCareTips.map(
                    (tip) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(tip.icon, color: AppTheme.roseGold, size: 19),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tip.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.roseGold.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  tip.timingBadge,
                                  style: const TextStyle(
                                    color: AppTheme.roseGold,
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '"${tip.muaQuote}"',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.8,
                              fontStyle: FontStyle.italic,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...tip.steps.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '•  ',
                                    style: TextStyle(
                                      color: AppTheme.roseGold,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11.8,
                                        height: 1.36,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppTheme.roseGold.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.roseGold.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              'Altın Kural: ${tip.goldenRule}',
                              style: const TextStyle(
                                color: AppTheme.roseGold,
                                fontSize: 11.2,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BolumKutusu extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color accentColor;

  const _BolumKutusu({
    required this.icon,
    required this.title,
    required this.body,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accentColor),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 11.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11.8,
              height: 1.38,
            ),
          ),
        ],
      ),
    );
  }
}
