// ============================================================
// main.dart – Point d'entrée de l'application Fintech Burkina
// ============================================================
// Ce fichier initialise Hive, le DataService, et gère la
// redirection initiale via un SplashScreen pour éviter les
// boucles de navigation. Il utilise ChangeNotifierProvider
// pour exposer DataService à toute l'application.
// ============================================================

import 'dart:async';
import 'dart:io' show InternetAddress;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http; // Pour la vérification web

import 'models/transaction.dart';
import 'services/data_service.dart';
import 'screens/auth_screens.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';

// ============================================================
// 1. THÈME DE COULEURS (commun à toute l'app)
// ============================================================
class FintechColors {
  static const Color background = Color(0xFF0A2540);
  static const Color fieldBackground = Color(0xFF112A46);
  static const Color accent = Color(0xFFD4AF37);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB0BEC5);
  static const Color error = Color(0xFFEF5350);
  static const Color success = Color(0xFF4CAF50);
}

// ============================================================
// 2. FONCTION MAIN
// ============================================================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialisation de Hive et enregistrement de l'adaptateur Transaction
    await Hive.initFlutter();
    Hive.registerAdapter(TransactionAdapter());

    // Création et initialisation du DataService
    final dataService = DataService();
    await dataService.init();

    // Lancement de la boucle de synchronisation réseau (toutes les 30s)
    _startConnectionSyncLoop(dataService);

    // Lancement de l'application avec MultiProvider
    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<DataService>(
            create: (_) => dataService,
          ),
        ],
        child: MyApp(),
      ),
    );
  } catch (e) {
    // En cas d'erreur critique, afficher un écran d'erreur
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: FintechColors.background,
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: FintechColors.fieldBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: FintechColors.error.withOpacity(0.4), width: 1),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.gpp_bad_outlined,
                               color: FintechColors.error, size: 64),
                              const SizedBox(height: 20),
                              const Text(
                                "Échec d'initialisation",
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: FintechColors.textPrimary),
                                  textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                "Veuillez vérifier que la génération de code Hive a été correctement exécutée :",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: FintechColors.textSecondary,
                                  fontSize: 14,
                                  height: 1.4),
                              ),
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  "flutter pub run build_runner build",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: FintechColors.accent,
                                    fontFamily: 'Courier',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Détails techniques : $e",
                                  style: const TextStyle(
                                    color: FintechColors.error, fontSize: 11, height: 1.3),
                                ),
                              ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 3. APPLICATION PRINCIPALE
// ============================================================
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fintech Burkina',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: FintechColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: FintechColors.accent,
          brightness: Brightness.dark,
          primary: FintechColors.accent,
          background: FintechColors.background,
          surface: FintechColors.fieldBackground,
        ),
      ),
      // L'écran d'accueil est un SplashScreen qui décide de la page
      home: SplashScreen(),
    );
  }
}

// ============================================================
// 4. SPLASH SCREEN (redirection unique)
// ============================================================
class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _hasInit = false; // Empêche la redirection multiple

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Exécuter la redirection une seule fois, après le premier build
    if (!_hasInit) {
      _hasInit = true;
      final dataService = context.read<DataService>();
      final destination = dataService.userUuid == null
      ? AuthScreen()    // Pas encore connecté → inscription
      : DashboardScreen(); // Déjà connecté → tableau de bord
      // Utiliser addPostFrameCallback pour éviter les erreurs de setState pendant le build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => destination),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FintechColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo ou indicateur de chargement
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: FintechColors.fieldBackground,
                shape: BoxShape.circle,
                border: Border.all(color: FintechColors.accent, width: 1.5),
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 48,
                color: FintechColors.accent,
              ),
            ),
            SizedBox(height: 24),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(FintechColors.accent),
            ),
            SizedBox(height: 16),
            Text(
              "Chargement...",
              style: TextStyle(
                color: FintechColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 5. BOUCLE DE SYNCHRONISATION RÉSEAU (toutes les 30s)
// ============================================================
void _startConnectionSyncLoop(DataService dataService) {
  Timer.periodic(const Duration(seconds: 30), (timer) async {
    try {
      bool hasConnection = false;
      if (kIsWeb) {
        // En web, on teste une route simple du serveur (adaptez l'URL)
        try {
          final response = await http.head(
            Uri.parse(
              'http://localhost/flutter_application_2/lib/backend/auth.php'),
          );
          hasConnection = response.statusCode == 200;
        } catch (_) {
          hasConnection = false;
        }
      } else {
        // Mobile / desktop : lookup DNS
        final result = await InternetAddress.lookup('google.com');
        hasConnection = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      }

      if (hasConnection) {
        debugPrint("[Fintech Sync] Connexion établie. Synchronisation...");
        await dataService.syncOfflineDataToServer();
        // Optionnel : on peut aussi déclencher un pull
        await dataService.pullRemoteTransactions();
      } else {
        debugPrint("[Fintech Sync] Pas de connexion. Sauvegarde locale.");
      }
    } catch (_) {
      debugPrint("[Fintech Sync] Erreur lors de la vérification réseau.");
    }
  });
}
