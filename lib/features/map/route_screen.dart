import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:yandex_mapkit/yandex_mapkit.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../models/collection_point.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../services/settings_service.dart';
import '../../services/share_service.dart';

class RouteScreen extends StatefulWidget {
  final CollectionPoint point;

  const RouteScreen({super.key, required this.point});

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  Position? _userPosition;
  bool _isLoading = true;
  bool _rebuilding = false;
  String? _error;

  List<MapObject> _mapObjects = [];
  YandexMapController? _mapController;
  StreamSubscription<Position>? _positionStream;
  VoidCallback? _settingsListener;

  double _distanceM = 0;
  double _durationS = 0;
  bool _osrmWorked = false;

  double get _routeUpdateThreshold => SettingsService.instance.routeRecalcThreshold;

  bool get _arrived =>
      _userPosition != null &&
      Geolocator.distanceBetween(
            _userPosition!.latitude,
            _userPosition!.longitude,
            widget.point.latitude,
            widget.point.longitude,
          ) <
          60;

  @override
  void initState() {
    super.initState();
    _settingsListener = () {
      if (mounted) setState(() {});
    };
    SettingsService.instance.addListener(_settingsListener!);
    _buildSmartRoute();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    if (_settingsListener != null) {
      SettingsService.instance.removeListener(_settingsListener!);
    }
    super.dispose();
  }

