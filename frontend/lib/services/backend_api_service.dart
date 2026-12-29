import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../models/style_context.dart';
import 'color_calibration_service.dart';
import 'color_scanner_service.dart';
import 'skin_tone_analyzer.dart';

/// Python backend (`POST /api/analyze-cielab-base64`) tarafından üretilen
/// OpenCV CIE L*a*b* kalibrasyon + alt ton + MediaPipe mesh özeti.
class BackendCielabResult {
  final bool ok;
  final String undertone;
  final LabColor? beforeLab;
  final LabColor? afterLab;
  final int meshPointCount;
  final bool fromLiveBackend;

  const BackendCielabResult({
    required this.ok,
    required this.undertone,
    this.beforeLab,
    this.afterLab,
    this.meshPointCount = 0,
    required this.fromLiveBackend,
  });
}

/// Python backend (`backend/api.py` -> `ortam_onerici.py`) tarafından üretilen
/// Türkçe doğal dil etkinlik/ortam makyaj öneri sonucu.
class BackendOccasionRecommendation {
  final String inputText;
  final bool matched;
  final String detectedEnvironment;
  final String undertone;
  final String finishRecommendation;
  final double intensityMultiplier;
  final List<String> eyePalette;
  final List<String> lipPalette;
  final String avoidNote;
  final bool fromLiveBackend;

  const BackendOccasionRecommendation({
    required this.inputText,
    required this.matched,
    required this.detectedEnvironment,
    required this.undertone,
    required this.finishRecommendation,
    required this.intensityMultiplier,
    required this.eyePalette,
    required this.lipPalette,
    required this.avoidNote,
    required this.fromLiveBackend,
  });

  String get environmentTitle {
    switch (detectedEnvironment) {
      case 'gece_daveti':
        return 'Gece Daveti / Özel Gece';
      case 'ofis_mulakat':
        return 'Ofis / İş Mülakatı';
      case 'dis_cekim':
        return 'Açık Hava / Dış Çekim';
      case 'ozel_cekim':
        return 'Stüdyo / Fotoğraf Çekimi';
      default:
        return 'Günlük Doğal';
    }
  }
}

/// Flutter AR uygulamasını ekip arkadaşının Python FastAPI backend'ine
/// (`backend/api.py` — `cielab_iyilestirme.py` & `ortam_onerici.py`) bağlayan
/// HTTP istemci servisi. Sunucu kapalıyken aynı kurallarla çevrimdışı yedek çalışır.
class BackendApiService {
  const BackendApiService._();

  /// Android emülatörden bilgisayarın localhost:8000 portuna erişim adresi.
  static const String defaultBaseUrl = 'http://10.0.2.2:8000';

  /// Kullanıcının ayarlayabildiği aktif Python backend adresi (gerçek telefon için
  /// Wi-Fi IP örn. `http://192.168.1.35:8000`).
  static String activeBaseUrl = defaultBaseUrl;

  /// Flutter cilt alt tonu etiketini Python backend'in beklediği anahtara çevirir.
  static String normalizeUndertone(String skinToneLabel) {
    final lower = skinToneLabel.toLowerCase();
    if (lower.contains('soğuk') || lower.contains('soguk')) return 'soguk';
    if (lower.contains('sıcak') || lower.contains('sicak')) return 'sicak';
    if (lower.contains('nötr') || lower.contains('notr') || lower.contains('zeytin')) {
      return 'notr';
    }
    return 'notr';
  }

  /// Backend'in `algilanan_ortam` anahtarını Flutter [LocationAmbience] nesnesine eşler.
  static LocationAmbience mapEnvironmentToLocation(String envKey) {
    final targetId = switch (envKey) {
      'gece_daveti' => 'loc_wedding',
      'ofis_mulakat' => 'loc_office',
      'dis_cekim' => 'loc_beach',
      'ozel_cekim' => 'loc_studio',
      _ => 'loc_daylight',
    };
    return StyleContextCatalog.locations.firstWhere(
      (l) => l.id == targetId,
      orElse: () => StyleContextCatalog.locations.first,
    );
  }

