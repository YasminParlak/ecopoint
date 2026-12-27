import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/eco_button.dart';
import '../../models/collection_point.dart';
import '../../services/supabase_service.dart';
import '../../services/favorites_service.dart';
import '../../services/auth_service.dart';
import '../../services/settings_service.dart';
import '../map/widgets/point_details_sheet.dart';

class FavoritesScreen extends StatefulWidget {
  final VoidCallback onOpenMap;

  const FavoritesScreen({super.key, required this.onOpenMap});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final FavoritesService _favoritesService = FavoritesService();

  List<CollectionPoint> _favoritePoints = [];
  bool _isLoading = true;
  Position? _pos;

  StreamSubscription? _authSub;
  VoidCallback? _favRevListener;
  VoidCallback? _settingsListener;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadPos();

    // Вход/выход — перезагружаем список (облако <-> локально)
    _authSub = AuthService.instance.authStateChanges.listen((_) {
      _loadFavorites(silent: true);
      _loadPos();
    });

    // Любое изменение избранного (звёздочка на карте, в карточке, sync) — мгновенно
    _favRevListener = () => _loadFavorites(silent: true);
    FavoritesService.revision.addListener(_favRevListener!);

    // Смена единиц расстояния в настройках — перерисовка
    _settingsListener = () {
      if (mounted) setState(() {});
    };
    SettingsService.instance.addListener(_settingsListener!);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    if (_favRevListener != null) {
      FavoritesService.revision.removeListener(_favRevListener!);
    }
    if (_settingsListener != null) {
      SettingsService.instance.removeListener(_settingsListener!);
    }
    super.dispose();
  }

  Future<void> _loadPos() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      if (mounted) setState(() => _pos = p);
    } catch (_) {/* нет позиции — расстояние не показываем */}
  }

  Future<void> _loadFavorites({bool silent = false}) async {
    if (!silent && mounted) setState(() => _isLoading = true);
    try {
      final allPoints = await _supabaseService.getCollectionPoints();
      final favoriteIds = await _favoritesService.getFavoriteIds();
      final favorites =
          allPoints.where((point) => favoriteIds.contains(point.id)).toList();
      if (!mounted) return;
      setState(() {
        _favoritePoints = favorites;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _removeFromFavorites(String pointId) async {
    await _favoritesService.toggleFavorite(pointId);
    // список обновится сам через FavoritesService.revision
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    if (_isLoading) {
      return  Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator(color: Colors.orange)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(AppStrings.tabFavorites, style: AppTextStyles.h2),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: () => _loadFavorites(),
            icon:  Icon(Icons.refresh, color: AppColors.primaryGreen),
          ),
        ],
      ),
      body: _favoritePoints.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () => _loadFavorites(silent: true),
              child: _buildFavoritesList(),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⭐', style: TextStyle(fontSize: 80)),
            const SizedBox(height: 24),
            Text('Список пуст', style: AppTextStyles.h2, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(
              'Нажмите на звездочку в карточке пункта, чтобы добавить его сюда',
              style: AppTextStyles.bodySecondary,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            EcoButton(text: 'Открыть карту', icon: Icons.map, onPressed: widget.onOpenMap),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesList() {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _favoritePoints.length,
      itemBuilder: (context, index) {
        final point = _favoritePoints[index];
        return GestureDetector(
          onTap: () async {
            await showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => PointDetailsSheet(point: point),
            );
            _loadFavorites(silent: true);
            _loadPos();
          },
          child: _buildFavoriteCard(point),
        );
      },
    );
  }

  Widget _buildFavoriteCard(CollectionPoint point) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: point.isOpenNow
                    ? AppColors.success.withValues(alpha: 0.1)
                    : AppColors.textSecondary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                point.isOpenNow ? Icons.store : Icons.store_outlined,
                color: point.isOpenNow ? AppColors.success : AppColors.textSecondary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    point.name,
                    style: AppTextStyles.h3.copyWith(fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    point.address,
                    style: AppTextStyles.bodySecondary.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_pos != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                         Icon(Icons.near_me, size: 14, color: AppColors.primaryGreen),
                        const SizedBox(width: 4),
                        Text(
                          SettingsService.instance.formatDistance(
                            Geolocator.distanceBetween(
                              _pos!.latitude,
                              _pos!.longitude,
                              point.latitude,
                              point.longitude,
                            ),
                          ),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: point.wasteTypes.take(3).map((type) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.chipBackground,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(type, style: AppTextStyles.caption.copyWith(fontSize: 11)),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _removeFromFavorites(point.id),
              icon:  Icon(Icons.star, color: AppColors.accentOrange),
            ),
          ],
        ),
      ),
    );
  }
}