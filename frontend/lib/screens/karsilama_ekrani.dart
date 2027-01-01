import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../models/saved_look_entry.dart';
import '../models/shopping_list_item.dart';
import '../services/local_storage_service.dart';
import '../theme/app_theme.dart';
import 'alisveris_listesi_ekrani.dart';
import 'ana_ekran.dart';
import 'katalog_ekrani.dart';
import 'lookbook_ekrani.dart';
import 'mua_rehberi_ekrani.dart';

/// Uygulama açıldığında kullanıcıyı karşılayan **Old Money / Quiet Luxury**
/// (kaşmir krem, keten fildişi, derin espresso ve mat bronz) ana giriş ekranı.
class KarsilamaEkrani extends StatefulWidget {
  /// Testlerde gerçek kamera yerine sahte önizleme geçmek için kullanılır.
  final Widget? kameraOnizleme;

  const KarsilamaEkrani({super.key, this.kameraOnizleme});

  @override
  State<KarsilamaEkrani> createState() => _KarsilamaEkraniState();
}

class _KarsilamaEkraniState extends State<KarsilamaEkrani>
    with SingleTickerProviderStateMixin {
  Set<String> get _favoriStilIdleri =>
      LocalStorageService.favoritePresetsNotifier.value;
  late final AnimationController _introController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fadeAnim = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOutCubic,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(_fadeAnim);
    _introController.forward();
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  void _toggleFavori(String presetId) {
    setState(() {
      LocalStorageService.toggleFavoritePreset(presetId);
    });
  }

  void _muaRehberiniAc() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MuaRehberiEkrani(
          onTryCategoryInCamera: (cat) {
            final color = switch (cat) {
              MakeupCategory.foundation =>
                MakeupCatalog.foundationColors[3].color,
              MakeupCategory.concealer => MakeupCatalog.concealerColors[2].color,
              MakeupCategory.contour => MakeupCatalog.contourColors[3].color,
              MakeupCategory.eyebrow => MakeupCatalog.eyebrowColors[2].color,
              MakeupCategory.eyeshadow => MakeupCatalog.eyeshadowColors[1].color,
              MakeupCategory.blush => MakeupCatalog.blushColors[1].color,
              MakeupCategory.lipLiner => MakeupCatalog.lipLinerColors[2].color,
              MakeupCategory.lip => MakeupCatalog.lipColors[0].color,
              MakeupCategory.preset => MakeupCatalog.lipColors[0].color,
            };
            final initial = const MakeupState()
                .copyWith(selectedCategory: cat, showOriginal: false)
                .withCategoryColor(cat, color);
            _kamerayiAc(baslangicDurumu: initial);
          },
        ),
      ),
    );
  }

  void _lookbookAc() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LookbookEkrani(
          controller: globalLookbook,
          onKameradaDene: (durum) => _kamerayiAc(baslangicDurumu: durum),
        ),
      ),
    );
  }

  void _kamerayiAc({
    MakeupState? baslangicDurumu,
    bool ciltAnaliziAc = false,
    bool kombinLokasyonAc = false,
    bool yuzSekliAc = false,
    bool psganTransferAc = false,
    bool aiPipelineAc = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnaEkran(
          kameraOnizleme: widget.kameraOnizleme,
          initialState: baslangicDurumu,
          openSkinAnalysisOnStart: ciltAnaliziAc,
          openStyleContextOnStart: kombinLokasyonAc,
          openFaceShapeOnStart: yuzSekliAc,
          openPsganTransferOnStart: psganTransferAc,
          openAiPipelineOnStart: aiPipelineAc,
        ),
      ),
    );
  }

  void _alisverisListesiniAc() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlisverisListesiEkrani(
          controller: globalShoppingList,
          onKameradaDene: (durum) => _kamerayiAc(baslangicDurumu: durum),
        ),
      ),
    );
  }

  void _kataloguAc() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KatalogEkrani(
          favoriStilIdleri: _favoriStilIdleri,
          onToggleFavori: _toggleFavori,
          onKameradaDene: (durum) => _kamerayiAc(baslangicDurumu: durum),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final oneCikanStiller = MakeupCatalog.presets.take(2).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.creamBg,
        body: Container(
          decoration: const BoxDecoration(gradient: AppTheme.oldMoneyBackdrop),
          child: SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Zarif Old Money ev/atölye ibaresi
                      const Text(
                        'MAISON DE BEAUTÉ · ATELIER',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.antiqueBronze,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 3.0,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // İnce kaşmir & mat bronz çerçeveli minimal logo madalyonu
                      Center(
                        child: Container(
                          width: 88,
                          height: 88,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.creamSurface,
                            border: Border.all(
                              color: AppTheme.antiqueBronze
                                  .withValues(alpha: 0.45),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.espressoInk
                                    .withValues(alpha: 0.08),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/app_logo.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppTheme.creamElevated,
                                child: const Icon(
                                  Icons.auto_awesome_outlined,
                                  color: AppTheme.heritageEspresso,
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Editöryel serif başlık (Chanel / Celine / Loro Piana havası)
                      const Text(
                        'AR Makyaj Sistemi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'serif',
                          color: AppTheme.espressoInk,
                          fontSize: 29,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // İnce zarif bronz ayırıcı çizgi
                      Center(
                        child: Container(
                          width: 48,
                          height: 1.2,
                          color: AppTheme.antiqueBronze.withValues(alpha: 0.65),
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'CIE L*a*b* doğal renk kalibrasyonu, PSGAN transferi ve canlı AR ile zamansız makyaj deneyimi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.taupeMuted,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Göz yormayan yumuşak kaşmir rozetler
                      const Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          _OldMoneyRozet(
                            icon: Icons.hub_outlined,
                            label: '3D 468 Nokta',
                          ),
                          _OldMoneyRozet(
                            icon: Icons.palette_outlined,
                            label: '4 Mevsim Analizi',
                          ),
                          _OldMoneyRozet(
                            icon: Icons.storefront_outlined,
                            label: '40+ Marka & Muadil',
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // İmza Derin Espresso Old Money Ana Aksiyon Butonu
                      _EspressoBirincilButon(
                        icon: Icons.camera_front_rounded,
                        label: 'Canlı Makyaj Dene',
                        onPressed: () => _kamerayiAc(),
                      ),

                      const SizedBox(height: 22),

                      // İnce başlık ayırıcısı
                      Row(
                        children: [
                          const Text(
                            'ATÖLYE & ANALİZ',
                            style: TextStyle(
                              color: AppTheme.antiqueBronze,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.2,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              height: 0.9,
                              color: AppTheme.creamBorder,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // 2 Sütunlu Sakin & Zengin Old Money Özellik Kartları
                      Row(
                        children: [
                          Expanded(
                            child: _OldMoneyKarti(
                              icon: Icons.style_outlined,
                              title:
                                  'Stil Kataloğu & Favoriler (${_favoriStilIdleri.length})',
                              subtitle: '8 kategori & hazır stiller',
                              onTap: _kataloguAc,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _OldMoneyKarti(
                              icon: Icons.palette_outlined,
                              title: 'Cilt Alt Tonu & Renk Analizi',
                              subtitle: '4 Mevsim kişisel palet',
                              onTap: () => _kamerayiAc(ciltAnaliziAc: true),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: _OldMoneyKarti(
                              icon: Icons.checkroom_rounded,
                              title: 'Kombin & Lokasyon Uyumu',
                              subtitle: 'Kıyafet + ortam uyumu',
                              onTap: () => _kamerayiAc(kombinLokasyonAc: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _OldMoneyKarti(
                              icon: Icons.face_retouching_natural,
                              title: 'Yüz Şekli & Işık Simülatörü',
                              subtitle: 'Allık rehberi & ışık dengesi',
                              onTap: () => _kamerayiAc(yuzSekliAc: true),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: _OldMoneyKarti(
                              icon: Icons.auto_awesome_motion_rounded,
                              title: 'PSGAN Makyaj Transferi',
                              subtitle: 'Fotoğraftan kusursuz aktarım',
                              onTap: () => _kamerayiAc(psganTransferAc: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _OldMoneyKarti(
                              icon: Icons.account_tree_outlined,
                              title: '4 Aşamalı AI Hattı',
                              subtitle: 'ROI · CIE Lab · Subtone · PSGAN',
                              onTap: () => _kamerayiAc(aiPipelineAc: true),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Zarif Butik Alışveriş Listem Kartı
                      AnimatedBuilder(
                        animation: globalShoppingList,
                        builder: (context, _) => _ButikListeKarti(
                          icon: Icons.shopping_bag_outlined,
                          title: 'Alışveriş Listem (${globalShoppingList.count})',
                          subtitle:
                              'RGB/HEX eşleşmeleri ve gerçek mağaza bağlantıları',
                          onTap: _alisverisListesiniAc,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Kalıcı Kayıtlı Görünümlerim (Lookbook) Kartı
                      AnimatedBuilder(
                        animation: globalLookbook,
                        builder: (context, _) => _ButikListeKarti(
                          icon: Icons.photo_album_outlined,
                          title:
                              'Kayıtlı Görünümlerim (${globalLookbook.count})',
                          subtitle:
                              'Fotoğraf çektiğin makyajlar ve #HEX kayıtları',
                          onTap: _lookbookAc,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Makeup Artist Teknikleri & Güzellik Bakım Atölyesi Kartı
                      _ButikListeKarti(
                        icon: Icons.auto_fix_high_rounded,
                        title: 'MUA Atölyesi & Bakım Tiyoları',
                        subtitle:
                            'Makeup artist diliyle 8 teknik & 6 cilt bakım sırrı',
                        onTap: _muaRehberiniAc,
                      ),

                      const SizedBox(height: 26),

                      // Hızlı Dene (Seçkin Hazır Görünümler)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Hızlı Dene',
                            style: TextStyle(
                              fontFamily: 'serif',
                              color: AppTheme.espressoInk,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextButton(
                            onPressed: _kataloguAc,
                            child: const Text(
                              'Tümünü Gör',
                              style: TextStyle(
                                color: AppTheme.antiqueBronze,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      ...oneCikanStiller.map(
                        (preset) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _HizliStilKarti(
                            preset: preset,
                            onTap: () => _kamerayiAc(
                              baslangicDurumu:
                                  const MakeupState().applyPreset(preset),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EspressoBirincilButon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _EspressoBirincilButon({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.heritageEspresso,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.antiqueBronze.withValues(alpha: 0.40),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espressoInk.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: AppTheme.champagneLight, size: 20),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.ivoryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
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

class _OldMoneyKarti extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OldMoneyKarti({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.creamSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.creamBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espressoInk.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: SizedBox(
            height: 112,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.creamElevated,
                      border: Border.all(
                        color: AppTheme.antiqueBronze.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      icon,
                      color: AppTheme.heritageEspresso,
                      size: 16.5,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.espressoInk,
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      height: 1.22,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.taupeMuted,
                      fontSize: 10.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButikListeKarti extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ButikListeKarti({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.creamSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.antiqueBronze.withValues(alpha: 0.42),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espressoInk.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.softBlushTint,
                    border: Border.all(
                      color: AppTheme.antiqueBronze.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: AppTheme.heritageEspresso,
                    size: 17.5,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppTheme.espressoInk,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.taupeMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppTheme.antiqueBronze,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OldMoneyRozet extends StatelessWidget {
  final IconData icon;
  final String label;

  const _OldMoneyRozet({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.creamSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.creamBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppTheme.antiqueBronze),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.espressoInk,
              fontSize: 11.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _HizliStilKarti extends StatelessWidget {
  final MakeupPreset preset;
  final VoidCallback onTap;

  const _HizliStilKarti({required this.preset, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.creamSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.creamBorder),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espressoInk.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _RenkUclusu(
                  lip: preset.lipColor,
                  blush: preset.blushColor,
                  eyeshadow: preset.eyeshadowColor,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preset.name,
                        style: const TextStyle(
                          color: AppTheme.espressoInk,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        preset.description,
                        style: const TextStyle(
                          color: AppTheme.taupeMuted,
                          fontSize: 11.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppTheme.antiqueBronze,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RenkUclusu extends StatelessWidget {
  final Color lip;
  final Color blush;
  final Color eyeshadow;

  const _RenkUclusu({
    required this.lip,
    required this.blush,
    required this.eyeshadow,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 28,
      child: Stack(
        children: [
          Positioned(left: 0, child: _Daire(color: lip)),
          Positioned(left: 15, child: _Daire(color: blush)),
          Positioned(left: 30, child: _Daire(color: eyeshadow)),
        ],
      ),
    );
  }
}

class _Daire extends StatelessWidget {
  final Color color;

  const _Daire({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 25,
      height: 25,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppTheme.creamSurface,
          width: 2,
        ),
      ),
    );
  }
}
