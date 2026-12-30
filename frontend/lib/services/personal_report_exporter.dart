import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/makeup_state.dart';
import 'face_shape_analyzer.dart';
import 'skin_tone_analyzer.dart';
import 'store_product_matcher.dart';

/// Kullanıcının CIE L*a*b*, ITA°, 4 & 12 Mevsim Armocromia, AI Cilt Sağlığı,
/// Yüz Şekli ve ΔE₀₀ mağaza eşleşmelerini metin ve şık **Old Money HTML**
/// (backend `kart_olustur.py` uyumlu) raporu olarak dışa aktaran servis.
class PersonalReportExporter {
  const PersonalReportExporter._();

  static String buildTextReport({
    required SkinToneResult skinResult,
    required MakeupState state,
    FaceShapeResult? faceShape,
  }) {
    final season4 = skinResult.seasonalProfile;
    final season12 = skinResult.armocromia12;
    final health = skinResult.effectiveHealthReport;
    final contrast = skinResult.effectiveContrastReport;
    final activeMatches = StoreProductMatcher.matchActiveMakeupState(state);

    final buf = StringBuffer()
      ..writeln('=== AR MAKYAJ SİSTEMİ · KİŞİSEL ANALİZ RAPORU ===')
      ..writeln('Cilt Profili: ${skinResult.displayLabel}')
      ..writeln(
        'CIE L*a*b*: L*=${skinResult.labColor.l.toStringAsFixed(1)}, '
        'a*=${skinResult.labColor.a.toStringAsFixed(1)}, '
        'b*=${skinResult.labColor.b.toStringAsFixed(1)} | '
        'ITA°: ${skinResult.itaAngle.round()}°',
      )
      ..writeln('4 Mevsim Tipi: ${season4.displayTitle}')
      ..writeln(
        '12 Mevsim Armocromia: ${season12.displayTitle} '
        '(Kontrast: ${season12.contrastLevel}, Doku: ${season12.chromaLevel})',
      )
      ..writeln('Uyumlu Metal: ${season12.bestMetals}')
      ..writeln(
        'AI Cilt Sağlığı: ${health.overallScore}/100 (${health.summaryLabel}) · '
        'Ton Eşitliği: ${health.toneEvennessScore}, '
        'Kızarıklık Dengesi: ${health.rednessBalanceScore}, '
        'Işıltı: ${health.radianceScore}',
      )
      ..writeln('Baz Önerisi: ${health.primerAdvice}')
      ..writeln('Kapatıcı Önerisi: ${health.concealerAdvice}')
      ..writeln(
        'Yüz Kontrastı: ${contrast.level.title} '
        '(ΔL* ${contrast.deltaL.toStringAsFixed(1)}) · '
        'Ana Kontrast Rengi: ${contrast.primaryContrast.name} '
        '(${contrast.primaryContrast.hexCode}) · '
        'Split: ${contrast.splitContrasts.map((c) => '${c.name} ${c.hexCode}').join(', ')}',
      );

    if (faceShape != null) {
      buf.writeln('Yüz Şekli: ${faceShape.shape.title}');
    }

    if (activeMatches.isNotEmpty) {
      buf.writeln('\n--- Aktif Ürün & Gerçek Mağaza Eşleşmeleri (ΔE₀₀) ---');
      for (final m in activeMatches) {
        final hex = StoreProductMatcher.colorToHex(m.queriedColor);
        buf.writeln(
          '- ${m.product.category.label} ($hex) -> '
          '${m.product.brand} ${m.product.shadeName} '
          '(${m.product.storeName}, ₺${m.product.priceTl}, '
          '%${m.matchPercent} eşleşme, ΔE₀₀: ${m.deltaE00.toStringAsFixed(1)})',
        );
      }
    }

    return buf.toString().trim();
  }

