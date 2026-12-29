import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_state.dart';
import '../models/saved_look_entry.dart';
import '../theme/app_theme.dart';

/// Kullanıcının canlı kameradan kaydettiği Öncesi/Sonrası makyaj görünümlerini
/// Old Money (kaşmir krem & espresso) tasarım diliyle sergileyen galeri ekranı.
class LookbookEkrani extends StatelessWidget {
  final LookbookController controller;
  final ValueChanged<MakeupState> onKameradaDene;

  const LookbookEkrani({
    super.key,
    required this.controller,
    required this.onKameradaDene,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final items = controller.items;
          return Scaffold(
            backgroundColor: AppTheme.creamBg,
            appBar: AppBar(
              title: const Text(
                'Görünümlerim (Lookbook)',
                style: TextStyle(fontFamily: 'serif'),
              ),
              actions: [
                if (items.isNotEmpty)
                  TextButton(
                    onPressed: controller.clear,
                    child: const Text(
                      'Temizle',
                      style: TextStyle(
                        color: AppTheme.antiqueBronze,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            body: Container(
              decoration:
                  const BoxDecoration(gradient: AppTheme.oldMoneyBackdrop),
              child: items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.photo_album_outlined,
                              size: 56,
                              color: AppTheme.antiqueBronze,
                            ),
                            SizedBox(height: 14),
                            Text(
                              'Henüz kayıtlı görünüm yok',
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: AppTheme.espressoInk,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Canlı kamerada üst şeritteki "Fotoğraf Çek" butonuna dokunarak beğendiğin makyajı #HEX kodlarıyla birlikte burada saklayabilirsin.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.taupeMuted,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final entry = items[index];
                        return _LookbookCard(
                          entry: entry,
                          onTryAgain: () =>
                              onKameradaDene(entry.toMakeupState()),
                          onDelete: () => controller.removeById(entry.id),
                        );
                      },
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _LookbookCard extends StatelessWidget {
  final SavedLookEntry entry;
  final VoidCallback onTryAgain;
  final VoidCallback onDelete;

  const _LookbookCard({
    required this.entry,
    required this.onTryAgain,
    required this.onDelete,
  });

  String _formatDate(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return '';
    final d = parsed.day.toString().padLeft(2, '0');
    final m = parsed.month.toString().padLeft(2, '0');
    final h = parsed.hour.toString().padLeft(2, '0');
    final min = parsed.minute.toString().padLeft(2, '0');
    return '$d.$m.${parsed.year} · $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final hasFile = entry.imagePath != null &&
        entry.imagePath!.isNotEmpty &&
        File(entry.imagePath!).existsSync();

    final previewColors = <Color>[
      if (entry.lipColorValue != null) Color(entry.lipColorValue!),
      if (entry.blushColorValue != null) Color(entry.blushColorValue!),
      if (entry.eyeshadowColorValue != null) Color(entry.eyeshadowColorValue!),
      if (entry.foundationColorValue != null)
        Color(entry.foundationColorValue!),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.creamSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.creamBorder),
        boxShadow: [
          BoxShadow(
            color: AppTheme.espressoInk.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 78,
              height: 98,
              child: hasFile
                  ? Image.file(
                      File(entry.imagePath!),
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: AppTheme.creamElevated,
                      padding: const EdgeInsets.all(8),
                      child: previewColors.isEmpty
                          ? const Icon(
                              Icons.face_retouching_natural,
                              color: AppTheme.antiqueBronze,
                              size: 30,
                            )
                          : Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              runAlignment: WrapAlignment.center,
                              children: previewColors
                                  .map(
                                    (c) => Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: c,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppTheme.creamSurface,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'serif',
                    color: AppTheme.espressoInk,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (entry.seasonTitle.isNotEmpty) entry.seasonTitle,
                    entry.skinToneLabel,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.antiqueBronze,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (entry.createdAtIso.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    _formatDate(entry.createdAtIso),
                    style: const TextStyle(
                      color: AppTheme.taupeMuted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
                if (entry.appliedHexCodes.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: entry.appliedHexCodes.entries
                        .map(
                          (kv) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.creamElevated,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.creamBorder),
                            ),
                            child: Text(
                              '${kv.key} ${kv.value}',
                              style: const TextStyle(
                                color: AppTheme.espressoInk,
                                fontSize: 9.8,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.heritageEspresso,
                        foregroundColor: AppTheme.ivoryText,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onTryAgain,
                      child: const Text(
                        'Kamerada Dene',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Görünümü sil',
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.taupeMuted,
                        size: 19,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
