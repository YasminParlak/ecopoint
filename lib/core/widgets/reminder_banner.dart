import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../constants/colors.dart';
import '../../models/collection_point.dart';
import '../../services/settings_service.dart';
import '../../services/supabase_service.dart';
import '../../services/favorites_service.dart';

class ReminderBanner extends StatefulWidget {
  final Widget child;
  const ReminderBanner({super.key, required this.child});

  @override
  State<ReminderBanner> createState() => _ReminderBannerState();
}

class _ReminderBannerState extends State<ReminderBanner> {
  String? _message;
  bool _dismissed = false;
  Timer? _hideTimer;
  VoidCallback? _listener;

  @override
  void initState() {
    super.initState();
    _check();
    _listener = () {
      if (SettingsService.instance.notificationsEnabled && !_dismissed) _check();
    };
    SettingsService.instance.addListener(_listener!);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    if (_listener != null) SettingsService.instance.removeListener(_listener!);
    super.dispose();
  }

  Future<void> _check() async {
    if (!SettingsService.instance.notificationsEnabled) return;
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos == null) return;
      final points = await SupabaseService().getCollectionPoints();
      final favIds = await FavoritesService().getFavoriteIds();
      CollectionPoint? best;
      double bestD = double.infinity;
      for (final p in points) {
        if (!favIds.contains(p.id) || !p.isOpenNow) continue;
        final d = Geolocator.distanceBetween(
            pos.latitude, pos.longitude, p.latitude, p.longitude);
        if (d < bestD) {
          bestD = d;
          best = p;
        }
      }
      if (best != null && bestD <= 3000 && mounted) {
        setState(() {
          _message =
              'Рядом открыт пункт: ${best!.name} · ${SettingsService.instance.formatDistance(bestD)}';
          _dismissed = false;
        });
        _hideTimer?.cancel();
        _hideTimer = Timer(const Duration(seconds: 8), () {
          if (mounted) setState(() => _dismissed = true);
        });
      }
    } catch (_) {/* нет сети/позиции — баннер не показываем */}
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return ListenableBuilder(
      listenable: SettingsService.instance,
      builder: (context, _) {
        if (!SettingsService.instance.notificationsEnabled ||
            _message == null ||
            _dismissed) {
          return widget.child;
        }
        return Stack(
          children: [
            widget.child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Material(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(14),
                    elevation: 6,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active, color: Colors.white, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _message!,
                              style: const TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => _dismissed = true),
                            icon: const Icon(Icons.close, color: Colors.white, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}