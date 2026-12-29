import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/saved_look_entry.dart';
import '../models/shopping_list_item.dart';
import 'backend_api_service.dart';

/// Favori stiller, Alışveriş Listem, Lookbook kayıtları ve canlı Python backend
/// URL ayarını cihaz hafızasında kalıcı olarak saklayan servis.
///
/// Birim/widget testlerinde platform kanalı mevcut olmadığında tüm işlemler
/// güvenli biçimde (try/catch) sessizce geçer.
class LocalStorageService {
  const LocalStorageService._();

  static const String _keyShoppingList = 'shopping_list_v1';
  static const String _keyFavorites = 'favorite_presets_v1';
  static const String _keyLookbook = 'lookbook_entries_v1';
  static const String _keyBackendUrl = 'backend_base_url_v1';

  static SharedPreferences? _prefs;
  static bool _initialized = false;

  /// Uygulama genelinde paylaşılan kalıcı favori hazır stil ID kümesi.
  static final ValueNotifier<Set<String>> favoritePresetsNotifier =
      ValueNotifier<Set<String>>({'preset_natural'});

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      final prefs = _prefs;
      if (prefs == null) return;

      // 1) Alışveriş listesini geri yükle
      final rawShopping = prefs.getString(_keyShoppingList);
      if (rawShopping != null && rawShopping.isNotEmpty) {
        final decoded = jsonDecode(rawShopping);
        if (decoded is List) {
          final loaded = <ShoppingListItem>[];
          for (final entry in decoded) {
            if (entry is Map) {
              loaded.add(
                ShoppingListItem.fromJson(Map<String, dynamic>.from(entry)),
              );
            }
          }
          globalShoppingList.loadItems(loaded);
        }
      }

      // 2) Favori stilleri geri yükle
      final savedFavs = prefs.getStringList(_keyFavorites);
      if (savedFavs != null) {
        favoritePresetsNotifier.value = Set<String>.from(savedFavs);
      }

      // 3) Lookbook kayıtlarını geri yükle
      final rawLookbook = prefs.getString(_keyLookbook);
      if (rawLookbook != null && rawLookbook.isNotEmpty) {
        final decoded = jsonDecode(rawLookbook);
        if (decoded is List) {
          globalLookbook.loadFromJsonList(decoded);
        }
      }

      // 4) Backend sunucu URL'ini geri yükle
      final savedUrl = prefs.getString(_keyBackendUrl);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        BackendApiService.activeBaseUrl = savedUrl.trim();
      }
    } catch (_) {
      // Test ortamı veya platform kanalı erişilemiyorsa varsayılanlarla devam et.
    }

    globalShoppingList.onChanged = () {
      saveShoppingList(globalShoppingList.items);
    };
    globalLookbook.onChanged = () {
      saveLookbook(globalLookbook.items);
    };
  }

  static Future<void> saveShoppingList(List<ShoppingListItem> items) async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        items.map((e) => e.toJson()).toList(growable: false),
      );
      await prefs.setString(_keyShoppingList, encoded);
    } catch (_) {}
  }

  static Future<void> saveFavorites(Set<String> ids) async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.setStringList(_keyFavorites, ids.toList(growable: false));
    } catch (_) {}
  }

  static void toggleFavoritePreset(String presetId) {
    final next = Set<String>.from(favoritePresetsNotifier.value);
    if (next.contains(presetId)) {
      next.remove(presetId);
    } else {
      next.add(presetId);
    }
    favoritePresetsNotifier.value = next;
    saveFavorites(next);
  }

  static Future<void> saveLookbook(List<SavedLookEntry> items) async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        items.map((e) => e.toJson()).toList(growable: false),
      );
      await prefs.setString(_keyLookbook, encoded);
    } catch (_) {}
  }

  static Future<void> saveBackendBaseUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return;
    BackendApiService.activeBaseUrl = cleaned;
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.setString(_keyBackendUrl, cleaned);
    } catch (_) {}
  }
}
