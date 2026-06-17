// ============================================================
// PAGE DE CONNEXION (STYLE FINTECH SOMBRE)
// ============================================================
// Cette page permet à l'utilisateur de s'authentifier avec son
// numéro de téléphone et son mot de passe. Elle utilise ApiService
// pour la requête HTTP et DataService pour stocker l'UUID, le rôle,
// la clé d'affiliation et le nom de l'entreprise.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/data_service.dart';
import 'dashboard_screen.dart';
import 'auth_screens.dart';

class FintechColors {
  static const Color background = Color(0xFF0A2540);
  static const Color fieldBackground = Color(0xFF112A46);
  static const Color accent = Color(0xFFD4AF37);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB0BEC5);
  static const Color error = Color(0xFFEF5350);
  static const Color success = Color(0xFF4CAF50);
}

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  final ApiService _apiService = ApiService();

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // MÉTHODE DE CONNEXION AVEC LOGS
  // ============================================================
  void _login() async {
    print("🔵 [Login] Début de la méthode _login()");

    if (!_formKey.currentState!.validate()) {
      print("🔴 [Login] Formulaire invalide (champs vides ou incorrects)");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Veuillez remplir tous les champs"),
          backgroundColor: FintechColors.error,
        ),
      );
      return;
    }

    print("🟢 [Login] Formulaire valide");
    setState(() => _isLoading = true);

    final phone = _phoneCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    print("📱 [Login] Téléphone: $phone, Mot de passe: ${password.replaceAll(RegExp(r'.'), '*')}");

    try {
      print("🔄 [Login] Appel à ApiService.login...");
      final result = await _apiService.login(phone, password);
      print("📦 [Login] Réponse reçue: $result");

      if (!mounted) return;

      setState(() => _isLoading = false);

      if (result['success'] == true) {
        print("✅ [Login] Connexion réussie");
        final user = result['user'] as Map<String, dynamic>;
        print("👤 [Login] Utilisateur: $user");

        try {
          final dataService = context.read<DataService>();
          print("📂 [Login] DataService récupéré avec succès");

          await dataService.saveUser(
            uuid: user['uuid'],
            role: user['role'] == 'admin' ? 'Administrateur' : 'Affilié',
            affiliationKey: user['affiliation_key'],
            company: user['company'], // ✅ Ajout du nom de l'entreprise
          );
          print("💾 [Login] Utilisateur sauvegardé dans Hive");
        } catch (e) {
          print("❌ [Login] Erreur lors de l'accès à DataService: $e");
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Erreur interne: $e"),
              backgroundColor: FintechColors.error,
            ),
          );
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => DashboardScreen()),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Bienvenue ${user['fullname']}"),
            backgroundColor: FintechColors.success,
          ),
        );
      } else {
        print("❌ [Login] Échec: ${result['message']}");
        String message = result['message'] ?? 'Erreur de connexion';
        if (message == 'offline') {
          message = 'Mode hors-ligne. Veuillez vous connecter plus tard.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: FintechColors.error,
          ),
        );
      }
    } catch (e) {
      print("🔥 [Login] Exception attrapée: $e");
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur réseau: $e"),
          backgroundColor: FintechColors.error,
        ),
      );
    }
  }

  // ============================================================
  // DÉCORATION DES CHAMPS
  // ============================================================
  InputDecoration _buildInputDecoration({
    required String labelText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(color: FintechColors.textSecondary),
      prefixIcon: Icon(prefixIcon, color: FintechColors.textSecondary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: FintechColors.fieldBackground,
      errorStyle: TextStyle(color: FintechColors.error),
      contentPadding: EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: FintechColors.textSecondary.withOpacity(0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: FintechColors.accent, width: 1),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: FintechColors.error, width: 1),
      ),
    );
  }

  // ============================================================
  // BUILD PRINCIPAL
  // ============================================================
  @override
  Widget build(BuildContext context) {
    const TextStyle fieldTextStyle = TextStyle(
      color: FintechColors.textPrimary,
      fontSize: 16,
    );

    return Scaffold(
      backgroundColor: FintechColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo
                  Center(
                    child: Container(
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
                  ),
                  SizedBox(height: 32),

                  Text(
                    "Connexion",
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: FintechColors.textPrimary,
                      letterSpacing: -1,
                    ),
                  ),
                  SizedBox(height: 6),
                  Row(
                    children: [
                      Container(width: 40, height: 2, color: FintechColors.accent),
                      SizedBox(width: 10),
                      Text(
                        "FINTECH BURKINA",
                        style: TextStyle(
                          fontSize: 14,
                          color: FintechColors.accent,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 40),

                  // Téléphone
                  TextFormField(
                    controller: _phoneCtrl,
                    style: fieldTextStyle,
                    keyboardType: TextInputType.phone,
                    decoration: _buildInputDecoration(
                      labelText: "Numéro de téléphone",
                      prefixIcon: Icons.phone_outlined,
                    ),
                    validator: (v) => v!.isEmpty ? "Veuillez entrer votre numéro" : null,
                  ),
                  SizedBox(height: 20),

                  // Mot de passe
                  TextFormField(
                    controller: _passwordCtrl,
                    style: fieldTextStyle,
                    obscureText: _obscurePassword,
                    decoration: _buildInputDecoration(
                      labelText: "Mot de passe",
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: FintechColors.textSecondary,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: (v) => v!.isEmpty ? "Veuillez entrer votre mot de passe" : null,
                  ),
                  SizedBox(height: 12),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        print("🔐 [Login] Mot de passe oublié cliqué");
                      },
                      child: Text(
                        "Mot de passe oublié ?",
                        style: TextStyle(
                          color: FintechColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 24),

                  // Bouton Se connecter
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: FintechColors.accent,
                        foregroundColor: Colors.black,
                          disabledBackgroundColor: FintechColors.accent.withOpacity(0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                      ),
                      child: _isLoading
                      ? SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                      : Text(
                        "SE CONNECTER",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 30),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Pas encore de compte ?",
                        style: TextStyle(color: FintechColors.textSecondary),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => AuthScreen()),
                          );
                        },
                        child: Text(
                          "S'inscrire",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: FintechColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
