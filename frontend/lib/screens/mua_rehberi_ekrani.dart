import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/mua_technique_guide.dart';
import '../theme/app_theme.dart';

/// Ana sayfadan açılan, Old Money (kaşmir krem & espresso) estetiğinde
/// tam ekran **MUA Atölyesi & Güzellik Bakım Tiyoları** rehberi.
class MuaRehberiEkrani extends StatefulWidget {
  final ValueChanged<MakeupCategory> onTryCategoryInCamera;

  const MuaRehberiEkrani({
    super.key,
    required this.onTryCategoryInCamera,
  });

  @override
  State<MuaRehberiEkrani> createState() => _MuaRehberiEkraniState();
}

class _MuaRehberiEkraniState extends State<MuaRehberiEkrani> {
  int _activeTab = 0; // 0: Makyaj Teknikleri, 1: Güzellik & Bakım
  MakeupCategory _selectedCategory = MakeupCategory.contour;

  @override
  Widget build(BuildContext context) {
    final guide = MuaGuideCatalog.guideFor(_selectedCategory);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.creamBg,
        appBar: AppBar(
          title: const Text(
            'MUA Atölyesi',
            style: TextStyle(fontFamily: 'serif'),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: AppTheme.oldMoneyBackdrop),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
            children: [
              // Üst editöryel giriş
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.creamSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.creamBorder),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MAKEUP ARTIST REHBERİ',
                      style: TextStyle(
                        color: AppTheme.antiqueBronze,
                        fontSize: 10.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Nereye, nasıl ve hangi sırayla?',
                      style: TextStyle(
                        fontFamily: 'serif',
                        color: AppTheme.espressoInk,
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Kontürden dudak çerçevesine, 5 dakikalık cilt hazırlığından gece temizliğine kadar profesyonel makyaj sanatçısı diliyle tüm teknikler.',
                      style: TextStyle(
                        color: AppTheme.taupeMuted,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Sekmeler
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Makyaj Teknikleri (8)'),
                      selected: _activeTab == 0,
                      backgroundColor: AppTheme.creamSurface,
                      selectedColor: AppTheme.heritageEspresso,
                      side: const BorderSide(color: AppTheme.creamBorder),
                      labelStyle: TextStyle(
                        color: _activeTab == 0
                            ? AppTheme.ivoryText
                            : AppTheme.espressoInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _activeTab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Güzellik & Bakım (6)'),
                      selected: _activeTab == 1,
                      backgroundColor: AppTheme.creamSurface,
                      selectedColor: AppTheme.heritageEspresso,
                      side: const BorderSide(color: AppTheme.creamBorder),
                      labelStyle: TextStyle(
                        color: _activeTab == 1
                            ? AppTheme.ivoryText
                            : AppTheme.espressoInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _activeTab = 1),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              if (_activeTab == 0) ...[
                // 8 kategori seçici
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: MuaGuideCatalog.techniques.map((t) {
                      final selected = t.category == _selectedCategory;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            t.category.icon,
                            size: 15,
                            color: selected
                                ? AppTheme.champagneLight
                                : AppTheme.antiqueBronze,
                          ),
                          label: Text(t.category.label),
                          selected: selected,
                          backgroundColor: AppTheme.creamSurface,
                          selectedColor: AppTheme.heritageEspresso,
                          side: const BorderSide(color: AppTheme.creamBorder),
                          labelStyle: TextStyle(
                            color: selected
                                ? AppTheme.ivoryText
                                : AppTheme.espressoInk,
                            fontSize: 11.8,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedCategory = t.category),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),

                const SizedBox(height: 14),

                // Detay Kartı
                Container(
                  padding: const EdgeInsets.all(18),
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
                      Text(
                        guide.title,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          color: AppTheme.espressoInk,
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        guide.subtitle,
                        style: const TextStyle(
                          color: AppTheme.antiqueBronze,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),

                      _OldMoneyBilgiKutusu(
                        icon: Icons.place_outlined,
                        title: 'Nereye & Nasıl Uygulanır?',
                        body: guide.placementMap,
                        backgroundColor: AppTheme.creamElevated,
                      ),

                      const SizedBox(height: 14),
                      const Text(
                        'Adım Adım MUA Uygulaması',
                        style: TextStyle(
                          fontFamily: 'serif',
                          color: AppTheme.espressoInk,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...List.generate(guide.steps.length, (i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppTheme.heritageEspresso,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: AppTheme.ivoryText,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  guide.steps[i],
                                  style: const TextStyle(
                                    color: AppTheme.espressoInk,
                                    fontSize: 12.6,
                                    height: 1.42,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 6),
                      _OldMoneyBilgiKutusu(
                        icon: Icons.brush_outlined,
                        title: 'Fırça & Araç Önerisi',
                        body: guide.brushAndTool,
                        backgroundColor: AppTheme.creamElevated,
                      ),
                      const SizedBox(height: 10),
                      _OldMoneyBilgiKutusu(
                        icon: Icons.auto_awesome_outlined,
                        title: 'Pro MUA Sırrı',
                        body: guide.proSecret,
                        backgroundColor: const Color(0xFFF3EADC),
                      ),
                      const SizedBox(height: 10),
                      _OldMoneyBilgiKutusu(
                        icon: Icons.warning_amber_rounded,
                        title: 'Yapılan Sık Hata',
                        body: guide.commonMistake,
                        backgroundColor: const Color(0xFFF6ECE8),
                      ),

                      if (guide.faceShapeTips.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const Text(
                          'Yüz Şekline Göre MUA Uyarlaması',
                          style: TextStyle(
                            fontFamily: 'serif',
                            color: AppTheme.espressoInk,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 7),
                        ...guide.faceShapeTips.entries.map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              '• ${e.key.title}: ${e.value}',
                              style: const TextStyle(
                                color: AppTheme.taupeMuted,
                                fontSize: 12,
                                height: 1.38,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.heritageEspresso,
                    foregroundColor: AppTheme.ivoryText,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () =>
                      widget.onTryCategoryInCamera(guide.category),
                  icon: const Icon(Icons.camera_front_rounded),
                  label: Text('${guide.category.label} Katmanını Kamerada Dene'),
                ),
              ] else ...[
                ...MuaGuideCatalog.beautyCareTips.map(
                  (tip) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.creamSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.creamBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              tip.icon,
                              color: AppTheme.antiqueBronze,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tip.title,
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  color: AppTheme.espressoInk,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.creamElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.creamBorder),
                              ),
                              child: Text(
                                tip.timingBadge,
                                style: const TextStyle(
                                  color: AppTheme.antiqueBronze,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '"${tip.muaQuote}"',
                          style: const TextStyle(
                            color: AppTheme.heritageEspresso,
                            fontSize: 12.2,
                            fontStyle: FontStyle.italic,
                            height: 1.4,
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
                                    color: AppTheme.antiqueBronze,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    s,
                                    style: const TextStyle(
                                      color: AppTheme.espressoInk,
                                      fontSize: 12.2,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3EADC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.creamBorder),
                          ),
                          child: Text(
                            'Altın Kural: ${tip.goldenRule}',
                            style: const TextStyle(
                              color: AppTheme.heritageEspresso,
                              fontSize: 11.6,
                              fontWeight: FontWeight.w600,
                              height: 1.38,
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
    );
  }
}

class _OldMoneyBilgiKutusu extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color backgroundColor;

  const _OldMoneyBilgiKutusu({
    required this.icon,
    required this.title,
    required this.body,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.creamBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppTheme.antiqueBronze),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.heritageEspresso,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              color: AppTheme.espressoInk,
              fontSize: 12.2,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