  Future<bool> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        setState(() {
          _error = 'Включите геолокацию (GPS) в настройках телефона';
          _isLoading = false;
        });
      }
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        setState(() {
          _error = 'Нет доступа к геолокации. Разрешите его в настройках приложения';
          _isLoading = false;
        });
      }
      return false;
    }
    return true;
  }

  void _startPositionTracking() {
    _positionStream?.cancel();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
        intervalDuration: const Duration(seconds: 5),
      ),
    ).listen(_onUserPositionChanged);
  }

  Future<void> _onUserPositionChanged(Position newPosition) async {
    if (!mounted) return;
    final oldPosition = _userPosition;
    _userPosition = newPosition;

    _updateUserMarker();

    if (oldPosition != null) {
      final moved = Geolocator.distanceBetween(
        oldPosition.latitude,
        oldPosition.longitude,
        newPosition.latitude,
        newPosition.longitude,
      );
      if (moved > _routeUpdateThreshold) {
        await _rebuildRoute();
      }
    }

    _followUser();
    if (mounted) setState(() {});
  }

  void _updateUserMarker() {
    if (_userPosition == null) return;
    setState(() {
      _mapObjects.removeWhere((obj) => obj.mapId.value == 'user_marker');
      _mapObjects.add(
        PlacemarkMapObject(
          mapId: const MapObjectId('user_marker'),
          point: Point(
            latitude: _userPosition!.latitude,
            longitude: _userPosition!.longitude,
          ),
          icon: PlacemarkIcon.single(
            PlacemarkIconStyle(
              image: BitmapDescriptor.fromAssetImage('assets/icons/user_marker.png'),
              scale: 0.4,
            ),
          ),
        ),
      );
    });
  }

  void _followUser() {
    if (!SettingsService.instance.followCamera) return;
    if (_userPosition == null || _mapController == null) return;
    _mapController!.moveCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: Point(
            latitude: _userPosition!.latitude,
            longitude: _userPosition!.longitude,
          ),
          zoom: 15,
        ),
      ),
      animation: const MapAnimation(type: MapAnimationType.smooth, duration: 1),
    );
  }

  PolylineMapObject _line(List<Point> points) => PolylineMapObject(
        mapId: const MapObjectId('route_line'),
        polyline: Polyline(points: points),
        strokeColor: AppColors.primaryGreen,
        strokeWidth: 6.0,
      );

  void _applyStraightFallback() {
    _osrmWorked = false;
    _distanceM = Geolocator.distanceBetween(
      _userPosition!.latitude,
      _userPosition!.longitude,
      widget.point.latitude,
      widget.point.longitude,
    );
    _durationS = _distanceM / 13.9;
    _mapObjects.removeWhere((obj) => obj.mapId.value == 'route_line');
    _mapObjects.add(_line([
      Point(latitude: _userPosition!.latitude, longitude: _userPosition!.longitude),
      Point(latitude: widget.point.latitude, longitude: widget.point.longitude),
    ]));
  }

  Future<void> _rebuildRoute() async {
    if (_userPosition == null || _rebuilding) return;
    setState(() => _rebuilding = true);

    final start = '${_userPosition!.longitude},${_userPosition!.latitude}';
    final end = '${widget.point.longitude},${widget.point.latitude}';
    final url = Uri.parse(
      'http://router.project-osrm.org/route/v1/driving/$start;$end?overview=full&geometries=geojson',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == 'Ok' && data['routes'].isNotEmpty) {
          final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
          final routePoints = coordinates.map<Point>((coord) {
            final list = coord as List;
            return Point(
              latitude: (list[1] as num).toDouble(),
              longitude: (list[0] as num).toDouble(),
            );
          }).toList();
          if (!mounted) return;
          setState(() {
            _osrmWorked = true;
            _distanceM = (data['routes'][0]['distance'] as num).toDouble();
            _durationS = (data['routes'][0]['duration'] as num).toDouble();
            _mapObjects.removeWhere((obj) => obj.mapId.value == 'route_line');
            _mapObjects.add(_line(routePoints));
            _rebuilding = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('OSRM rebuild failed: $e');
    }

    if (!mounted) return;
    setState(() {
      _applyStraightFallback();
      _rebuilding = false;
    });
  }

  Future<void> _buildSmartRoute() async {
    try {
      final hasPermission = await _ensureLocationPermission();
      if (!hasPermission) return;

      _userPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final start = '${_userPosition!.longitude},${_userPosition!.latitude}';
      final end = '${widget.point.longitude},${widget.point.latitude}';
      final url = Uri.parse(
        'http://router.project-osrm.org/route/v1/driving/$start;$end?overview=full&geometries=geojson',
      );

      List<Point> routePoints = [];
      bool osrmWorked = false;

      try {
        final response = await http.get(url).timeout(const Duration(seconds: 10));
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['code'] == 'Ok' && data['routes'].isNotEmpty) {
            final coordinates = data['routes'][0]['geometry']['coordinates'] as List;
            routePoints = coordinates.map<Point>((coord) {
              final list = coord as List;
              return Point(
                latitude: (list[1] as num).toDouble(),
                longitude: (list[0] as num).toDouble(),
              );
            }).toList();
            _distanceM = (data['routes'][0]['distance'] as num).toDouble();
            _durationS = (data['routes'][0]['duration'] as num).toDouble();
            osrmWorked = true;
          }
        }
      } catch (e) {
        debugPrint('OSRM failed, using straight line: $e');
      }

      if (!mounted) return;
      setState(() {
        _osrmWorked = osrmWorked;
        if (!osrmWorked || routePoints.isEmpty) {
          _applyStraightFallback();
          routePoints = [
            Point(latitude: _userPosition!.latitude, longitude: _userPosition!.longitude),
            Point(latitude: widget.point.latitude, longitude: widget.point.longitude),
          ];
        }
        _mapObjects = [
          _line(routePoints),
          PlacemarkMapObject(
            mapId: const MapObjectId('destination_marker'),
            point: Point(latitude: widget.point.latitude, longitude: widget.point.longitude),
            icon: PlacemarkIcon.single(
              PlacemarkIconStyle(
                image: BitmapDescriptor.fromAssetImage(
                  widget.point.isOpenNow
                      ? 'assets/icons/marker_green.png'
                      : 'assets/icons/marker_red.png',
                ),
                scale: 0.4,
              ),
            ),
          ),
          PlacemarkMapObject(
            mapId: const MapObjectId('user_marker'),
            point: Point(latitude: _userPosition!.latitude, longitude: _userPosition!.longitude),
            icon: PlacemarkIcon.single(
              PlacemarkIconStyle(
                image: BitmapDescriptor.fromAssetImage('assets/icons/user_marker.png'),
                scale: 0.4,
              ),
            ),
          ),
        ];
        _isLoading = false;
      });

      Future.delayed(const Duration(milliseconds: 500), () {
        if (_mapController != null && mounted) {
          _fitCameraToRoute(routePoints);
        }
      });

      _startPositionTracking();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _fitCameraToRoute(List<Point> points) {
    if (points.isEmpty || _mapController == null) return;

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLon = points.first.longitude;
    double maxLon = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLon) minLon = p.longitude;
      if (p.longitude > maxLon) maxLon = p.longitude;
    }

    final centerLat = (minLat + maxLat) / 2;
    final centerLon = (minLon + maxLon) / 2;
    final latDiff = maxLat - minLat;
    final lonDiff = maxLon - minLon;
    final maxDiff = latDiff > lonDiff ? latDiff : lonDiff;

    double zoom;
    if (maxDiff < 0.01) {
      zoom = 15;
    } else if (maxDiff < 0.03) {
      zoom = 13;
    } else if (maxDiff < 0.08) {
      zoom = 12;
    } else if (maxDiff < 0.2) {
      zoom = 11;
    } else {
      zoom = 10;
    }

    _mapController!.moveCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: Point(latitude: centerLat, longitude: centerLon), zoom: zoom),
      ),
      animation: const MapAnimation(type: MapAnimationType.smooth, duration: 1),
    );
  }

  void _centerOnMe() {
    if (_userPosition == null) return;
    _mapController?.moveCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: Point(latitude: _userPosition!.latitude, longitude: _userPosition!.longitude),
          zoom: 16,
        ),
      ),
      animation: const MapAnimation(type: MapAnimationType.smooth, duration: 0.5),
    );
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

  Widget _statusChip() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: (widget.point.isOpenNow ? AppColors.success : AppColors.error)
              .withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          widget.point.isOpenNow ? 'ОТКРЫТО' : 'ЗАКРЫТО',
          style: AppTextStyles.caption.copyWith(
            color: widget.point.isOpenNow ? AppColors.success : AppColors.error,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final mins = (_durationS / 60).round();
    final follow = SettingsService.instance.followCamera;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Маршрут до "${widget.point.name}"',
          style: AppTextStyles.h3,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.accentOrange),
                  const SizedBox(height: 16),
                  Text('Строим маршрут…', style: AppTextStyles.bodySecondary),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: AppColors.error),
                          const SizedBox(height: 16),
                          Text(_error!, textAlign: TextAlign.center, style: AppTextStyles.bodySecondary),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _buildSmartRoute,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Повторить'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : Stack(
                  children: [
                    YandexMap(
                      onMapCreated: (controller) {
                        _mapController = controller;
                        if (_userPosition != null && _mapObjects.isNotEmpty) {
                          final routeLine = _mapObjects.whereType<PolylineMapObject>().firstOrNull;
                          if (routeLine != null && routeLine.polyline.points.isNotEmpty) {
                            _fitCameraToRoute(routeLine.polyline.points);
                          }
                        }
                      },
                      mapObjects: _mapObjects,
                    ),
                    if (_rebuilding || _arrived)
                      Positioned(
                        top: 12,
                        left: 16,
                        right: 16,
                        child: Center(
                          child: Material(
                            color: _rebuilding ? AppColors.surface : AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(20),
                            elevation: 6,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_rebuilding) ...[
                                    SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Пересчитываю маршрут…',
                                      style: AppTextStyles.caption.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ] else ...[
                                    const Icon(Icons.eco, size: 16, color: Colors.white),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Вы у пункта 🌱',
                                      style: AppTextStyles.caption.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 16,
                      bottom: 272,
                      child: FloatingActionButton(
                        mini: true,
                        heroTag: 'follow_toggle',
                        backgroundColor: follow ? AppColors.primaryGreen : AppColors.surface,
                        onPressed: () => SettingsService.instance.setFollow(!follow),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            follow ? Icons.my_location : Icons.location_searching,
                            key: ValueKey<bool>(follow),
                            color: follow ? Colors.white : AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: 220,
                      child: FloatingActionButton(
                        mini: true,
                        heroTag: 'center_me',
                        backgroundColor: AppColors.surface,
                        onPressed: _centerOnMe,
                        child: Icon(Icons.center_focus_strong, color: AppColors.primaryGreen),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, child) => Transform.translate(
                          offset: Offset(0, (1 - v) * 48),
                          child: Opacity(opacity: v, child: child),
                        ),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 10,
                                offset: const Offset(0, -2),
                              ),
                            ],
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
                              const SizedBox(height: 14),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.point.name,
                                      style: AppTextStyles.h3.copyWith(fontSize: 18),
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
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _statusChip(),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.route, size: 16, color: AppColors.primaryGreen),
                                      const SizedBox(width: 4),
                                      Text(
                                        SettingsService.instance.formatDistance(_distanceM),
                                        style: AppTextStyles.body.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryGreen,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _osrmWorked ? 'по дороге' : 'по прямой',
                                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.schedule, size: 16, color: AppColors.textSecondary),
                                      const SizedBox(width: 4),
                                      Text('~$mins мин', style: AppTextStyles.bodySecondary),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(widget.point.address, style: AppTextStyles.bodySecondary),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton.icon(
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                                  label: const Text('Вернуться к карте'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}