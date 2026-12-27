import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/collection_point.dart';

class ShareService {
  static String buildText(CollectionPoint p) {
    final now = DateTime.now();
    final idx = now.weekday - 1;
    String schedule = 'Выходной';
    if (p.openHours.length == 7 && p.closeHours.length == 7) {
      final o = p.openHours[idx];
      final c = p.closeHours[idx];
      if (o != null && c != null) {
        schedule = (o == 0 && c == 0)
            ? 'Круглосуточно'
            : 'с ${o.toString().padLeft(2, '0')}:00 до ${c.toString().padLeft(2, '0')}:00';
      }
    }
    final link = 'https://yandex.ru/maps/?text=${p.latitude},${p.longitude}';
    return '♻️ EcoPoint — пункт приёма вторсырья\n'
        '📍 ${p.name}\n'
        '${p.address}\n'
        '${p.isOpenNow ? '🟢 Открыто сейчас' : '🔴 Закрыто'} · 🕒 Сегодня: $schedule\n'
        '🗂 Принимают: ${p.wasteTypes.join(', ')}\n'
        '🗺️ $link\n'
        'Найдено в EcoPoint 🌱';
  }

  /// true = системное меню недоступно, текст скопирован в буфер
  static Future<bool> sharePoint(CollectionPoint p) async {
    final text = buildText(p);
    try {
      final result = await Share.share(text, subject: 'EcoPoint: ${p.name}');
      if (result.status == ShareResultStatus.unavailable) {
        await Clipboard.setData(ClipboardData(text: text));
        return true;
      }
      return false;
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    }
  }
}