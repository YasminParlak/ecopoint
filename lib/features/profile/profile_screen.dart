import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/eco_button.dart';
import '../../services/auth_service.dart';
import '../../services/favorites_service.dart';
import '../../services/visits_service.dart';
import 'auth_screen.dart';
import 'settings_screen.dart';
import '../../core/widgets/achievements_section.dart';


class ProfileScreen extends StatefulWidget {
  final bool isLoggedIn;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.isLoggedIn,
    required this.onLogin,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _displayName;
  String? _email;
  int _favCount = 0;
  StreamSubscription? _authSub;
  VoidCallback? _favListener;
  int _visitCount = 0;
  VoidCallback? _visitListener;

  @override
  void initState() {
    super.initState();
    _loadUser();

    _authSub = AuthService.instance.authStateChanges.listen((_) {
      if (mounted) {
        setState(() {});
        _loadUser();
      }
    });

    _favListener = () {
      if (mounted) _updateFavCount();
    };
    FavoritesService.revision.addListener(_favListener!);

     _visitListener = () { if (mounted) _updateVisitCount(); };
    VisitsService.revision.addListener(_visitListener!);
    _updateVisitCount();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    if (_favListener != null) {
      FavoritesService.revision.removeListener(_favListener!);
    }
    if (_visitListener != null) VisitsService.revision.removeListener(_visitListener!);
    super.dispose();
  }

  Future<void> _updateVisitCount() async {
    final c = await VisitsService().count();
    if (mounted) setState(() => _visitCount = c);
  }

  Future<void> _loadUser() async {
    _updateVisitCount();
    if (!AuthService.instance.isLoggedIn) {
      if (mounted) {
        setState(() {
          _displayName = null;
          _email = null;
          _favCount = 0;
        });
      }
      return;
    }

    final email = AuthService.instance.currentUser?.email;
    final name = await AuthService.instance.loadDisplayName();

    if (!mounted) return;
    setState(() {
      _email = email;
      _displayName = name;
    });

    await _updateFavCount();
  }

  Future<void> _updateFavCount() async {
    final favs = await FavoritesService().getFavoriteIds();
    if (mounted) setState(() => _favCount = favs.length);
  }

  String get _initial {
    if (_displayName != null && _displayName!.isNotEmpty) {
      return _displayName![0].toUpperCase();
    }
    if (_email != null && _email!.isNotEmpty) {
      return _email![0].toUpperCase();
    }
    return '?';
  }

  String get _displayNameDisplay {
    if (_displayName != null && _displayName!.isNotEmpty) return _displayName!;
    return 'Пользователь';
  }

  Future<void> _logout() async {
    await AuthService.instance.signOut();
    await FavoritesService().clearLocalOnLogout();
    widget.onLogout();
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    _loadUser();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(AppStrings.tabProfile, style: AppTextStyles.h2),
      ),
      body: AuthService.instance.isLoggedIn
          ? _buildLoggedInProfile()
          : _buildLoggedOutProfile(),
    );
  }

  Widget _buildLoggedOutProfile() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child:  Icon(Icons.person, size: 50, color: AppColors.primaryGreen),
            ),
            const SizedBox(height: 24),
            Text('Добро пожаловать!', style: AppTextStyles.h2, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(
              'Войдите, чтобы сохранять избранные пункты и отслеживать статистику',
              style: AppTextStyles.bodySecondary,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            EcoButton(
              text: AppStrings.signIn,
              icon: Icons.login,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AuthScreen(onLogin: widget.onLogin)),
                );
              },
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AuthScreen(isRegistration: true, onLogin: widget.onLogin),
                  ),
                );
              },
              child: Text(
                'Нет аккаунта? ${AppStrings.signUp}',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: _openSettings,
              icon:  Icon(Icons.settings, color: AppColors.textSecondary),
              label: Text('Настройки приложения', style: AppTextStyles.bodySecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoggedInProfile() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Карточка пользователя
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _initial,
                    style:  TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayNameDisplay,
                      style: AppTextStyles.h3.copyWith(fontSize: 20),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _email ?? '',
                      style: AppTextStyles.bodySecondary.copyWith(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Статистика
        Text('Статистика', style: AppTextStyles.h3),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildStatCard('$_favCount', 'В избранном', Icons.star, AppColors.accentOrange)),
            const SizedBox(width: 12),
            Expanded(child: _buildStatCard('$_visitCount', 'Посещено', Icons.check_circle, AppColors.primaryGreen)),
          ],
        ),
        const SizedBox(height: 24),
        const AchievementsSection(),
        const SizedBox(height: 24),
      

        // Настройки (переход в полноценный экран)
        Text('Настройки', style: AppTextStyles.h3),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
          child: ListTile(
            leading:  Icon(Icons.settings, color: AppColors.primaryGreen),
            title: Text('Все настройки', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
            subtitle: Text('Уведомления, тема, единицы, маршрут, кэш', style: AppTextStyles.caption),
            trailing:  Icon(Icons.chevron_right, color: AppColors.textSecondary),
            onTap: _openSettings,
          ),
        ),
        const SizedBox(height: 24),

        // Выход
        EcoButton(
          text: 'Выйти',
          isSecondary: true,
          icon: Icons.logout,
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('Выйти из аккаунта?', style: AppTextStyles.h3),
                content: Text('Вы сможете войти снова в любой момент', style: AppTextStyles.bodySecondary),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Отмена', style: AppTextStyles.body.copyWith(color: AppColors.textSecondary)),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _logout();
                    },
                    child: Text(
                      'Выйти',
                      style: AppTextStyles.body.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(value, style: AppTextStyles.h2.copyWith(fontSize: 24, color: color)),
          const SizedBox(height: 4),
          Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}