  /// `GET /api/health` ile Python FastAPI backend'inin ayakta olup olmadığını kontrol eder.
  static Future<bool> checkHealth({
    String? baseUrl,
    Duration timeout = const Duration(milliseconds: 1200),
  }) async {
    final targetUrl = (baseUrl ?? activeBaseUrl).trim();
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final uri = Uri.parse('$targetUrl/api/health');
      final req = await client.getUrl(uri).timeout(timeout);
      final res = await req.close().timeout(timeout);
      if (res.statusCode != 200) return false;
      final body = await res.transform(utf8.decoder).join().timeout(timeout);
      final decoded = jsonDecode(body);
      return decoded is Map && decoded['status'] == 'ok';
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Serbest Türkçe etkinlik cümlesini önce canlı Python backend'e (`POST /api/recommend`)
  /// gönderir; sunucuya ulaşılamazsa `ortam_onerici.py` kurallarının birebir yerel
  /// yedeğini döndürür.
  static Future<BackendOccasionRecommendation> recommendOccasion({
    required String text,
    required String undertoneLabel,
    String? baseUrl,
    bool allowNetwork = true,
    Duration timeout = const Duration(milliseconds: 1800),
  }) async {
    final targetUrl = (baseUrl ?? activeBaseUrl).trim();
    final normalizedTone = normalizeUndertone(undertoneLabel);
    if (allowNetwork) {
      final client = HttpClient()..connectionTimeout = timeout;
      try {
        final uri = Uri.parse('$targetUrl/api/recommend');
        final req = await client.postUrl(uri).timeout(timeout);
        req.headers.contentType = ContentType.json;
        req.write(
          jsonEncode(<String, dynamic>{
            'metin': text,
            'alt_ton': normalizedTone,
          }),
        );
        final res = await req.close().timeout(timeout);
        if (res.statusCode == 200) {
          final body =
              await res.transform(utf8.decoder).join().timeout(timeout);
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['oneri'] is Map) {
            final o = decoded['oneri'] as Map;
            return BackendOccasionRecommendation(
              inputText: (o['girdi_metni'] ?? text).toString(),
              matched: o['ortam_eslesti'] == true,
              detectedEnvironment:
                  (o['algilanan_ortam'] ?? 'gunluk').toString(),
              undertone: (o['alt_ton'] ?? normalizedTone).toString(),
              finishRecommendation:
                  (o['bitis_onerisi'] ?? 'hafif doğal').toString(),
              intensityMultiplier:
                  (o['yogunluk_carpani'] is num)
                      ? (o['yogunluk_carpani'] as num).toDouble()
                      : 1.0,
              eyePalette: (o['goz_paleti'] is List)
                  ? (o['goz_paleti'] as List).map((e) => e.toString()).toList()
                  : const [],
              lipPalette: (o['dudak_tonu'] is List)
                  ? (o['dudak_tonu'] as List).map((e) => e.toString()).toList()
                  : const [],
              avoidNote: (o['kacinilacaklar'] ?? '').toString(),
              fromLiveBackend: true,
            );
          }
        }
      } catch (_) {
        // Sunucu kapalı veya ağ yok -> aşağıdaki birebir yerel yedeğe geç
      } finally {
        client.close(force: true);
      }
    }

    return recommendOffline(text: text, undertoneLabel: undertoneLabel);
  }

