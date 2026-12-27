import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../../services/achievements_service.dart';
import '../../services/visits_service.dart';

class AchievementsSection extends StatefulWidget {
  const AchievementsSection({super.key});

  @override
  State<AchievementsSection> createState() => _AchievementsSectionState();
}

class _AchievementsSectionState extends State<AchievementsSection> {
  Achievements? _a;
  VoidCallback? _listener;

  @override
  void initState() {
    super.initState();
    _load();
    _listener = () => _load();
    VisitsService.revision.addListener(_listener!);
  }

  @override
  void dispose() {
    if (_listener != null) VisitsService.revision.removeListener(_listener!);
    super.dispose();
  }

  Future<void> _load() async {
    final a = await AchievementsService().load();
    if (mounted) setState(() => _a = a);
  }

  void _showBadge(EcoBadge b, bool earned) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(b.icon, color: earned ? AppColors.primaryGreen : AppColors.textSecondary, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(b.title, style: AppTextStyles.h3.copyWith(fontSize: 18))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(b.desc, style: AppTextStyles.bodySecondary),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: earned
                    ? AppColors.primaryGreen.withValues(alpha: 0.12)
                    : AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: earned ? AppColors.primaryGreen : AppColors.divider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(earned ? Icons.check_circle : Icons.lock_outline,
                      size: 16, color: earned ? AppColors.primaryGreen : AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    earned ? 'Получено' : 'Ещё не получено',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: earned ? AppColors.primaryGreen : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно')),
        ],
      ),
    );
  }

  Widget _badgeSquare(EcoBadge b, bool earned) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _showBadge(b, earned),
      child: Opacity(
        opacity: earned ? 1 : 0.5,
        child: Container(
          decoration: BoxDecoration(
            color: earned ? AppColors.primaryGreen.withValues(alpha: 0.12) : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: earned ? AppColors.primaryGreen : AppColors.divider),
          ),
          child: Stack(
            children: [
              Center(
                child: Icon(
                  b.icon,
                  size: 28,
                  color: earned ? AppColors.primaryGreen : AppColors.textSecondary,
                ),
              ),
              if (earned)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration:  BoxDecoration(color: AppColors.primaryGreen, shape: BoxShape.circle),
                    child: const Icon(Icons.check, size: 10, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final a = _a;
    if (a == null) return const SizedBox.shrink();
    final earnedIds = a.earned.map((e) => e.id).toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Достижения', style: AppTextStyles.h3),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
               Icon(Icons.local_fire_department, color: AppColors.accentOrange, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${a.currentStreakWeeks} нед. подряд', style: AppTextStyles.h3.copyWith(fontSize: 18)),
                    const SizedBox(height: 2),
                    Text('Лучшая серия: ${a.bestStreakWeeks} нед. · ${a.distinctPoints} пунктов', style: AppTextStyles.caption),
                  ],
                ),
              ),
              Text('${a.earned.length}/${AchievementsService.badges.length}', style: AppTextStyles.h3.copyWith(color: AppColors.primaryGreen)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 4,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1,
          children: [
            for (final b in AchievementsService.badges) _badgeSquare(b, earnedIds.contains(b.id)),
          ],
        ),
      ],
    );
  }
}