import 'package:material_ui/material_ui.dart';
import '../services/face_shape_analyzer.dart';
import 'makeup_category.dart';
import 'makeup_state.dart';

/// Tek bir aktif makyaj kategorisi için profesyonel Makeup Artist (MUA) rehberi.
class MuaTechniqueGuide {
  final MakeupCategory category;
  final String title;
  final String subtitle;
  final String placementMap;
  final List<String> steps;
  final String brushAndTool;
  final String proSecret;
  final String commonMistake;
  final Map<FaceShapeType, String> faceShapeTips;

  const MuaTechniqueGuide({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.placementMap,
    required this.steps,
    required this.brushAndTool,
    required this.proSecret,
    required this.commonMistake,
    this.faceShapeTips = const {},
  });
}

/// Makyaj öncesi cilt hazırlığı, kalıcılık ve gece bakım tiyosu.
class BeautyCareTip {
  final String id;
  final String title;
  final String timingBadge;
  final IconData icon;
  final String muaQuote;
  final List<String> steps;
  final String goldenRule;

  const BeautyCareTip({
    required this.id,
    required this.title,
    required this.timingBadge,
    required this.icon,
    required this.muaQuote,
    required this.steps,
    required this.goldenRule,
  });
}

/// 8 aktif makyaj kategorisi için MUA dilinde uygulama teknikleri ve
/// 6 güzellik/bakım sırrını barındıran katalog.
class MuaGuideCatalog {
  const MuaGuideCatalog._();

