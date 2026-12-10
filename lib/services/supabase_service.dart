import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/collection_point.dart';
import 'settings_service.dart';

class SupabaseService {
  static const String _cacheKey = 'cached_collection_points';
  static const String _cacheTimeKey = 'cached_collection_points_time';

  final SupabaseClient _client = Supabase.instance.client;
  bool lastFetchFromCache = false;

  Future<List<CollectionPoint>> getCollectionPoints() async {
    final cacheOn = SettingsService.instance.offlineCacheEnabled;
    try {
      final response = await _client.from('collection_points').select('*');
      final list = List<Map<String, dynamic>>.from(response);
      lastFetchFromCache = false;
      if (cacheOn) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(list));
        await prefs.setInt(_cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
      }
      return list.map((j) => CollectionPoint.fromMap(j)).toList();
    } catch (e) {
      debugPrint('🌐 Network failed, cacheOn=$cacheOn: $e');
      if (cacheOn) {
        final prefs = await SharedPreferences.getInstance();
        final cached = prefs.getString(_cacheKey);
        if (cached != null) {
          lastFetchFromCache = true;
          final list = List<Map<String, dynamic>>.from(jsonDecode(cached));
          return list.map((j) => CollectionPoint.fromMap(j)).toList();
        }
      }
      rethrow;
    }
  }

  Future<DateTime?> cacheUpdatedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_cacheTimeKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    await prefs.remove(_cacheTimeKey);
  }
}