  static String buildHtmlReport({
    required SkinToneResult skinResult,
    required MakeupState state,
    FaceShapeResult? faceShape,
  }) {
    String esc(String input) => input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');

    final season4 = skinResult.seasonalProfile;
    final season12 = skinResult.armocromia12;
    final health = skinResult.effectiveHealthReport;
    final contrast = skinResult.effectiveContrastReport;
    final skinHex = StoreProductMatcher.colorToHex(skinResult.averageSkinColor);
    final activeMatches = StoreProductMatcher.matchActiveMakeupState(state);

    final matchRows = activeMatches.map((m) {
      final hex = StoreProductMatcher.colorToHex(m.queriedColor);
      return '''
      <tr>
        <td><span class="dot" style="background:$hex"></span> ${esc(m.product.category.label)} ($hex)</td>
        <td>${esc(m.product.brand)} ${esc(m.product.shadeName)}</td>
        <td>${esc(m.product.storeName)} · ₺${m.product.priceTl}</td>
        <td>%${m.matchPercent} (ΔE₀₀ ${m.deltaE00.toStringAsFixed(1)})</td>
      </tr>''';
    }).join('\n');

    final swatches = season12.signatureColors.map((s) {
      final hex = StoreProductMatcher.colorToHex(s.color);
      return '<span class="swatch"><i style="background:$hex"></i>${esc(s.name)}</span>';
    }).join(' ');

    return '''<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<title>AR Makyaj Sistemi · Kişisel Analiz Raporu</title>
<style>
  body { font-family: Georgia, serif; background: #F6F1E9; color: #2B211C; margin: 28px; }
  .card { background: #FCF9F4; border: 1px solid #DFD5C7; border-radius: 18px; padding: 20px; max-width: 760px; margin: 0 auto 18px; }
  h1 { margin: 0 0 6px; font-size: 24px; letter-spacing: 0.4px; }
  .sub { color: #7B6C61; font-size: 13px; margin: 0 0 14px; }
  .badge { display: inline-block; background: #3C2B23; color: #FAF6EE; padding: 4px 12px; border-radius: 99px; font-size: 12px; font-family: system-ui, sans-serif; }
  .dot { display: inline-block; width: 12px; height: 12px; border-radius: 50%; vertical-align: middle; margin-right: 6px; border: 1px solid #DFD5C7; }
  .swatch { display: inline-block; background: #EFE7DC; border: 1px solid #DFD5C7; border-radius: 99px; padding: 4px 10px; margin: 4px 4px 0 0; font-family: system-ui, sans-serif; font-size: 12px; }
  .swatch i { display: inline-block; width: 11px; height: 11px; border-radius: 50%; margin-right: 5px; vertical-align: middle; }
  table { width: 100%; border-collapse: collapse; font-family: system-ui, sans-serif; font-size: 13px; margin-top: 8px; }
  th, td { text-align: left; padding: 8px 6px; border-bottom: 1px solid #DFD5C7; }
</style>
</head>
<body>
  <div class="card">
    <p class="sub">MAISON DE BEAUTÉ · AR ATELIER</p>
    <h1>Kişisel Cilt &amp; Makyaj Analiz Raporu</h1>
    <p><span class="dot" style="background:$skinHex"></span><b>${esc(skinResult.displayLabel)}</b> &nbsp;·&nbsp; <span class="badge">${esc(season12.displayTitle)}</span></p>
    <p style="font-family:system-ui,sans-serif;font-size:13px;">
      <b>CIE L*a*b*:</b> L* ${skinResult.labColor.l.toStringAsFixed(1)} · a* ${skinResult.labColor.a.toStringAsFixed(1)} · b* ${skinResult.labColor.b.toStringAsFixed(1)} &nbsp;|&nbsp;
      <b>ITA°:</b> ${skinResult.itaAngle.round()}° &nbsp;|&nbsp;
      <b>4 Mevsim:</b> ${esc(season4.displayTitle)}
      ${faceShape != null ? '&nbsp;|&nbsp; <b>Yüz Şekli:</b> ${esc(faceShape.shape.title)}' : ''}
    </p>
    <p style="font-family:system-ui,sans-serif;font-size:13px;"><b>Kontrast / Doku:</b> ${esc(season12.contrastLevel)} · ${esc(season12.chromaLevel)} &nbsp;|&nbsp; <b>Uyumlu Metal:</b> ${esc(season12.bestMetals)}</p>
    <div>$swatches</div>
  </div>
  <div class="card">
    <h2>AI Cilt Sağlığı: ${health.overallScore}/100 (${esc(health.summaryLabel)})</h2>
    <p style="font-family:system-ui,sans-serif;font-size:13px;">Ton Eşitliği: <b>${health.toneEvennessScore}</b> · Kızarıklık Dengesi: <b>${health.rednessBalanceScore}</b> · Işıltı: <b>${health.radianceScore}</b></p>
    <p style="font-family:system-ui,sans-serif;font-size:13px;"><b>Baz Önerisi:</b> ${esc(health.primerAdvice)}<br><b>Kapatıcı Önerisi:</b> ${esc(health.concealerAdvice)}</p>
  </div>
  <div class="card">
    <h2>Yüz Kontrastı: ${esc(contrast.level.title)} (ΔL* ${contrast.deltaL.toStringAsFixed(1)})</h2>
    <p style="font-family:system-ui,sans-serif;font-size:13px;">
      <b>Ana Kontrast (180°):</b>
      <span class="dot" style="background:${contrast.primaryContrast.hexCode}"></span>
      ${esc(contrast.primaryContrast.name)} (${contrast.primaryContrast.hexCode})
      &nbsp;|&nbsp; <b>Split-Kontrast (±150°):</b>
      ${contrast.splitContrasts.map((c) => '<span class="dot" style="background:${c.hexCode}"></span>${esc(c.name)} (${c.hexCode})').join(' · ')}
    </p>
    <p style="font-family:system-ui,sans-serif;font-size:13px;">${esc(contrast.stylingAdvice)}</p>
  </div>
  ${activeMatches.isNotEmpty ? '''
  <div class="card">
    <h2>Eşleşen Mağaza Ürünleri (CIEDE2000)</h2>
    <table>
      <thead><tr><th>Kategori</th><th>Ürün</th><th>Mağaza / Fiyat</th><th>Doğruluk</th></tr></thead>
      <tbody>$matchRows</tbody>
    </table>
  </div>''' : ''}
</body>
</html>''';
  }

  static Future<String?> saveHtmlReportToDisk({
    required SkinToneResult skinResult,
    required MakeupState state,
    FaceShapeResult? faceShape,
  }) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final reportsDir = Directory('${dir.path}/reports');
      if (!await reportsDir.exists()) {
        await reportsDir.create(recursive: true);
      }
      final file = File(
        '${reportsDir.path}/analiz_raporu_${DateTime.now().millisecondsSinceEpoch}.html',
      );
      final html = buildHtmlReport(
        skinResult: skinResult,
        state: state,
        faceShape: faceShape,
      );
      await file.writeAsString(html, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }
}
