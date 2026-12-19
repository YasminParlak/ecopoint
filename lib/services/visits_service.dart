import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class VisitsService {
  static const String _key = 'local_visits';
  static const Duration cooldown = Duration(hours: 12);

  /// Ревизия: профиль обновляет счётчик мгновенно
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  final SupabaseClient _client = Supabase.instance.client;
  final AuthService _auth = AuthService.instance;

  Future<List<Map<String, dynamic>>> _local() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_key);
    if (s == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(s));
  }

  Future<void> _saveLocal(List<Map<String, dynamic>> rows) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(rows));
  }

  Future<List<Map<String, dynamic>>> getVisits() async {
    if (_auth.isLoggedIn) {
      try {
        final rows = await _client.from('visits').select('point_id, visited_at');
        final list = rows
            .map((r) => {
                  'point_id': r['point_id'] as String,
                  'visited_at': r['visited_at'] as String,
                })
            .toList();
        await _saveLocal(list);
        return list;
      } catch (_) {
        return _local();
      }
    }
    return _local();
  }

  Future<int> count() async => (await getVisits()).length;

  /// Кулдаун 12 ч на пункт — стояние рядом не накручивает счётчик
  Future<bool> canCheckIn(String pointId) async {
    final rows = await getVisits();
    final now = DateTime.now();
    for (final r in rows) {
      if (r['point_id'] == pointId) {
        final t = DateTime.tryParse(r['visited_at']?.toString() ?? '');
        if (t != null && now.difference(t) < cooldown) return false;
      }
    }
    return true;
  }

  Future<bool> checkIn(String pointId) async {
    if (!await canCheckIn(pointId)) return false;
    final row = {
      'point_id': pointId,
      'visited_at': DateTime.now().toUtc().toIso8601String(),
    };
    final local = await _local();
    local.add(row);
    await _saveLocal(local);

    if (_auth.isLoggedIn) {
      try {
        await _client.from('visits').upsert({
          'user_id': _auth.currentUser!.id,
          'point_id': pointId,
          'visited_at': row['visited_at'],
        }, onConflict: 'user_id,point_id,visited_at');
      } catch (_) {/* офлайн: локально уже записано, синх при входе/сети */}
    }
    revision.value++;
    return true;
  }

  Future<void> syncOnLogin() async {
    if (!_auth.isLoggedIn) return;
    final local = await _local();
    if (local.isNotEmpty) {
      try {
        await _client.from('visits').upsert(
              local
                  .map((r) => {
                        'user_id': _auth.currentUser!.id,
                        'point_id': r['point_id'],
                        'visited_at': r['visited_at'],
                      })
                  .toList(),
              onConflict: 'user_id,point_id,visited_at',
            );
      } catch (_) {}
    }
    try {
      final rows = await _client.from('visits').select('point_id, visited_at');
      await _saveLocal(rows
          .map((r) => {
                'point_id': r['point_id'] as String,
                'visited_at': r['visited_at'] as String,
              })
          .toList());
    } catch (_) {}
    revision.value++;
  }

  Future<void> clearLocalOnLogout() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
    revision.value++;
  }
}