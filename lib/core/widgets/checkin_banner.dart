import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../constants/colors.dart';
import '../../models/collection_point.dart';
import '../../services/supabase_service.dart';
import '../../services/visits_service.dart';

class CheckInBanner extends StatefulWidget {
  final Widget child;
  const CheckInBanner({super.key, required this.child});

  @override
  State<CheckInBanner> createState() => _CheckInBannerState();
}

class _CheckInBannerState extends State<CheckInBanner> {
  static const double _radiusM = 100;
  static const Duration _dwell = Duration(seconds: 20);

  StreamSubscription<Position>? _posSub;
  AppLifecycleListener? _lifecycle;
  List<CollectionPoint> _points = [];

  String? _candidateId;
  DateTime? _candidateSince;
  CollectionPoint? _offer;
  bool _success = false;
  Timer? _successTimer;
  final Set<String> _dismissed = {};

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: _start,
      onInactive: _stop,
      onPause: _stop,
    );
    _start();
  }

  @override
  void dispose() {
    _stop();
    _lifecycle?.dispose();
    _successTimer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      _points = await SupabaseService().getCollectionPoints();
    } catch (_) {
      _points = [];
    }
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
    _posSub ??= Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 25,
      ),
    ).listen(_onPos);
  }

  void _stop() {
    _posSub?.cancel();
    _posSub = null;
    _candidateId = null;
    _candidateSince = null;
    if (mounted) setState(() => _offer = null);
  }

  Future<void> _onPos(Position pos) async {
    CollectionPoint? near;
    double best = _radiusM + 1;
    for (final p in _points) {
      final d = Geolocator.distanceBetween(pos.latitude, pos.longitude, p.latitude, p.longitude);
      if (d <= _radiusM && d < best) {
        best = d;
        near = p;
      }
    }
    if (near == null) {
      if (_candidateId != null || _offer != null) {
        setState(() {
          _candidateId = null;
          _candidateSince = null;
          _offer = null;
        });
      }
      return;
    }
    if (_dismissed.contains(near.id)) return;
    if (_candidateId != near.id) {
      _candidateId = near.id;
      _candidateSince = DateTime.now();
      return;
    }
    if (DateTime.now().difference(_candidateSince!) < _dwell) return;
    if (_offer?.id == near.id) return;
    if (!await VisitsService().canCheckIn(near.id)) {
      _dismissed.add(near.id);
      return;
    }
    if (mounted) setState(() => _offer = near);
  }

  Future<void> _confirm() async {
    final point = _offer;
    if (point == null) return;
    final ok = await VisitsService().checkIn(point.id);
    _dismissed.add(point.id);
    if (!mounted) return;
    setState(() {
      _offer = null;
      _success = ok;
    });
    if (ok) {
      _successTimer?.cancel();
      _successTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _success = false);
      });
    }
  }

  void _dismiss() {
    if (_offer != null) _dismissed.add(_offer!.id);
    setState(() => _offer = null);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Stack(
      children: [
        widget.child,
        if (_offer != null || _success)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: _success
                    ? Material(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(14),
                        elevation: 6,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Icon(Icons.eco, color: Colors.white),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '+1 посещение 🌱 Спасибо, что сдаёте вторсырьё!',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        elevation: 8,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                               Icon(Icons.place, color: AppColors.primaryGreen),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Вы рядом: ${_offer!.name}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                     Text('Отметить посещение?', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: _confirm,
                                child:  Text('Отметить', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.w700)),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: _dismiss,
                                icon:  Icon(Icons.close, size: 18, color: AppColors.textSecondary),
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
  }
}