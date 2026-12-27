import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants/env.dart';
import 'core/constants/colors.dart';
import 'core/constants/text_styles.dart';
import 'core/constants/theme_controller.dart';
import 'core/widgets/reminder_banner.dart';
import 'core/widgets/checkin_banner.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'services/auth_service.dart';
import 'services/favorites_service.dart';
import 'services/settings_service.dart';
import 'services/visits_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseAnonKey);
  await SettingsService.instance.load();
  await ThemeController.instance.load();

  AuthService.instance.authStateChanges.listen((state) async {
    switch (state.event) {
      case AuthChangeEvent.signedIn:
      case AuthChangeEvent.initialSession:
        await FavoritesService().syncOnLogin();
        await VisitsService().syncOnLogin();
        break;
      case AuthChangeEvent.signedOut:
        await FavoritesService().clearLocalOnLogout();
        await VisitsService().clearLocalOnLogout();
        break;
      default:
        break;
    }
  });

  runApp(const EcoPointApp());
}

class EcoPointApp extends StatelessWidget {
  const EcoPointApp({super.key});

  ThemeData _theme(bool dark) => ThemeData(
        brightness: dark ? Brightness.dark : Brightness.light,
        primaryColor: AppColors.primaryGreen,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryGreen,
          brightness: dark ? Brightness.dark : Brightness.light,
        ),
        textTheme: GoogleFonts.manropeTextTheme(
          dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
        ).copyWith(
          bodyLarge: AppTextStyles.body,
          bodyMedium: AppTextStyles.body,
          titleLarge: AppTextStyles.h1,
          titleMedium: AppTextStyles.h2,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final dark = ThemeController.instance.isDark;
        return MaterialApp(
          title: 'EcoPoint',
          debugShowCheckedModeBanner: false,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          theme: _theme(false),
          darkTheme: _theme(true),
          builder: (context, child) => ReminderBanner(
            child: CheckInBanner(child: child ?? const SizedBox.shrink()),
          ),
          home: const OnboardingScreen(),
        );
      },
    );
  }
}