import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/app_user.dart';
import 'screens/admin/admin_panel.dart';
import 'screens/client/home_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/tailor/tailor_dashboard.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/measurement_viewmodel.dart';

void main() {
  runApp(const MensurationsApp());
}

/// Retourne l'écran d'accueil correspondant au rôle de l'utilisateur.
Widget homeForRole(AppUser user) {
  switch (user.role) {
    case UserRole.tailleur:
      return const TailorDashboard();
    case UserRole.admin:
      return const AdminPanel();
    default:
      return const HomeScreen();
  }
}

class MensurationsApp extends StatelessWidget {
  const MensurationsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => MeasurementViewModel()),
      ],
      child: MaterialApp(
        title: 'Marem',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5)),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            filled: true,
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
