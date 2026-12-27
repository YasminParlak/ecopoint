import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/constants/theme_controller.dart';
import '../../core/widgets/eco_button.dart';
import '../../services/settings_service.dart';
import '../../services/auth_service.dart';
import '../../services/supabase_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _s = SettingsService.instance;

  Future<void> _editName() async {
    final current = await AuthService.instance.loadDisplayName();
    final controller = TextEditingController(text: current ?? '');
    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Имя профиля', style: AppTextStyles.h3),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Отображаемое имя'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Сохранить')),
        ],
      ),
    );
    if (saved == true && controller.text.trim().isNotEmpty) {
      await AuthService.instance.updateDisplayName(controller.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Имя обновлено'), backgroundColor: AppColors.primaryGreen),
        );
      }
    }
  }

  Future<void> _clearCache() async {
    await SupabaseService().clearCache();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Кэш очищен'), backgroundColor: AppColors.accentOrange),
      );
    }
    setState(() {});
  }

  Future<void> _feedback() async {
    final uri = Uri.parse('mailto:yasminaparlak@yandex.ru?subject=EcoPoint%20feedback');
    final ok = await launchUrl(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Не удалось открыть почтовый клиент'), backgroundColor: AppColors.error),
      );
    }
  }

  void _privacy() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Политика конфиденциальности', style: AppTextStyles.h3),
        content: SingleChildScrollView(
          child: Text(
            'EcoPoint хранит только необходимые данные: email и имя профиля (Supabase Auth), '
            'список избранных пунктов, посещения и настройки приложения. Геолокация используется '
            'исключительно для построения маршрута, показа расстояния и отметки посещения и не '
            'передаётся третьим лицам. Избранное и посещения синхронизируются с вашим аккаунтом; '
            'локальная копия хранится на устройстве для офлайн-режима. Вы можете удалить '
            'аккаунт и данные, написав нам через «Обратная связь».',
            style: AppTextStyles.bodySecondary,
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно'))],
      ),
    );
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Сбросить настройки?', style: AppTextStyles.h3),
        content: Text('Все параметры вернутся к значениям по умолчанию.', style: AppTextStyles.bodySecondary),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Сбросить')),
        ],
      ),
    );
    if (ok == true) {
      await _s.reset();
      if (mounted) setState(() {});
    }
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(title, style: AppTextStyles.h3),
      );

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: children),
      );

  Widget _row({required IconData icon, required String title, String? subtitle, required Widget trailing}) =>
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w500)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTextStyles.caption),
                  ],
                ],
              ),
            ),
            trailing,
          ],
        ),
      );

  Widget _unitOption(DistanceUnit unit, String label) {
    final selected = _s.distanceUnit == unit;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _s.setUnit(unit),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryGreen.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 16, color: AppColors.primaryGreen),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primaryGreen : AppColors.textSecondary,
                    ),
                  ),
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
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          title: Text('Настройки', style: AppTextStyles.h2),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section('Уведомления'),
            _card([
              _row(
                icon: Icons.notifications,
                title: 'Напоминания в приложении',
                subtitle: 'Баннер, когда рядом открыт избранный пункт',
                trailing: Switch(
                  value: _s.notificationsEnabled,
                  onChanged: _s.setNotifications,
                  activeColor: AppColors.primaryGreen,
                ),
              ),
            ]),
            _section('Тема'),
            _card([
              _row(
                icon: Icons.dark_mode,
                title: 'Тёмная тема',
                subtitle: 'Переключить оформление приложения',
                trailing: Switch(
                  value: ThemeController.instance.isDark,
                  onChanged: (v) => ThemeController.instance.setMode(v ? ThemeMode.dark : ThemeMode.light),
                  activeColor: AppColors.primaryGreen,
                ),
              ),
            ]),
            _section('Карта и маршрут'),
            _card([
              _row(
                icon: Icons.my_location,
                title: 'Следовать за мной',
                subtitle: 'Камера движется за пользователем на маршруте',
                trailing: Switch(value: _s.followCamera, onChanged: _s.setFollow, activeColor: AppColors.primaryGreen),
              ),
              Divider(height: 1, color: AppColors.divider),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Пересчёт маршрута при отклонении', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text('${_s.routeRecalcThreshold.round()} м', style: AppTextStyles.caption.copyWith(color: AppColors.primaryGreen, fontWeight: FontWeight.w700)),
                    Slider(
                      value: _s.routeRecalcThreshold,
                      min: 20,
                      max: 200,
                      divisions: 18,
                      label: '${_s.routeRecalcThreshold.round()} м',
                      activeColor: AppColors.primaryGreen,
                      onChanged: _s.setThreshold,
                    ),
                  ],
                ),
              ),
            ]),
            _section('Единицы расстояния'),
            _card([
              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      _unitOption(DistanceUnit.km, 'Километры'),
                      _unitOption(DistanceUnit.mi, 'Мили'),
                    ],
                  ),
                ),
              ),
            ]),
            _section('Данные'),
            _card([
              _row(
                icon: Icons.offline_bolt,
                title: 'Офлайн-кэш точек',
                subtitle: 'Показывать сохранённые пункты без интернета',
                trailing: Switch(value: _s.offlineCacheEnabled, onChanged: _s.setCache, activeColor: AppColors.primaryGreen),
              ),
              Divider(height: 1, color: AppColors.divider),
              FutureBuilder<DateTime?>(
                future: SupabaseService().cacheUpdatedAt(),
                builder: (context, snap) {
                  final t = snap.data;
                  return _row(
                    icon: Icons.storage,
                    title: 'Кэш обновлён',
                    subtitle: t == null ? 'кэш пуст' : '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                    trailing: TextButton(onPressed: _clearCache, child: const Text('Очистить')),
                  );
                },
              ),
            ]),
            _section('Аккаунт'),
            _card([
              _row(
                icon: Icons.badge,
                title: 'Имя профиля',
                subtitle: AuthService.instance.isLoggedIn ? 'Изменить отображаемое имя' : 'Доступно после входа',
                trailing: IconButton(
                  onPressed: AuthService.instance.isLoggedIn ? _editName : null,
                  icon: Icon(Icons.edit, color: AppColors.primaryGreen),
                ),
              ),
            ]),
            _section('О приложении'),
            _card([
              _row(icon: Icons.info, title: 'Версия', subtitle: '1.1.0', trailing: const SizedBox.shrink()),
              Divider(height: 1, color: AppColors.divider),
              _row(icon: Icons.privacy_tip, title: 'Политика конфиденциальности', trailing: IconButton(onPressed: _privacy, icon: Icon(Icons.chevron_right, color: AppColors.textSecondary))),
              Divider(height: 1, color: AppColors.divider),
              _row(icon: Icons.feedback, title: 'Обратная связь', trailing: IconButton(onPressed: _feedback, icon: Icon(Icons.chevron_right, color: AppColors.textSecondary))),
            ]),
            const SizedBox(height: 24),
            EcoButton(text: 'Сбросить настройки', isSecondary: true, icon: Icons.restart_alt, onPressed: _reset),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}