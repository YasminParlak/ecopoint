import 'package:flutter/material.dart';
import 'visits_service.dart';

class EcoBadge {
  final String id;
  final String title;
  final String desc;
  final IconData icon;
  final bool Function(int total, int distinct, int streak) test;
  const EcoBadge(this.id, this.title, this.desc, this.icon, this.test);
}

class Achievements {
  final int totalVisits;
  final int distinctPoints;
  final int currentStreakWeeks;
  final int bestStreakWeeks;
  final List<EcoBadge> earned;
  final List<EcoBadge> locked;
  const Achievements({
    required this.totalVisits,
    required this.distinctPoints,
    required this.currentStreakWeeks,
    required this.bestStreakWeeks,
    required this.earned,
    required this.locked,
  });
}

class AchievementsService {
  static const List<EcoBadge> badges = [
    EcoBadge('first', 'Первый шаг', '1 посещение', Icons.eco, _t1),
    EcoBadge('five', 'Эко-сосед', '5 посещений', Icons.recycling, _t5),
    EcoBadge('fifteen', 'Хранитель района', '15 посещений', Icons.shield, _t15),
    EcoBadge('thirty', 'Эко-герой', '30 посещений', Icons.emoji_events, _t30),
    EcoBadge('explorer', 'Исследователь', '3 разных пункта', Icons.explore, _d3),
    EcoBadge('mapper', 'Картограф', '6 разных пунктов', Icons.map, _d6),
    EcoBadge('rhythm', 'Месяц в ритме', '4 недели подряд', Icons.local_fire_department, _s4),
  ];

  static bool _t1(int t, int d, int s) => t >= 1;
  static bool _t5(int t, int d, int s) => t >= 5;
  static bool _t15(int t, int d, int s) => t >= 15;
  static bool _t30(int t, int d, int s) => t >= 30;
  static bool _d3(int t, int d, int s) => d >= 3;
  static bool _d6(int t, int d, int s) => d >= 6;
  static bool _s4(int t, int d, int s) => s >= 4;

  static DateTime _weekStart(DateTime d) {
    final x = DateTime(d.year, d.month, d.day);
    return x.subtract(Duration(days: x.weekday - 1));
  }

  Future<Achievements> load() async {
    final visits = await VisitsService().getVisits();
    final total = visits.length;
    final distinct = visits.map((v) => v['point_id']).toSet().length;

    final weeks = <DateTime>{};
    for (final v in visits) {
      final t = DateTime.tryParse(v['visited_at']?.toString() ?? '');
      if (t != null) weeks.add(_weekStart(t.toLocal()));
    }
    final sorted = weeks.toList()..sort();

    int best = 0, run = 0;
    DateTime? prev;
    for (final w in sorted) {
      if (prev != null && w.difference(prev).inDays == 7) {
        run++;
      } else {
        run = 1;
      }
      if (run > best) best = run;
      prev = w;
    }

    var cur = _weekStart(DateTime.now());
    if (!weeks.contains(cur)) cur = cur.subtract(const Duration(days: 7));
    int current = 0;
    while (weeks.contains(cur)) {
      current++;
      cur = cur.subtract(const Duration(days: 7));
    }

    final earned = <EcoBadge>[];
    final locked = <EcoBadge>[];
    for (final b in badges) {
      (b.test(total, distinct, current) ? earned : locked).add(b);
    }

    return Achievements(
      totalVisits: total,
      distinctPoints: distinct,
      currentStreakWeeks: current,
      bestStreakWeeks: best,
      earned: earned,
      locked: locked,
    );
  }
}