  /// Yüz fotoğrafını `POST /api/analyze-cielab-base64` ucuna gönderir;
  /// sunucu kapalıysa cihaz içi `ColorScannerService` + `SkinToneAnalyzer`
  /// üzerinden çevrimdışı CIE L*a*b* analizi döndürür.
  static Future<BackendCielabResult> analyzeCielabBase64({
    required Uint8List imageBytes,
    bool includeMesh = true,
    String? baseUrl,
    bool allowNetwork = true,
    Duration timeout = const Duration(milliseconds: 2500),
  }) async {
    final targetUrl = (baseUrl ?? activeBaseUrl).trim();
    if (allowNetwork) {
      final client = HttpClient()..connectionTimeout = timeout;
      try {
        final uri = Uri.parse('$targetUrl/api/analyze-cielab-base64');
        final req = await client.postUrl(uri).timeout(timeout);
        req.headers.contentType = ContentType.json;
        req.write(
          jsonEncode(<String, dynamic>{
            'image_base64': base64Encode(imageBytes),
            'clahe_aktif': true,
            'include_mesh': includeMesh,
          }),
        );
        final res = await req.close().timeout(timeout);
        if (res.statusCode == 200) {
          final body =
              await res.transform(utf8.decoder).join().timeout(timeout);
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['ok'] == true) {
            LabColor? parseLab(dynamic raw) {
              if (raw is! Map) return null;
              final l = (raw['L'] as num?)?.toDouble();
              final a = (raw['a'] as num?)?.toDouble();
              final b = (raw['b'] as num?)?.toDouble();
              if (l == null || a == null || b == null) return null;
              return LabColor(l, a, b);
            }

            return BackendCielabResult(
              ok: true,
              undertone: (decoded['alt_ton'] ?? 'notr').toString(),
              beforeLab: parseLab(decoded['once']),
              afterLab: parseLab(decoded['sonra']),
              meshPointCount: (decoded['mesh_point_count'] as num?)?.toInt() ?? 0,
              fromLiveBackend: true,
            );
          }
        }
      } catch (_) {
        // Sunucu kapalı -> aşağıdaki cihaz içi yedek analiz çalışır
      } finally {
        client.close(force: true);
      }
    }

