import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/login_screen.dart';
import 'screens/homepage.dart';
import 'services/database_auth_service.dart';
import 'services/devis_service.dart';
import 'services/factures_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the database
  await DatabaseAuthService.initializeDatabase();

  runApp(const QuickSoumApp());
}

class QuickSoumApp extends StatelessWidget {
  const QuickSoumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => DevisService()),
        ChangeNotifierProvider(create: (context) => FacturesService()),
      ],
      child: MaterialApp(
        title: 'QuickSoum',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFC1902A), // Luminous gold from logo
            brightness: Brightness.light,
            primary: const Color(0xFFC1902A), // Luminous gold
            secondary: const Color(0xFF404040), // Soft gray
            surface: Colors.white, // Force white surface instead of off-white
            background:
                Colors.white, // Force white background instead of off-white
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: const Color(0xFF121212), // Deep black
            onBackground: const Color(0xFF121212), // Deep black
          ),
          useMaterial3: true,
          scaffoldBackgroundColor:
              Colors.white, // Force white instead of off-white
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF121212), // Deep black
            foregroundColor: Color(0xFFC1902A), // Luminous gold
            elevation: 0,
            titleTextStyle: TextStyle(
              color: Color(0xFFC1902A), // Luminous gold
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            iconTheme: IconThemeData(
              color: Color(0xFFC1902A), // Luminous gold
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC1902A), // Luminous gold
              foregroundColor: const Color(0xFF121212), // Deep black text
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 3,
              shadowColor: const Color(0xFFC1902A).withOpacity(0.3),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFC1902A), // Luminous gold
              side: const BorderSide(color: Color(0xFFC1902A), width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFC1902A), // Luminous gold
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF404040),
              ), // Soft gray
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF404040),
              ), // Soft gray
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFC1902A),
                width: 2,
              ), // Luminous gold
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            labelStyle: const TextStyle(color: Color(0xFF404040)), // Soft gray
            hintStyle: TextStyle(
              color: const Color(0xFF404040).withOpacity(0.7),
            ), // Soft gray
            prefixIconColor: const Color(0xFF404040), // Soft gray
            suffixIconColor: const Color(0xFF404040), // Soft gray
          ),
          cardTheme: CardTheme(
            color: Colors.white,
            elevation: 2,
            shadowColor: const Color(0xFF121212).withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Color(0xFFC1902A), // Luminous gold
            foregroundColor: Color(0xFF121212), // Deep black
          ),
          listTileTheme: const ListTileThemeData(
            textColor: Color(0xFF121212), // Deep black
            iconColor: Color(0xFF404040), // Soft gray
          ),
          dividerColor: const Color(0xFF404040).withOpacity(0.3),
          textTheme: const TextTheme(
            headlineLarge: TextStyle(
              color: Color(0xFF121212),
              fontWeight: FontWeight.bold,
            ),
            headlineMedium: TextStyle(
              color: Color(0xFF121212),
              fontWeight: FontWeight.bold,
            ),
            headlineSmall: TextStyle(
              color: Color(0xFF121212),
              fontWeight: FontWeight.bold,
            ),
            bodyLarge: TextStyle(color: Color(0xFF121212)),
            bodyMedium: TextStyle(color: Color(0xFF121212)),
            bodySmall: TextStyle(color: Color(0xFF404040)),
            titleLarge: TextStyle(
              color: Color(0xFF121212),
              fontWeight: FontWeight.bold,
            ),
            titleMedium: TextStyle(
              color: Color(0xFF121212),
              fontWeight: FontWeight.w600,
            ),
            titleSmall: TextStyle(
              color: Color(0xFF404040),
              fontWeight: FontWeight.w600,
            ),
          ),
          iconTheme: const IconThemeData(
            color: Color(0xFF404040), // Soft gray
          ),
          primaryIconTheme: const IconThemeData(
            color: Color(0xFFC1902A), // Luminous gold
          ),
        ),
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();

    // Listen to authentication state changes
    DatabaseAuthService.authStateChanges.listen((isLoggedIn) {
      if (mounted) {
        setState(() {
          _isAuthenticated = isLoggedIn;
        });
      }
    });
  }

  Future<void> _checkAuthStatus() async {
    try {
      final isAuthenticated = await DatabaseAuthService.checkAuthStatus();
      if (mounted) {
        setState(() {
          _isAuthenticated = isAuthenticated;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAuthenticated = false;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F5F5), // Off-white
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  const Color(0xFFC1902A), // Luminous gold
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'QuickSoum',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFC1902A), // Luminous gold
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Chargement...',
                style: TextStyle(
                  color: Color(0xFF404040), // Soft gray
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _isAuthenticated ? const HomePage() : const LoginScreen();
  }
}
