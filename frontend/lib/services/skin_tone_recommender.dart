import '../models/makeup_palette.dart';

/// Algılanan cilt alt tonu için internetten kozmetik seçimine rehberlik eden
/// tam ürün ve stil önerisi.
class SkinToneRecommendation {
  final String title;
  final String summary;
  final String avoidTip;
  final MakeupPreset recommendedPreset;
  final MakeupColorOption recommendedFoundation;
  final MakeupColorOption recommendedConcealer;
  final MakeupColorOption recommendedLip;
  final MakeupColorOption recommendedBlush;
  final MakeupColorOption recommendedEyeshadow;

  const SkinToneRecommendation({
    required this.title,
    required this.summary,
    required this.avoidTip,
    required this.recommendedPreset,
    required this.recommendedFoundation,
    required this.recommendedConcealer,
    required this.recommendedLip,
    required this.recommendedBlush,
    required this.recommendedEyeshadow,
  });
}

/// Cilt derinliği ve alt tonuna (Soğuk / Sıcak / Nötr / Zeytin) göre
/// en uyumlu kozmetik ürün tonlarını ve kaçınılması gereken tonları önerir.
class SkinToneRecommender {
  const SkinToneRecommender._();

  static SkinToneRecommendation recommendForLabel(String skinToneLabel) {
    final lower = skinToneLabel.toLowerCase();

    if (lower.contains('zeytin')) {
      return SkinToneRecommendation(
        title: 'Zeytin (Olive) Alt Ton Uyumu',
        summary:
            'Zeytin alt tonda kiremit, tarçın nude, zeytin altın ve sıcak kahve tonları cildin yeşilimsi nötr dengesini canlı ve sağlıklı gösterir.',
        avoidTip:
            'Aşırı pastel bebek pembesi ve tebeşir gibi çok soğuk açık nude tonlar teni solgun gösterebilir.',
        recommendedPreset: MakeupCatalog.presets[4], // Yumuşak Mat
        recommendedFoundation: MakeupCatalog.foundationColors[4], // 05 Sıcak Kum
        recommendedConcealer: MakeupCatalog.concealerColors[3], // 04 Açık Bal
        recommendedLip: MakeupCatalog.lipColors[4], // 105 Tarçın Nude
        recommendedBlush: MakeupCatalog.blushColors[6], // 07 Kiremit Bronz
        recommendedEyeshadow: MakeupCatalog.eyeshadowColors[6], // 07 Zeytin Altın
      );
    }

    if (lower.contains('soğuk')) {
      return SkinToneRecommendation(
        title: 'Soğuk Alt Ton Uyumu',
        summary:
            'Porselen fondöten, pembe alt tonlu gül kurusu/böğürtlen rujlar ve toz pembe allık soğuk alt tonun tazeliğini öne çıkarır.',
        avoidTip:
            'Çok sarı/turuncu alt tonlu fondötenler ve aşırı bakır-turuncu allıklar ciltle uyumsuz durabilir.',
        recommendedPreset: MakeupCatalog.presets[1], // Romantik Gül
        recommendedFoundation: MakeupCatalog.foundationColors[0], // 01 Porselen
        recommendedConcealer:
            MakeupCatalog.concealerColors[0], // 01 Aydınlık Porselen
        recommendedLip: MakeupCatalog.lipColors[0], // 101 Gül Kurusu
        recommendedBlush: MakeupCatalog.blushColors[1], // 02 Toz Pembe
        recommendedEyeshadow: MakeupCatalog.eyeshadowColors[2], // 03 Pembe Altın
      );
    }

    if (lower.contains('sıcak')) {
      final isDeep = lower.contains('esmer') || lower.contains('bronz');
      return SkinToneRecommendation(
        title: 'Sıcak Alt Ton Uyumu',
        summary: isDeep
            ? 'Karamel fondöten, sıcak bal kapatıcı, klasik kırmızı ruj ve bronz tonlar sıcak koyu cilt tonunda yüksek ışıltı sağlar.'
            : 'Sıcak kum fondöten, şeftali allık, mercan/kiremit ruj ve sıcak bronz far cildin altın alt tonuyla doğal bütünlük kurar.',
        avoidTip:
            'Çok mavimsi soğuk pembeler ve gri alt tonlu aşırı açık kapatıcılar yüzde küllü bir görüntü oluşturabilir.',
        recommendedPreset: MakeupCatalog.presets[3], // Sıcak Bronz
        recommendedFoundation: isDeep
            ? MakeupCatalog.foundationColors[7] // 08 Karamel
            : MakeupCatalog.foundationColors[4], // 05 Sıcak Kum
        recommendedConcealer: isDeep
            ? MakeupCatalog.concealerColors[5] // 06 Sıcak Karamel
            : MakeupCatalog.concealerColors[3], // 04 Açık Bal
        recommendedLip: isDeep
            ? MakeupCatalog.lipColors[1] // 102 Klasik Kırmızı
            : MakeupCatalog.lipColors[6], // 107 Mercan
        recommendedBlush: MakeupCatalog.blushColors[0], // 01 Şeftali
        recommendedEyeshadow: MakeupCatalog.eyeshadowColors[1], // 02 Sıcak Bronz
      );
    }

    if (lower.contains('esmer')) {
      return SkinToneRecommendation(
        title: 'Esmer Ten & Nötr Uyum',
        summary:
            'Bal bronz/espresso ten ürünleri, böğürtlen ve kadife bordo rujlar ile dumanlı far tonları yüz hatlarını zarifçe belirginleştirir.',
        avoidTip:
            'Tenden 2 tondan fazla açık kapatıcılar göz altında gri gölge oluşturabilir.',
        recommendedPreset: MakeupCatalog.presets[2], // Gece Şıklığı
        recommendedFoundation: MakeupCatalog.foundationColors[6], // 07 Bal Bronz
        recommendedConcealer: MakeupCatalog.concealerColors[4], // 05 Altın Bej
        recommendedLip: MakeupCatalog.lipColors[8], // 109 Böğürtlen
        recommendedBlush: MakeupCatalog.blushColors[3], // 04 Bronz Gül
        recommendedEyeshadow: MakeupCatalog.eyeshadowColors[4], // 05 Dumanlı Gri
      );
    }

    return SkinToneRecommendation(
      title: 'Dengeli / Nötr Alt Ton Uyumu',
      summary:
          'Doğal bej fondöten, krem fildişi kapatıcı, şeftali nude ruj ve şampanya far hem sıcak hem soğuk ışıkta dengeli görünür.',
      avoidTip:
          'Aşırı neon ve çok yüksek kontrastlı yapay tonlar yerine yumuşak saten ve doğal bitişler daha iyi bütünleşir.',
      recommendedPreset: MakeupCatalog.presets[0], // Doğal Günlük
      recommendedFoundation: MakeupCatalog.foundationColors[3], // 04 Doğal Bej
      recommendedConcealer: MakeupCatalog.concealerColors[1], // 02 Krem Fildişi
      recommendedLip: MakeupCatalog.lipColors[7], // 108 Şeftali Nude
      recommendedBlush: MakeupCatalog.blushColors[0], // 01 Şeftali
      recommendedEyeshadow: MakeupCatalog.eyeshadowColors[0], // 01 Şampanya
    );
  }
}