    final extracted = ColorScannerService.extractColorFromImageBytes(imageBytes);
    if (extracted == null) {
      return const BackendCielabResult(
        ok: false,
        undertone: 'kararsiz',
        fromLiveBackend: false,
      );
    }
    final classified = SkinToneAnalyzer.classifyRgb(
      extracted.r * 255.0,
      extracted.g * 255.0,
      extracted.b * 255.0,
    );
    return BackendCielabResult(
      ok: true,
      undertone: normalizeUndertone(classified.undertone),
      beforeLab: classified.labColor,
      afterLab: classified.labColor,
      fromLiveBackend: false,
    );
  }

  /// `backend/ortam_onerici.py` algoritmasının birebir yerel Dart karşılığı.
  static BackendOccasionRecommendation recommendOffline({
    required String text,
    required String undertoneLabel,
  }) {
    final normalized = text
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase();
    final tokens = RegExp(r'[\p{L}\p{N}_]+', unicode: true)
        .allMatches(normalized)
        .map((m) => m.group(0)!)
        .toList(growable: false);
    final joined = tokens.join(' ');

    const keywordMap = <String, (List<String>, List<String>)>{
      'gece_daveti': (
        ['düğün', 'dugun', 'nişan', 'nisan', 'kına', 'kina', 'davet', 'balo', 'gala', 'parti'],
        ['gece', 'akşam', 'aksam'],
      ),
      'ofis_mulakat': (
        ['mülakat', 'mulakat', 'ofis', 'sunum', 'toplantı', 'toplanti', 'staj', 'kurumsal', 'iş görüşme', 'is gorusme'],
        ['iş\$', 'işe\$', 'resmi\$'],
      ),
      'dis_cekim': (
        ['piknik', 'sahil', 'park', 'açık hava', 'acik hava', 'dış çekim', 'dis cekim'],
        ['gündüz', 'gunduz', 'güneş', 'gunes', 'dışarı', 'disari'],
      ),
      'ozel_cekim': (
        ['çekim', 'cekim', 'fotoğraf', 'fotograf', 'stüdyo', 'studyo', 'kamera', 'flaş', 'video'],
        [],
      ),
    };

    final scores = <String, int>{};
    for (final entry in keywordMap.entries) {
      final groups = [entry.value.$1, entry.value.$2];
      final weights = [2, 1];
      for (int g = 0; g < 2; g++) {
        for (final kw in groups[g]) {
          final isExact = kw.endsWith(r'$');
          final rawKw = isExact ? kw.substring(0, kw.length - 1) : kw;
          final pattern = isExact
              ? RegExp('(^|\\s)${RegExp.escape(rawKw)}(\$|\\s)')
              : RegExp('(^|\\s)${RegExp.escape(rawKw)}[\\p{L}\\p{N}_]*',
                  unicode: true);
          for (final match in pattern.allMatches(joined)) {
            final tail = joined.substring(match.end).trimLeft();
            final nextWord = tail.isEmpty ? '' : tail.split(' ').first;
            if (nextWord == 'değil' || nextWord == 'degil') continue;
            scores[entry.key] = (scores[entry.key] ?? 0) + weights[g];
          }
        }
      }
    }

    String detectedEnv = 'gunluk';
    bool matched = false;
    if (scores.isNotEmpty) {
      matched = true;
      detectedEnv = scores.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
    }

    final tone = normalizeUndertone(undertoneLabel);
    const rules = <String, (String, double)>{
      'gece_daveti': ('yarı mat / saten (flaşta kireçlenmeyen)', 1.25),
      'ofis_mulakat': ('doğal mat / dengeli', 0.90),
      'dis_cekim': ('ince saten / cilt dokusunu koruyan', 0.85),
      'ozel_cekim': ('pürüzsüz dengeli (yansıma kontrollü)', 1.10),
      'gunluk': ('hafif doğal', 0.75),
    };
    const palettes = <String, (List<String>, List<String>, Map<String, String>)>{
      'sicak': (
        ['şeftali', 'bakır', 'bronzer kahve'],
        ['mercan', 'kiremit', 'sıcak gül kurusu'],
        {
          'gece_daveti': "flaşta grileşen yüksek SPF'li baz, aşırı soğuk pembe pudra",
          'ofis_mulakat': 'aşırı turuncu far, parlak simli kontür',
          'dis_cekim': 'kalın kapatıcı tabakası, güneşte sarılaşan ağır baz',
          'ozel_cekim': 'soğuk beyaz aydınlatıcı, kireçlenen göz altı sabitleme',
          'gunluk': 'yoğun katmanlı bronzer, matlaştırıcı pudra yığılması',
        },
      ),
      'soguk': (
        ['mürdüm', 'soğuk gri-kahve', 'leylak alt tonlu'],
        ['ahududu', 'vişne', 'soğuk pembe'],
        {
          'gece_daveti': 'sarı/oksitlenen fondöten, parlak beyaz yansıma',
          'ofis_mulakat': 'kiremit/turuncu ruj, sert sıcak kontür',
          'dis_cekim': 'şeftali-bakır yığılması, ağır yağlı bitiş',
          'ozel_cekim': 'sıcak altın ışıltı, griye çalan yüksek SPF yansıması',
          'gunluk': 'koyu mürdüm katmanı, yoğun pudra maskesi',
        },
      ),
      'notr': (
        ['kum beji', 'yumuşak taupe', 'açık kakao'],
        ['klasik gül kurusu', 'nötr nude'],
        {
          'gece_daveti': 'aşırı turuncu/bronzer yığılması, flaşta kireçlenen kalın kapatıcı',
          'ofis_mulakat': 'fazla sim, tek uca kayan sıcak ya da soğuk ruj',
          'dis_cekim': 'kalın maske etkisi, tek yönlü renk kaydırması',
          'ozel_cekim': 'parlak T-bölgesi, dengesiz beyaz yansıma',
          'gunluk': 'yoğun katman, keskin kontür çizgileri',
        },
      ),
    };

    final rule = rules[detectedEnv] ?? rules['gunluk']!;
    final pal = palettes[tone] ?? palettes['notr']!;
    final avoid = pal.$3[detectedEnv] ?? pal.$3['gunluk']!;

    return BackendOccasionRecommendation(
      inputText: text,
      matched: matched,
      detectedEnvironment: detectedEnv,
      undertone: tone,
      finishRecommendation: rule.$1,
      intensityMultiplier: rule.$2,
      eyePalette: pal.$1,
      lipPalette: pal.$2,
      avoidNote: avoid,
      fromLiveBackend: false,
    );
  }
}
