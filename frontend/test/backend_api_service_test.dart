import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:ar_makyaj_sistemi/services/backend_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BackendApiService (Python melike_icin2 köprüsü)', () {
    test('ortam_onerici Türkçe NLP kuralları akşam düğün, ofis ve olumsuzlukları doğru çözer',
        () {
      final wedding = BackendApiService.recommendOffline(
        text: 'Akşam düğün var',
        undertoneLabel: 'Orta · Sıcak Alt Ton',
      );
      expect(wedding.matched, isTrue);
      expect(wedding.detectedEnvironment, 'gece_daveti');
      expect(wedding.undertone, 'sicak');
      expect(wedding.intensityMultiplier, 1.25);
      expect(wedding.lipPalette, contains('mercan'));
      expect(wedding.fromLiveBackend, isFalse);

      final office = BackendApiService.recommendOffline(
        text: 'Yarın ofiste iş görüşmem var',
        undertoneLabel: 'Açık · Soğuk Alt Ton',
      );
      expect(office.detectedEnvironment, 'ofis_mulakat');
      expect(office.undertone, 'soguk');
      expect(office.intensityMultiplier, 0.90);

      final negated = BackendApiService.recommendOffline(
        text: 'düğün değil piknik olacak',
        undertoneLabel: 'Orta · Nötr Alt Ton',
      );
      expect(negated.detectedEnvironment, 'dis_cekim');
      expect(negated.intensityMultiplier, 0.85);
    });

    test('mapEnvironmentToLocation backend anahtarlarını doğru lokasyonlara bağlar',
        () {
      expect(
        BackendApiService.mapEnvironmentToLocation('gece_daveti').id,
        'loc_wedding',
      );
      expect(
        BackendApiService.mapEnvironmentToLocation('ofis_mulakat').id,
        'loc_office',
      );
      expect(
        BackendApiService.mapEnvironmentToLocation('ozel_cekim').id,
        'loc_studio',
      );
    });

    test('canlı HTTP FastAPI sunucusuna (/api/health ve /api/recommend) bağlanır',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((HttpRequest req) async {
        if (req.uri.path == '/api/health') {
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'status': 'ok'}));
          await req.response.close();
          return;
        }
        if (req.uri.path == '/api/recommend') {
          final raw = await utf8.decoder.bind(req).join();
          final body = jsonDecode(raw) as Map<String, dynamic>;
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'ok': true,
                'source': 'python_backend',
                'oneri': {
                  'girdi_metni': body['metin'],
                  'ortam_eslesti': true,
                  'algilanan_ortam': 'gece_daveti',
                  'alt_ton': body['alt_ton'],
                  'bitis_onerisi': 'yarı mat / saten',
                  'yogunluk_carpani': 1.25,
                  'goz_paleti': ['şeftali', 'bakır'],
                  'dudak_tonu': ['mercan', 'kiremit'],
                  'kacinilacaklar': 'yüksek SPF baz',
                },
              }),
            );
          await req.response.close();
        }
      });

      final baseUrl = 'http://127.0.0.1:${server.port}';
      expect(await BackendApiService.checkHealth(baseUrl: baseUrl), isTrue);

      final result = await BackendApiService.recommendOccasion(
        text: 'Akşam düğün var',
        undertoneLabel: 'Sıcak Alt Ton',
        baseUrl: baseUrl,
      );
      expect(result.fromLiveBackend, isTrue);
      expect(result.detectedEnvironment, 'gece_daveti');
      expect(result.intensityMultiplier, 1.25);
      expect(result.lipPalette, contains('mercan'));
    });

    test('canlı /api/analyze-cielab-base64 ucundan CIE Lab ve mesh sonucu alır',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((HttpRequest req) async {
        if (req.uri.path == '/api/analyze-cielab-base64') {
          await utf8.decoder.bind(req).join();
          req.response
            ..statusCode = 200
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'ok': true,
                'alt_ton': 'sicak',
                'once': {'L': 170.0, 'a': 12.0, 'b': 18.0},
                'sonra': {'L': 171.0, 'a': 11.4, 'b': 17.2},
                'mesh_point_count': 478,
              }),
            );
          await req.response.close();
        }
      });

      final res = await BackendApiService.analyzeCielabBase64(
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        baseUrl: 'http://127.0.0.1:${server.port}',
      );
      expect(res.ok, isTrue);
      expect(res.fromLiveBackend, isTrue);
      expect(res.undertone, 'sicak');
      expect(res.meshPointCount, 478);
      expect(res.beforeLab?.l, 170.0);
    });
  });
}
