// lib/main.dart (Code Complet et Final)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:revision_planner/services/planner_manager.dart';
import 'package:revision_planner/services/auth_service.dart';
import 'package:revision_planner/screens/home_screen.dart';
import 'package:revision_planner/screens/login_screen.dart';
import 'package:revision_planner/models/revision_item.dart';
import 'package:revision_planner/screens/revision_editor_screen.dart';

Future<void> main() async {

  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialisation de Hive
  await Hive.initFlutter();
  Hive.registerAdapter(RevisionItemAdapter());
  await Hive.openBox<RevisionItem>('revisionBox');

  // 2. Initialisation de la base de données d'authentification
  final authService = AuthService();
  await authService.initDatabase();

  runApp(
    // 3. Injection des services via MultiProvider
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => authService),
        ChangeNotifierProvider(create: (context) => PlannerManager()),
      ],
      child: const RevisionPlannerApp(),
    ),
  );
}

class RevisionPlannerApp extends StatelessWidget {
  const RevisionPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Nouvelle palette de couleurs moderne avec dégradé violet/bleu/rose
    const Color primaryColor = Color(0xFF6366F1); // Indigo moderne
    const Color secondaryColor = Color(0xFF8B5CF6); // Violet
    const Color tertiaryColor = Color(0xFFEC4899); // Rose
    const Color accentColor = Color(0xFF06B6D4); // Cyan

    return MaterialApp(
      title: 'Revision Planner',

      // NOUVEAU DESIGN MODERNE
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,

        // Palette de couleurs avec dégradé
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: secondaryColor,
          tertiary: tertiaryColor,
          surface: Colors.white,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: const Color(0xFF1F2937),
          error: const Color(0xFFEF4444),
          onError: Colors.white,
        ),

        // AppBar avec dégradé
        appBarTheme: AppBarTheme(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          titleTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),

        // FloatingActionButton avec dégradé
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),

        // Cards modernes avec ombres douces
        cardTheme: CardThemeData(
          elevation: 3,
          shadowColor: primaryColor.withOpacity(0.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),

        // Boutons avec style moderne
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // InputDecoration moderne
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: primaryColor, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFEF4444)),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),

        // TextTheme moderne
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
            letterSpacing: -0.5,
          ),
          headlineMedium: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
          bodyLarge: TextStyle(
            fontSize: 16,
            color: Color(0xFF4B5563),
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            color: Color(0xFF6B7280),
          ),
        ),
      ),

      debugShowCheckedModeBanner: false,

      // Widget qui gère la navigation en fonction de l'état d'authentification
      home: const AuthWrapper(),

      // Configuration des routes nommées
      routes: {
        '/home': (context) => const HomeScreen(),
        RevisionEditorScreen.routeName: (context) => const RevisionEditorScreen(),
      },
    );
  }
}

// Widget qui vérifie l'état d'authentification et redirige l'utilisateur
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        // Si l'utilisateur est authentifié, afficher HomeScreen
        if (authService.isAuthenticated) {
          return const HomeScreen();
        }
        // Sinon, afficher LoginScreen
        return const LoginScreen();
      },
    );
  }
}