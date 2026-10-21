// In plain words: sets the name, colors and fonts used by every screen.
import 'package:flutter/material.dart';

import 'core/colors.dart';
import 'screens/splash_screen.dart';

// Root widget: sets up theme and starts on the splash screen, which then
// routes to the tab shell or login once it's done showing.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MaisNutri',
      debugShowCheckedModeBanner: false,
      // Every screen inherits these, so a color or font change belongs in
      // core/colors.dart rather than in a single screen.
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: AppFonts.body,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.corn,
          surface: AppColors.card,
          onSurface: AppColors.textDark,
          error: AppColors.errorRed,
        ),
        dividerColor: AppColors.border,
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: AppColors.textDark,
          behavior: SnackBarBehavior.floating,
        ),
      ),
      // Splash decides the first real screen: tab shell if a Supabase
      // session exists, otherwise login.
      home: const SplashScreen(),
    );
  }
}