  static const List<MuaTechniqueGuide> techniques = [
    // 1. FONDÖTEN
    MuaTechniqueGuide(
      category: MakeupCategory.foundation,
      title: 'İkinci Ten Gibi Fondöten',
      subtitle: 'Maske etkisi olmadan, gözeneklerle bütünleşen ince katman',
      placementMap:
          'Ürünü asla doğrudan yanak kenarına ya da saç çizgisine yığma. Önce yüzün merkezine (burun kenarı, alın ortası ve çene ortasına) çok az miktar bırak; dışa ve boyna doğru incelterek dağıt.',
      steps: [
        'El üstüne yarım pompa ürün al ve parmak ısısıyla yumuşat; bu sayede cilde çok daha ince tutunur.',
        'Merkezden başlayıp şakaklara, kulak önüne ve çene altına doğru pıt-pıt (tampon) hareketlerle bastır.',
        'Burun kanadı ve dudak çevresini süngerin sivri ucuyla en son, üstünde kalan minimum ürünle geç.',
        'Boyun ve dekolte hattında keskin geçiş kalmaması için çene altını aşağıya doğru süpürerek erit.',
      ],
      brushAndTool:
          'Nemli (iyice sıkılmış) makyaj süngeri veya sık kıllı yassı buffing fırça.',
      proSecret:
          'Doğru tonu yanakta değil, çene kemiği ile boynun birleştiği hatta test et. İki kat kalın ürün yerine ince tek kat fondöten + lokal kapatıcı her zaman 10 kat daha pahalı ve taze görünür.',
      commonMistake:
          'Fırçayı cilde sürükleyerek sürmek ve yüzün her yerine aynı kalınlıkta uygulamak; bu hem mimik çizgilerine dolar hem de cildin doğal canlılığını söndürür.',
      faceShapeTips: {
        FaceShapeType.oval:
            'Doğal dengeni bozmamak için yalnızca kızarık bölgelerde ince eşitlenme yeterli.',
        FaceShapeType.round:
            'Yüzün orta üçgenini (alın merkezi, burun sırtı, çene) hafif aydınlık tutarak boyut ver.',
        FaceShapeType.square:
            'Çene köşelerinde ürünü incelt; boyna doğru kusursuz geçiş yumuşak bir çerçeve yaratır.',
        FaceShapeType.heart:
            'Geniş alın bölgesinde doğal saten mat bitiş, dar çene ucunda ise ince aydınlık geçiş kullan.',
        FaceShapeType.long:
            'Alın üst çizgisi ile çene ucunu fazla aydınlatmadan yatay dengeyi koru.',
      },
    ),

    // 2. KAPATICI
    MuaTechniqueGuide(
      category: MakeupCategory.concealer,
      title: 'Aydınlık & Çizgisiz Kapatıcı',
      subtitle: 'Göz altında kaldırma (lifting) etkisi ve lokal kusur gizleme',
      placementMap:
          'Tüm göz altını kalın üçgenle boyama! Sadece göz pınarındaki gölgeye ve dış köşeye şakağa doğru yukarı açıyla iki küçük nokta koy. Leke ve kızarıklıkta ise yalnızca kusurun tam üstüne nokta atışı yap.',
      steps: [
        'İki küçük noktayı koyduktan sonra 20–30 saniye bekle; ürün hafifçe sabitlensin ki kapatıcılığı artsın.',
        'Göz pınarındaki noktayı burnun yanına ve altına doğru, dış köşedeki noktayı ise şakağa doğru yukarı tamponla.',
        'Kirpik dibine çok kalın ürün biriktirme; ince katman göz altı çizgilerine dolmayı önler.',
        'En son temiz bir yüzük parmağıyla hafifçe bastırarak vücut ısısıyla cilde kaynaştır.',
      ],
      brushAndTool:
          'Küçük, kubbe uçlu yoğun kapatıcı fırçası + nemli süngerin sivri ucu.',
      proSecret:
          'Koyu morluk varsa önce ince bir şeftali/somon düzeltici dokundur, üstüne ten tonunda kapatıcı geç. Aşırı beyaz kapatıcı morluğu gizlemek yerine griye çevirir!',
      commonMistake:
          'Göz pınarından yanağın yarısına kadar ağır üçgen çizmek ve sürer sürmez süngerle emmek; bu hem gözü yorgun gösterir hem de tüm kapatıcılığı süngere geçirir.',
      faceShapeTips: {
        FaceShapeType.round:
            'Dış köşedeki kapatıcıyı şakağa doğru biraz daha dik kaldırarak yüzü yukarı çek.',
        FaceShapeType.long:
            'Kapatıcıyı göz altında yatay olarak yumuşakça yayarak dikey uzunluğu dengele.',
        FaceShapeType.heart:
            'Göz altı merkezine odaklan; çene ucundaki parlaklığı abartma.',
      },
    ),

    // 3. KONTÜR / BRONZER
    MuaTechniqueGuide(
      category: MakeupCategory.contour,
      title: 'Heykelsi Kontür & Güneş Bronzerı',
      subtitle: 'Gölgelendirme ile ısıtmayı ayır; doğal kemik yapısı çıkar',
      placementMap:
          'Kulak üstünden başla ve göz bebeğinin dış hizasında dur; asla ağız köşesine kadar indirme! Soğuk/küllü kontürü tam elmacık kemiğinin altına, sıcak bronzerı ise şakaklara, saç çizgisine ve elmacık üst kenarına hafifçe yerleştir.',
      steps: [
        'Yanağını içine çekmek yerine yüzün rahatken bak; çizgiyi elmacık kemiğinin tam alt çukuruna değil, yarım parmak yukarısına koy ki yüz aşağı düşmesin.',
        'Ürünü asla aşağı doğru süpürme; hep yukarıya ve şakağa doğru kısa tampon hareketlerle dağıt.',
        'Alın genişse saç çizgisinin iki yanına (şakaklara), çene hattını netleştirmek istersen çene kemiğinin tam altına çok az gölge geç.',
        'Burun kontüründe iki dik paralel çizgi yerine kaş başından aşağı ince, yumuşak iki gölge bırakıp kenarlarını görünmez olana kadar karıştır.',
      ],
      brushAndTool:
          'Açılı (angled) orta boy kontür fırçası veya krem ürün için küçük buffing fırça.',
      proSecret:
          'MUA kuralı: Kontür soğuk/küllü gölge içindir, bronzer sıcak güneş etkisi içindir! İkisini karıştırıp turuncu kontür yaparsan yüzün çamurlu görünür.',
      commonMistake:
          'Kontürü ağız köşesine kadar indirip düz kahverengi bir şerit bırakmak — bu elmacık kemiğini kaldırmak yerine yanakları çökük ve yorgun gösterir.',
      faceShapeTips: {
        FaceShapeType.oval:
            'Yüzün zaten dengeli: kulak üstünden elmacık kemiği dışına tek bir hafif gölge ve şakaklarda yumuşak ısıtma yeterli.',
        FaceShapeType.round:
            'Şakaklardan elmacık altına diyagonal olarak biraz daha dik çık; çene yanlarına hafif gölge ekleyerek yüzü optik olarak incelt ve uzat.',
        FaceShapeType.square:
            'Belirgin çene köşelerini ve alın yan köşelerini yuvarlayacak şekilde yumuşak gölge uygula; elmacık çizgisini yumuşak eğimle dağıt.',
        FaceShapeType.heart:
            'Geniş alın ve şakakların dış köşelerini yumuşatıp dengele; çene ucunun hemen altına çok hafif bir dokunuş ekleyerek alt yüzü dengede tut.',
        FaceShapeType.long:
            'Yanlara değil yatay odaklan: alın saç çizgisinin tam üstünü ve çene ucunun altını hafifçe gölgele; yanak kontürünü daha yatay tut.',
      },
    ),

    // 4. KAŞ
    MuaTechniqueGuide(
      category: MakeupCategory.eyebrow,
      title: 'Tüy Efektli Doğal Kaş Mimarisi',
      subtitle: 'Blok kaş değil, tek tek taranmış dolgun çerçeve',
      placementMap:
          'Burun kanadından düz yukarı çık → Kaş başlangıcı. Burun kanadından göz bebeğinin dış kenarına geç → En yüksek kavis (arch). Burun kanadından göz dış köşesine uzan → Kaş bitişi.',
      steps: [
        'Önce temiz bir spoolie (kaş fırçası) ile kaşlarını yukarı ve dışa doğru tara; gerçek boşlukların nerede olduğunu gör.',
        'Kıl yönüne doğru, tüy inceliğinde kısa çizgilerle sadece boşlukları doldur. Kaş başlangıcını asla koyu blok yapma.',
        'Kaşın alt çizgisini ortadan kuyruğa doğru hafifçe netleştirerek göze anında kaldırma etkisi ver.',
        'Tekrar fırçayla üzerinden geçip sert izleri yumuşat; ardından sabitleyici jelle yukarı doğru kilitle.',
      ],
      brushAndTool:
          'İnce uçlu spoolie fırça + ultra ince açılı kaş fırçası veya mikro kalem.',
      proSecret:
          'Saç renginden birebir koyu kaş ürünü yüzü sertleştirir. Koyu saçlıysan 1 ton açık küllü kahve, açık saçlıysan 1 ton koyu küllü kumral seç — çok daha modern durur.',
      commonMistake:
          'Kaş kuyruğunu başlangıcından aşağıya indirmek (yüzü üzgün ve düşük gösterir) ve ön kısmı sert dikdörtgen şeklinde boyamak.',
      faceShapeTips: {
        FaceShapeType.oval:
            'Yumuşak doğal kavisini koru; kuyruğu çok uzatmadan zarifçe bitir.',
        FaceShapeType.round:
            'Kavis noktasını biraz daha yüksek ve köşeli tutmak yüzüne dengeli bir uzunluk kazandırır.',
        FaceShapeType.square:
            'Sert açılar yerine yumuşak yuvarlak bir kavis çizerek çene hattındaki keskinliği dengele.',
        FaceShapeType.heart:
            'Kaşları fazla kalın veya çok yüksek kavisli yapma; dengeli, yumuşak yuvarlak form en hoşudur.',
        FaceShapeType.long:
            'Kavisi çok yükseltmeden daha düz ve hafif uzun kaş formu dikey dengeyi kusursuz kurar.',
      },
    ),

    // 5. GÖZ FARI
    MuaTechniqueGuide(
      category: MakeupCategory.eyeshadow,
      title: 'Katmanlı Derinlik & Geçişli Göz Farı',
      subtitle: 'Sert kenar yok; yumuşak dumanlı gölge ve boyut',
      placementMap:
          'Açık baz tonu tüm göz kapağına; orta geçiş (transition) tonunu göz çukurunun (crease) hemen üstüne; koyu vurgu tonunu ise sadece dış V köşesine ve alt kirpik dibinin dış üçte birine yerleştir.',
      steps: [
        'Göz kapağına ince baz veya kapatıcı sürdükten sonra ten rengi mat farla sabitle; bu farın leke yapmadan kaymasını sağlar.',
        'Orta geçiş tonunu büyük yumuşak karıştırma fırçasıyla cam sileceği hareketi yaparak katlanma çizgisine dağıt.',
        'Koyu tonu fırçanın ucuna çok az al, dış köşede küçük "V" şekli oluştur ve içeri doğru asla çok taşımadan yumuşat.',
        'Göz kapağının tam ortasına açık/saten bir dokunuş bırak; bakışların anında daha geniş ve dinlenmiş görünür.',
      ],
      brushAndTool:
          'Yumuşak kubbeli karıştırma (blending) fırçası + küçük kalem/detay fırçası.',
      proSecret:
          'Düşük göz kapağın varsa (hooded eye), farı gözün kapalıyken değil tam karşıya düz bakarken yerleştir ki gözün açıkken de geçiş gölgesi görünsün.',
      commonMistake:
          'Fırçayı sapının en ucuna yakın tutarak sert bastırmak ve tek bir koyu tonu karıştırmadan tüm kapağa sürmek.',
      faceShapeTips: {
        FaceShapeType.round:
            'Far gölgesini dış köşeden şakağa doğru hafifçe uzatarak badem göz etkisi yarat.',
        FaceShapeType.long:
            'Dış köşeyi fazla uzatmak yerine alt kirpik dibini yumuşak gölgeleyerek dengeyi koru.',
      },
    ),

    // 6. ALLIK
    MuaTechniqueGuide(
      category: MakeupCategory.blush,
      title: 'Doğal Kan Dolaşımı & Lifting Allık',
      subtitle: 'Yüzü gençleştiren, tenle kaynaşan saten veya mat sıcaklık',
      placementMap:
          'Gülümseyerek tam yanağın en çıkıntılı noktasına yığmak yerine, burun hizasından en az iki parmak dışarıda başla ve elmacık kemiğinin üst hattı boyunca şakağa doğru yüksel.',
      steps: [
        'Fırçayı ürüne batırdıktan sonra mutlaka fazlasını elinin üstüne veya peçeteye silkele — katman katman artırmak çok daha profesyoneldir.',
        'Ürünü yanağın merkez-dışından yukarı doğru hafif C hareketiyle tamponla; asla göz altı çizgisine yapıştırma.',
        'Eğer kontür uyguladıysan allığın alt kenarını kontürün üst kenarıyla görünmez şekilde kaynaştır.',
        'Çok hafif kalan ürünü burun ucuna ve şakak üstüne dokundurursan güneşten yeni dönmüş gibi taze bir bütünlük yakalarsın.',
      ],
      brushAndTool:
          'Gevşek kıllı yumuşak allık fırçası veya krem allık için parmak/nemli sünger.',
      proSecret:
          'Yanakta leke kaldıysa asla yeni ürünle örtmeye çalışma! Üzerinden fondötenli süngerin temiz yüzüyle iki kez hafifçe tamponla; anında filtre gibi erir.',
      commonMistake:
          'Allığı burun kenarına çok yaklaştırmak ve göz altı hattının altına fazla düşürmek; bu yüzü olduğundan daha yorgun ve aşağı çekilmiş gösterir.',
      faceShapeTips: {
        FaceShapeType.oval:
            'Elmacık kemiği üzerinde yumuşak yukarı doğru dağıtarak doğal canlılığı öne çıkar.',
        FaceShapeType.round:
            'Tam yuvarlak elma noktası yerine biraz daha yukarıda ve şakağa doğru açılı sürerek yüzü incelt.',
        FaceShapeType.square:
            'Elmacık kemiğinin orta-üst kısmında dairesel yumuşak kenarlarla çalışarak keskin hatları dengede tut.',
        FaceShapeType.heart:
            'Allığı şakağa fazla çekmeden elmacıkların orta-alt hattında yumuşakça yay.',
        FaceShapeType.long:
            'Yukarı dik çekmek yerine daha yatay ve burun köprüsüne yumuşakça yaklaşan yerleşim yüzü dengeler.',
      },
    ),

    // 7. DUDAK KALEMİ
    MuaTechniqueGuide(
      category: MakeupCategory.lipLiner,
      title: 'Dolgunlaştırıcı & Ombré Dudak Çerçevesi',
      subtitle: 'Taşırmadan hacim veren görünmez çerçeve mimarisi',
      placementMap:
          'Doğal dudak sınırını yalnızca ÜST dudak yayı (Cupid bow) ve ALT dudağın tam ortasında maksimum 1 mm dışından takip et. Ağız köşelerinde mutlaka kendi dudak çizgine geri dön.',
      steps: [
        'Kalemin ucunu ne iğne gibi keskin ne çok küt bırak; dudak kenarı kuruysa önce ince balm sürüp fazlasını peçeteyle al.',
        'Üst dudak ortasında minik bir "X" çizerek simetriyi sabitle; sonra ortadan dışa doğru değil, köşelerden merkeze doğru hafif açıyla birleştir.',
        'Sadece dış hat bırakmak yerine kalemle dudak köşelerini içe doğru hafifçe tarayarak (ombré geçiş) derinlik yarat.',
        'Doğal dudak çizgisinin her iki yanına minik kapatıcı dokundurarak çerçeveyi pürüzsüzleştir.',
      ],
      brushAndTool:
          'İyi açılmış kremsi mat dudak kalemi + kenarları yumuşatmak için küçük dudak fırçası.',
      proSecret:
          'Ağız köşelerini dışarı taşırırsan yapay görünür; asıl profesyonel dolgunluk sadece merkezdeki 1 mm dokunuşla ve rujdan 1 ton koyu kalemle yumuşak ombré yapınca çıkar.',
      commonMistake:
          'Kalemi koyu ve sert tek çizgi halinde bırakıp ortasına çok açık ruj sürmek ve ağız köşelerinden yukarı/aşağı taşırmak.',
    ),

    // 8. RUJ
    MuaTechniqueGuide(
      category: MakeupCategory.lip,
      title: 'Kadife Kalıcı Ruj Uygulaması',
      subtitle: 'Dişlere bulaşmayan, 3D hacimli ve bütünleşmiş renk',
      placementMap:
          'İlk ince katmanı dudağın tam ortasına (en dolgun bölgeye) yoğun bırakıp kenarlara doğru incelt; özellikle dudak kalemi kullandıysan dış çizgiyi fırçayla yumuşatarak ombré etki oluştur.',
      steps: [
        'İlk katmanı doğrudan veya dudak fırçasıyla ince uygula; dudak çizgilerinin içine işlemesi için hafifçe dudaklarını bastır.',
        'Araya tek kat ince kağıt peçete koyup üzerinden çok az transparan pudra geçir (MUA blot tekniği) — kalıcılığı ikiye katlar.',
        'İkinci çok ince katmanı sadece dudağın merkezine uygula; böylece dudağın tam ortası daha canlı ve boyutlu durur.',
        'Rujun dişlerine geçmemesi için parmağını dudaklarının arasına alıp hafifçe dışarı çek; içteki fazla pigment parmakta kalır.',
      ],
      brushAndTool:
          'İnce düz dudak fırçası (keskin kenar için) + tek kat kağıt peçete.',
      proSecret:
          'Mat ruju gündüz daha yumuşak taşımak istersen parmağınla tamponlayarak (blurred lip) uygula; gece içinse dudak fırçasıyla net Cupid yayı çiz.',
      commonMistake:
          'Ürünü kuru/pul pul dökülen dudaklara kalın tek kat sürmek ve ruju ağız iç sınırının çok gerisine kadar taşımak.',
    ),
  ];

