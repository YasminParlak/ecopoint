import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DistanceUnit { km, mi }

class SettingsService extends ChangeNotifier {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  bool notificationsEnabled = true;
  DistanceUnit distanceUnit = DistanceUnit.km;
  bool followCamera = true;
  double routeRecalcThreshold = 50;
  bool offlineCacheEnabled = true;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    notificationsEnabled = p.getBool('set_notifications') ?? true;
    distanceUnit =
        (p.getString('set_unit') ?? 'km') == 'mi' ? DistanceUnit.mi : DistanceUnit.km;
    followCamera = p.getBool('set_follow') ?? true;
    routeRecalcThreshold = p.getDouble('set_threshold') ?? 50;
    offlineCacheEnabled = p.getBool('set_cache') ?? true;
    notifyListeners();
  }

  Future<void> setNotifications(bool v) async {
    notificationsEnabled = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('set_notifications', v);
  }

  Future<void> setUnit(DistanceUnit v) async {
    distanceUnit = v;
    notifyListeners();
    (await SharedPreferences.getInstance())
        .setString('set_unit', v == DistanceUnit.mi ? 'mi' : 'km');
  }

  Future<void> setFollow(bool v) async {
    followCamera = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('set_follow', v);
  }

  Future<void> setThreshold(double v) async {
    routeRecalcThreshold = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setDouble('set_threshold', v);
  }

  Future<void> setCache(bool v) async {
    offlineCacheEnabled = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('set_cache', v);
  }

  Future<void> reset() async {
    notificationsEnabled = true;
    distanceUnit = DistanceUnit.km;
    followCamera = true;
    routeRecalcThreshold = 50;
    offlineCacheEnabled = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove('set_notifications');
    await p.remove('set_unit');
    await p.remove('set_follow');
    await p.remove('set_threshold');
    await p.remove('set_cache');
  }

  String formatDistance(double meters) {
    if (distanceUnit == DistanceUnit.mi) {
      final mi = meters / 1609.344;
      return mi < 0.1 ? '${(meters * 3.28084).round()} фт' : '${mi.toStringAsFixed(1)} ми';
    }
    return meters < 1000 ? '${meters.round()} м' : '${(meters / 1000).toStringAsFixed(1)} км';
  }
}