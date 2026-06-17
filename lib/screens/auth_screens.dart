// ============================================================
// PAGE D'INSCRIPTION (AUTH SCREEN) - STYLE FINTECH SOMBRE
// ============================================================
// Cette page permet à un utilisateur de créer un compte :
// - Administrateur (génère une clé d'affiliation)
// - Affilié (nécessite une clé d'affiliation fournie)
// Les données sont envoyées au serveur PHP via ApiService.
// ============================================================

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

// ============================================================
// 1. THÈME DE COULEURS (harmonisé avec login/dashboard)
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

class AuthScreen extends StatefulWidget {
  @override
  _AuthScreenState createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  String _role = 'Administrateur';
  bool _isLoading = false;

  final _apiService = ApiService();

  final _nameCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dobCtrl.dispose();
    _phoneCtrl.dispose();
    _companyCtrl.dispose();
    _keyCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ============================================================
  // 2. SÉLECTION DE LA DATE DE NAISSANCE
  // ============================================================
  Future<void> _selectDate() async {
    FocusScope.of(context).requestFocus(FocusNode());
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1930),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: FintechColors.accent,
              onPrimary: Colors.black,
              surface: FintechColors.fieldBackground,
              onSurface: FintechColors.textPrimary,
            ),
            dialogBackgroundColor: FintechColors.background,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        // Affichage au format français DD/MM/YYYY
        _dobCtrl.text =
        "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
    }
  }

  // ============================================================
  // 3. CONVERSION DE DATE (DD/MM/YYYY → YYYY-MM-DD)
  // ============================================================
  String _convertDateToISO(String dateFr) {
    final parts = dateFr.split('/');
    if (parts.length != 3) return dateFr; // fallback
    final day = parts[0].padLeft(2, '0');
    final month = parts[1].padLeft(2, '0');
    final year = parts[2];
    return '$year-$month-$day';
  }

  // ============================================================
  // 4. SOUMISSION DU FORMULAIRE (INSCRIPTION)
  // ============================================================
  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      String? finalKey;
      if (_role == 'Administrateur') {
        finalKey = Uuid().v4().substring(0, 8).toUpperCase();
      } else {
        finalKey = _keyCtrl.text.trim();
      }

      // Conversion de la date pour le serveur
      String dateISO = _convertDateToISO(_dobCtrl.text.trim());

      Map<String, dynamic> registerData = {
        'nom': _nameCtrl.text.trim(),
        'dob': dateISO,
        'phone': _phoneCtrl.text.trim(),
        'company': _companyCtrl.text.trim(),
        'password': _passwordCtrl.text.trim(),
        'role': _role,
        'affiliationKey': finalKey,
      };

      final result = await _apiService.register(registerData);

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() => _isLoading = false);
        if (_role == 'Administrateur') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showAdminKeyDialog(finalKey!);
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Compte créé avec succès ! Connectez-vous."),
              backgroundColor: FintechColors.success,
            ),
          );
          _navigateToLogin();
        }
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? "Erreur d'inscription."),
            backgroundColor: FintechColors.error,
          ),
        );
      }
    }
  }

  // ============================================================
  // 5. DIALOGUE D'AFFICHAGE DE LA CLÉ ADMIN
  // ============================================================
  void _showAdminKeyDialog(String key) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: FintechColors.fieldBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: FintechColors.accent, width: 0.5),
        ),
        title: Row(
          children: [
            Icon(Icons.key, color: FintechColors.accent),
            SizedBox(width: 10),
            Text(
              "Clé d'affiliation",
              style: TextStyle(
                color: FintechColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Voici votre clé d'affiliation exclusive :",
              style: TextStyle(color: FintechColors.textSecondary),
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: FintechColors.accent.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    key,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: FintechColors.accent,
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(width: 12),
                  IconButton(
                    onPressed: () {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text("Clé copiée !"),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    icon: Icon(Icons.copy, color: FintechColors.accent),
                    constraints: BoxConstraints(),
                    padding: EdgeInsets.all(4),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            Text(
              "Transmettez cette clé à vos affiliés pour qu'ils puissent s'enregistrer sous votre entité.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: FintechColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _navigateToLogin();
            },
            child: Text(
              "Finaliser",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: FintechColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 6. REDIRECTION VERS LA PAGE DE CONNEXION
  // ============================================================
  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
  }

  // ============================================================
  // 7. CONSTRUCTION DU DÉCOR DES CHAMPS DE TEXTE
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
  // 8. BUILD PRINCIPAL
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
              child: Container(
                padding: EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: FintechColors.fieldBackground,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // En-tête
                    Text(
                      "Créer un compte",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: FintechColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 3,
                          color: FintechColors.accent,
                        ),
                        SizedBox(width: 10),
                        Text(
                          "FINTECH BURKINA",
                          style: TextStyle(
                            fontSize: 13,
                            color: FintechColors.accent,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 32),

                    // Champ Nom complet
                    TextFormField(
                      controller: _nameCtrl,
                      style: fieldTextStyle,
                      decoration: _buildInputDecoration(
                        labelText: "Nom complet",
                        prefixIcon: Icons.person_outline,
                      ),
                      validator: (v) => v!.isEmpty ? "Champ requis" : null,
                    ),
                    SizedBox(height: 18),

                    // Champ Date de naissance
                    TextFormField(
                      controller: _dobCtrl,
                      style: fieldTextStyle,
                      readOnly: true,
                      onTap: _selectDate,
                      decoration: _buildInputDecoration(
                        labelText: "Date de naissance",
                        prefixIcon: Icons.calendar_today_outlined,
                      ),
                      validator: (v) => v!.isEmpty ? "Champ requis" : null,
                    ),
                    SizedBox(height: 18),

                    // Champ Téléphone
                    TextFormField(
                      controller: _phoneCtrl,
                      style: fieldTextStyle,
                      keyboardType: TextInputType.phone,
                      decoration: _buildInputDecoration(
                        labelText: "Numéro de téléphone",
                        prefixIcon: Icons.phone_outlined,
                      ),
                      validator: (v) => v!.isEmpty ? "Champ requis" : null,
                    ),
                    SizedBox(height: 18),

                    // Champ Entreprise
                    TextFormField(
                      controller: _companyCtrl,
                      style: fieldTextStyle,
                      decoration: _buildInputDecoration(
                        labelText: "Entreprise / Institution",
                        prefixIcon: Icons.business_outlined,
                      ),
                      validator: (v) => v!.isEmpty ? "Champ requis" : null,
                    ),
                    SizedBox(height: 18),

                    // Sélecteur de rôle
                    DropdownButtonFormField<String>(
                      value: _role,
                      dropdownColor: FintechColors.fieldBackground,
                      style: fieldTextStyle,
                      iconEnabledColor: FintechColors.accent,
                      items: ['Administrateur', 'Affilié']
                      .map((e) => DropdownMenuItem(
                        value: e,
                        child: Text(e),
                      ))
                      .toList(),
                      onChanged: (v) => setState(() => _role = v!),
                      decoration: _buildInputDecoration(
                        labelText: "Rôle d'accès",
                        prefixIcon: Icons.admin_panel_settings_outlined,
                      ),
                    ),
                    SizedBox(height: 18),

                    // Champ Clé d'affiliation (visible uniquement pour les affiliés)
                    if (_role == 'Affilié') ...[
                      TextFormField(
                        controller: _keyCtrl,
                        style: fieldTextStyle,
                        decoration: _buildInputDecoration(
                          labelText: "Clé d'affiliation",
                          prefixIcon: Icons.vpn_key_outlined,
                        ).copyWith(
                          hintText: "Fournie par l'entreprise",
                          hintStyle: TextStyle(
                            color: FintechColors.textSecondary.withOpacity(0.5),
                          ),
                        ),
                        validator: (v) =>
                        v!.isEmpty ? "Requis pour les affiliés" : null,
                      ),
                      SizedBox(height: 18),
                    ],

                    // Champ Mot de passe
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
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) =>
                      v!.length < 6 ? "Minimum 6 caractères" : null,
                    ),
                    SizedBox(height: 35),

                    // Bouton "CRÉER MON COMPTE"
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: FintechColors.accent,
                          foregroundColor: Colors.black,
                            disabledBackgroundColor: FintechColors.accent.withOpacity(0.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 2,
                            textStyle: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                        ),
                        child: _isLoading
                        ? SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2.5,
                          ),
                        )
                        : Text("CRÉER MON COMPTE"),
                      ),
                    ),
                    SizedBox(height: 25),

                    // Lien vers la connexion
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Déjà inscrit ?",
                          style: TextStyle(color: FintechColors.textSecondary),
                        ),
                        TextButton(
                          onPressed: _navigateToLogin,
                          child: Text(
                            "Se connecter",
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
      ),
    );
  }
}