  static const List<BeautyCareTip> beautyCareTips = [
    BeautyCareTip(
      id: 'care_prep',
      title: '5 Dakikalık Skin Prep (Makyaj Öncesi Hazırlık)',
      timingBadge: 'Makyaj Öncesi · 5 dk',
      icon: Icons.water_drop_outlined,
      muaQuote:
          'İyi bir makyajın %70’i doğru fondöten değil, nemlenmiş ve sakinleşmiş bir cilttir.',
      steps: [
        'Yüzünü nazik bir jel veya sütle yıkayıp havluyla sürtmeden, tampon yaparak kurula.',
        'Hafif nemli cilde hyalüronik veya gliserin bazlı hafif nemlendirici uygula; elmacık ve burun kenarlarına masaj yap.',
        'Gündüz mutlaka SPF sür ve makyaj bazına geçmeden önce 3–5 dakika cilde tamamen oturmasını bekle.',
      ],
      goldenRule:
          'Cilt ürünleri emilmeden üstüne fondöten sürersen ürün silgi gibi topaklanır (pilling).',
    ),
    BeautyCareTip(
      id: 'care_primer',
      title: 'Bölgesel Baz (Multi-Priming) Tekniği',
      timingBadge: 'Baz Adımı',
      icon: Icons.layers_outlined,
      muaQuote:
          'Yüzünün her bölgesi aynı ihtiyaca sahip değil; tek bir baz yerine iki farklı bölgeyi hedefle.',
      steps: [
        'Yağlanmaya ve geniş gözeneklere meyilli T-bölgesine (alın, burun, çene) ince pürüzsüzleştirici mat baz bas.',
        'Kuru veya gergin kalan yanaklara nemlendirici, aydınlık saten baz uygula.',
        'Bazı sürerken dairesel ovalamak yerine parmak uçlarıyla hafifçe bastırarak yerleştir.',
      ],
      goldenRule:
          'Silikon bazlı bir bazın üstüne silikon bazlı, su bazlı bir bazın üstüne su bazlı fondöten kullanırsan gün boyu ayrılma yapmaz.',
    ),
    BeautyCareTip(
      id: 'care_lip',
      title: 'Dudak Peeling & Nem Bariyeri Rutini',
      timingBadge: 'Dudak Hazırlığı',
      icon: Icons.favorite_border_rounded,
      muaQuote:
          'Mat rujların kusursuz durması için dudağı makyaja ilk dakikada hazırlamaya başla.',
      steps: [
        'Ten makyajına başlamadan önce dudaklarına zengin bir nemlendirici balm sür ve diğer adımlar bitene kadar beklet.',
        'Haftada 1–2 kez nemli yumuşak havlu veya nazik şeker/bal bakımıyla ölü derileri tahriş etmeden arındır.',
        'Ruj sürmeden hemen önce balmın fazlasını peçeteyle mutlaka al ki pigment kaymadan sabitlensin.',
      ],
      goldenRule:
          'Dudak derisi çok incedir; sert fırçalama kan dolaşımını artırıp kızarıklık veya çatlak yapabilir.',
    ),
    BeautyCareTip(
      id: 'care_undereye',
      title: 'Göz Altı Şişlik & Çizgi Dolmasını Önleme',
      timingBadge: 'Göz Çevresi',
      icon: Icons.visibility_outlined,
      muaQuote:
          'Kapatıcı çizgilere doluyorsa suç çoğu zaman kapatıcıda değil, ağır yağlı göz kremindedir.',
      steps: [
        'Sabah şişliği için soğutulmuş kaşık veya kafeinli hafif göz jelini göz pınarından şakağa doğru nazikçe gezdir.',
        'Göz kremini mercimek tanesi kadar al, yalnızca yüzük parmağınla kemik hattına hafifçe tamponla.',
        'Kapatıcıdan önce fazla yağlılığı temiz kuru süngerle alıp ardından ince transparan pudrayla kilitle.',
      ],
      goldenRule:
          'Göz çevresini asla çekiştirme; her dokunuş yukarı ve dışarı doğru tüy kadar hafif olmalı.',
    ),
    BeautyCareTip(
      id: 'care_sandwich',
      title: 'Sandviç Tekniği ile Akşam Boyu Kalıcılık',
      timingBadge: 'Kalıcılık Sırrı',
      icon: Icons.shield_outlined,
      muaQuote:
          'Özel davetlerde makyajın 10 saat yeni sürülmüş gibi kalsın istiyorsan sırayı böyle kur:',
      steps: [
        'Cilt hazırlığı → çok ince sabitleyici sprey → hafif transparan pudra → fondöten ve krem ürünler.',
        'Krem allık/kontürü pudrayla sabitlemeden önce nemli süngerle cilde iyice oturt.',
        'Finalde sabitleyici spreyi yüzden 25–30 cm uzaktan X ve T hareketiyle sık; kururken yüz mimik yapma.',
      ],
      goldenRule:
          'Kalın pudra tabakası değil, çok ince katmanların doğru sırayla kilitlenmesi gerçek kalıcılığı sağlar.',
    ),
    BeautyCareTip(
      id: 'care_night',
      title: 'Çift Aşamalı Gece Temizliği & Fırça Hijyeni',
      timingBadge: 'Gece Rutini',
      icon: Icons.nightlight_outlined,
      muaQuote:
          'Gözenek, sivilce ve mat görünümü önlemenin en etkili yolu yatağa tertemiz bir bariyerle girmek.',
      steps: [
        '1. Aşama: Yağ bazlı temizleyici veya balsamla kuru cilde 45 saniye masaj yaparak makyaj ve SPF’i çöz.',
        '2. Aşama: Su bazlı nazik köpük/jel ile kalıntıları arındır; ardından yatıştırıcı tonik ve onarıcı nemlendirici sür.',
        'Ten fırçalarını ve süngeri haftada 1 kez ılık su + nazik sabunla yıka, kıl yönü aşağı bakacak şekilde kurut.',
      ],
      goldenRule:
          'Makyajlı uyumak cildin gece yenilenme döngüsünü keser; temiz fırçalar ise makyajın pürüzsüzlüğünü ikiye katlar.',
    ),
  ];

