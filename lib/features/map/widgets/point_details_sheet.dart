import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../route_screen.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../models/collection_point.dart';
import '../../../services/favorites_service.dart';
import '../../../services/settings_service.dart';
import '../../../services/share_service.dart';

class PointDetailsSheet extends StatefulWidget {
  final CollectionPoint point;

  const PointDetailsSheet({super.key, required this.point});

  @override
  State<PointDetailsSheet> createState() => _PointDetailsSheetState();
}

class _PointDetailsSheetState extends State<PointDetailsSheet> {
  final FavoritesService _favoritesService = FavoritesService();
  bool _isFavorite = false;
  Position? _pos;

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
    _loadPos();
  }

  Future<void> _loadPos() async {
    Position? p;
    try {
      p = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium)
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      try {
        p = await Geolocator.getLastKnownPosition();
      } catch (_) {}
    }
    if (mounted) setState(() => _pos = p);
  }

  Future<void> _checkFavoriteStatus() async {
    final isFav = await _favoritesService.isFavorite(widget.point.id);
    if (mounted) setState(() => _isFavorite = isFav);
  }

  Future<void> _toggleFavorite() async {
    final newState = await _favoritesService.toggleFavorite(widget.point.id);
    if (mounted) {
      setState(() => _isFavorite = newState);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isFavorite ? 'Добавлено в избранное ⭐' : 'Удалено из избранного'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _isFavorite ? AppColors.primaryGreen : AppColors.textSecondary,
        ),
      );
    }
  }

  Future<void> _share() async {
    final copied = await ShareService.sharePoint(widget.point);
    if (copied && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Текст скопирован в буфер обмена'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.accentOrange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final point = widget.point;

    final String statusText;
    final Color statusColor;
    if (point.isOpenNow) {
      statusText = 'ОТКРЫТО СЕЙЧАС';
      statusColor = AppColors.success;
    } else {
      statusText = 'ЗАКРЫТО';
      statusColor = AppColors.error;
    }

    final now = DateTime.now();
    final idx = now.weekday - 1;
    String todaySchedule = 'Выходной';
    if (point.openHours.length == 7 && point.closeHours.length == 7) {
      final open = point.openHours[idx];
      final close = point.closeHours[idx];
      if (open != null && close != null) {
        if (open == 0 && close == 0) {
          todaySchedule = 'Круглосуточно';
        } else {
          todaySchedule =
              'с ${open.toString().padLeft(2, '0')}:00 до ${close.toString().padLeft(2, '0')}:00';
        }
      }
    }

    final dist = _pos == null
        ? null
        : Geolocator.distanceBetween(
            _pos!.latitude, _pos!.longitude, point.latitude, point.longitude);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  point.name,
                  style: AppTextStyles.h3.copyWith(fontSize: 20),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.share, color: AppColors.textSecondary, size: 22),
                onPressed: _share,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  _isFavorite ? Icons.star : Icons.star_border,
                  color: _isFavorite ? AppColors.accentOrange : AppColors.textSecondary,
                  size: 28,
                ),
                onPressed: _toggleFavorite,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: AppTextStyles.caption.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (dist != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.chipBackground,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.near_me, size: 14, color: AppColors.primaryGreen),
                      const SizedBox(width: 4),
                      Text(
                        '${SettingsService.instance.formatDistance(dist)} по прямой',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.location_on_outlined, size: 18, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 4),
              Expanded(child: Text(point.address, style: AppTextStyles.bodySecondary)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.access_time, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Сегодня: $todaySchedule',
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w500, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Принимают:', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: point.wasteTypes
                .map((type) => Chip(
                      label: Text(type, style: AppTextStyles.caption),
                      backgroundColor: AppColors.chipBackground,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ))
                .toList(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => RouteScreen(point: point)),
                );
              },
              icon: const Icon(Icons.directions, color: Colors.white),
              label: const Text('Построить маршрут'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}