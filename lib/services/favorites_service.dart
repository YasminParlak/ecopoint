import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class FavoritesService {
  static const String _key = 'favorite_point_ids';

  /// Общая ревизия избранного: экраны подписываются и обновляются без опроса
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  final SupabaseClient _client = Supabase.instance.client;
  final AuthService _auth = AuthService.instance;

  void _bump() => revision.value++;

  Future<List<String>> getFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    if (_auth.isLoggedIn) {
      try {
        final rows = await _client.from('favorites').select('point_id');
        final ids = rows.map((r) => r['point_id'] as String).toList();
        await prefs.setStringList(_key, ids);
        return ids;
      } catch (_) {
        return prefs.getStringList(_key) ?? [];
      }
    }
    return prefs.getStringList(_key) ?? [];
  }

  Future<bool> toggleFavorite(String pointId) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = List<String>.from(await getFavoriteIds());
    final nowFavorite = !favorites.contains(pointId);
    if (nowFavorite) {
      favorites.add(pointId);
    } else {
      favorites.remove(pointId);
    }
    await prefs.setStringList(_key, favorites);

    if (_auth.isLoggedIn) {
      try {
        if (nowFavorite) {
          await _client.from('favorites').upsert({
            'user_id': _auth.currentUser!.id,
            'point_id': pointId,
          });
        } else {
          await _client
              .from('favorites')
              .delete()
              .eq('user_id', _auth.currentUser!.id)
              .eq('point_id', pointId);
        }
      } catch (_) {}
    }
    _bump();
    return nowFavorite;
  }

  Future<bool> isFavorite(String pointId) async =>
      (await getFavoriteIds()).contains(pointId);

  Future<void> syncOnLogin() async {
    if (!_auth.isLoggedIn) return;
    final prefs = await SharedPreferences.getInstance();
    final local = prefs.getStringList(_key) ?? [];
    if (local.isNotEmpty) {
      final rows = local
          .map((id) => {'user_id': _auth.currentUser!.id, 'point_id': id})
          .toList();
      try {
        await _client.from('favorites').upsert(rows);
      } catch (_) {}
    }
    try {
      final rows = await _client.from('favorites').select('point_id');
      final ids = rows.map((r) => r['point_id'] as String).toList();
      await prefs.setStringList(_key, ids);
    } catch (_) {}
    _bump();
  }

  Future<void> clearLocalOnLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    _bump();
  }
}