  /// Verilen kategoriye ait MUA tekniğini döndürür (`preset` için varsayılan `lip`).
  static MuaTechniqueGuide guideFor(MakeupCategory category) {
    final target =
        category == MakeupCategory.preset ? MakeupCategory.lip : category;
    return techniques.firstWhere(
      (g) => g.category == target,
      orElse: () => techniques.last,
    );
  }

  /// Kullanıcının canlı yüz şekli, cilt analizi ve ışık moduna göre
  /// kişiselleştirilmiş kısa bir Makeup Artist koçluk notu üretir.
  static String buildPersonalizedCoachNote(MakeupState state) {
    final parts = <String>[];

    final shape = state.faceShapeResult?.shape;
    if (shape != null) {
      parts.add(
        '${shape.title} yapına göre kontürü şakağa doğru yumuşak açıyla ve allığı elmacık üst hattında tutarak en dengeli kaldırma etkisini yakalarsın.',
      );
    }

    final skin = state.skinAnalysis;
    if (skin != null) {
      final contrast = skin.effectiveContrastReport;
      parts.add(
        '${skin.undertone} & ${contrast.level.title} profilinde '
        '${contrast.level.intensityRecommendation.toLowerCase()} ile çok daha rafine bir sonuç alırsın.',
      );
      if (skin.effectiveHealthReport.rednessBalanceScore < 72) {
        parts.add(
          'Hafif kızarıklık dengesi için makyaj öncesi yeşil alt tonlu ince baz öneririm.',
        );
      }
    }

    if (parts.isEmpty) {
      return 'Makyajın altın kuralı: Cildini iyi nemlendir, ürünleri merkezden dışa ince katmanlar halinde dağıt ve her sert çizgiyi yumuşakça erit.';
    }
    return parts.join(' ');
  }
}
