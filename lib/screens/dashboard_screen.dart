// ============================================================
// SCREEN : Tableau de bord principal (Dashboard) - STYLE FINTECH SOMBRE
// ============================================================
// Ce fichier contient l'interface utilisateur du tableau de bord
// avec affichage des KPIs, formulaire de transaction, historique
// et génération de PDF. Il inclut également un bouton de déconnexion.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/transaction.dart';
import '../services/data_service.dart';
import '../widgets/transaction_form.dart';
import 'auth_screens.dart'; // pour FintechColors
import 'login_screen.dart'; // Import pour la redirection

// ============================================================
// THÈME DE COULEURS (identique à login_screen)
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

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _showHistory = false;
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final service = context.watch<DataService>();
    final kpis = service.calculateKPIs();
    final formatMoney = (int amount) =>
    NumberFormat("#,##0", "fr_FR").format(amount).replaceAll(',', ' ');

    final filteredTransactions = service.transactions.where((t) {
      if (_filter == 'all') return true;
      return t.type == _filter;
    }).toList();

    return Scaffold(
      backgroundColor: FintechColors.background,
      appBar: _buildAppBar(service),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildModernHeader(service, formatMoney),
              SizedBox(height: 20),
              _buildModernKPIs(service, kpis, formatMoney),
              SizedBox(height: 20),
              _buildTransactionForm(),
              SizedBox(height: 20),
              _buildHistorySection(service, filteredTransactions, formatMoney),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BARRE D'APPLICATION
  // ============================================================
  PreferredSizeWidget _buildAppBar(DataService service) {
    return AppBar(
      backgroundColor: FintechColors.fieldBackground,
      elevation: 0,
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [FintechColors.accent, FintechColors.accent.withOpacity(0.7)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                "P",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.company ?? 'PME Ouaga-Distribution',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: FintechColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: service.isOnline ? FintechColors.success : Colors.orange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 4),
                    Text(
                      service.isOnline ? "En ligne" : "Hors-ligne",
                      style: TextStyle(
                        fontSize: 10,
                        color: service.isOnline ? FintechColors.success : Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // 🔑 Bouton pour afficher la clé d'affiliation
        IconButton(
          onPressed: () => _showAffiliationKeyDialog(context, service),
          icon: Icon(
            Icons.vpn_key,
            color: FintechColors.accent,
            size: 28,
          ),
          tooltip: "Afficher ma clé d'affiliation",
        ),
        // Menu déroulant de déconnexion
        Container(
          margin: EdgeInsets.only(right: 12),
          child: PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') {
                _showLogoutDialog(context);
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red[400], size: 20),
                    SizedBox(width: 12),
                    Text(
                      "Déconnexion",
                      style: TextStyle(
                        color: Colors.red[400],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: FintechColors.background.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_circle,
                    color: FintechColors.textSecondary,
                    size: 24,
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    color: FintechColors.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DIALOGUE D'AFFICHAGE DE LA CLÉ D'AFFILIATION
  // ============================================================
  void _showAffiliationKeyDialog(BuildContext context, DataService service) {
    final affiliationKey = service.affiliationKey;
    final role = service.role ?? 'Utilisateur';

    if (affiliationKey == null || affiliationKey.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: FintechColors.fieldBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: FintechColors.accent.withOpacity(0.3)),
          ),
          title: Text(
            "Clé d'affiliation",
            style: TextStyle(color: FintechColors.textPrimary),
          ),
          content: Text(
            "Aucune clé d'affiliation associée à votre compte.",
            style: TextStyle(color: FintechColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                "OK",
                style: TextStyle(color: FintechColors.accent),
              ),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: FintechColors.fieldBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: FintechColors.accent, width: 0.5),
        ),
        title: Row(
          children: [
            Icon(Icons.vpn_key, color: FintechColors.accent),
            SizedBox(width: 10),
            Text(
              "Votre clé d'affiliation",
              style: TextStyle(
                color: FintechColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Rôle : $role",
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
                    affiliationKey,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: FintechColors.accent,
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(width: 16),
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: affiliationKey));
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text("Clé copiée dans le presse-papiers"),
                          backgroundColor: FintechColors.success,
                          duration: Duration(seconds: 2),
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
              "Utilisez cette clé pour permettre à vos affiliés de s'enregistrer sous votre entité.",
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
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Fermer",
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
  // DIALOGUE DE DÉCONNEXION
  // ============================================================
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: FintechColors.fieldBackground,
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange[700]),
              SizedBox(width: 10),
              Text(
                "Déconnexion",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: FintechColors.textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            "Êtes-vous sûr de vouloir vous déconnecter ?",
            style: TextStyle(color: FintechColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                "Annuler",
                style: TextStyle(color: FintechColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _performLogout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[400],
                foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
              ),
              child: Text("Déconnexion"),
            ),
          ],
        );
      },
    );
  }

  void _performLogout() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Déconnexion réussie"),
        backgroundColor: FintechColors.success,
        duration: Duration(seconds: 2),
      ),
    );
    // Rediriger vers la page de connexion
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
  }

  // ============================================================
  // EN-TÊTE MODERNE AVEC SOLDE (gradient doré)
  // ============================================================
  Widget _buildModernHeader(DataService service, Function(int) formatMoney) {
    final totalBalance = service.calculateKPIs()['balance'] ?? 0;

    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [FintechColors.accent, FintechColors.accent.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: FintechColors.accent.withOpacity(0.3),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Solde Total",
                    style: TextStyle(
                      color: Colors.black.withOpacity(0.7),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "${formatMoney(totalBalance)} FCFA",
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_balance_wallet,
                  color: Colors.black,
                  size: 30,
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Row(
            children: [
              _buildHeaderStat(
                "Revenus",
                "+ ${formatMoney(service.calculateKPIs()['income'] ?? 0)} FCFA",
                Colors.green[800]!,
                Icons.arrow_upward,
              ),
              SizedBox(width: 16),
              _buildHeaderStat(
                "Dépenses",
                "- ${formatMoney(service.calculateKPIs()['expense'] ?? 0)} FCFA",
                Colors.red[800]!,
                Icons.arrow_downward,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.7),
                    fontSize: 10,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CARTES DES INDICATEURS CLÉS (KPIs)
  // ============================================================
  Widget _buildModernKPIs(DataService service, Map<String, int> kpis, Function(int) formatMoney) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: _buildCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.trending_up, color: FintechColors.accent, size: 18),
                    SizedBox(width: 8),
                    Text(
                      "Aperçu",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: FintechColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                _buildKpiItem(
                  "Transactions",
                  "${service.transactions.length}",
                  FintechColors.accent,
                  Icons.receipt_long,
                ),
                Divider(height: 16, color: FintechColors.textSecondary.withOpacity(0.2)),
                _buildKpiItem(
                  "Revenus",
                  "+ ${formatMoney(kpis['income']!)} FCFA",
                  FintechColors.success,
                  Icons.trending_up,
                ),
                Divider(height: 16, color: FintechColors.textSecondary.withOpacity(0.2)),
                _buildKpiItem(
                  "Dépenses",
                  "- ${formatMoney(kpis['expense']!)} FCFA",
                  FintechColors.error,
                  Icons.trending_down,
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: _buildCardDecoration(),
            child: Column(
              children: [
                Icon(
                  Icons.pie_chart,
                  color: FintechColors.accent,
                  size: 40,
                ),
                SizedBox(height: 8),
                Text(
                  "Rapport",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: FintechColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Générer un rapport",
                  style: TextStyle(
                    fontSize: 12,
                    color: FintechColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _generatePDF(service),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FintechColors.accent,
                    foregroundColor: Colors.black,
                      minimumSize: Size(double.infinity, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                  ),
                  icon: Icon(Icons.picture_as_pdf, size: 18, color: Colors.black),
                  label: Text("PDF", style: TextStyle(color: Colors.black)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKpiItem(String label, String value, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: FintechColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: FintechColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // FORMULAIRE DE TRANSACTION (style sombre)
  // ============================================================
  Widget _buildTransactionForm() {
    return Container(
      decoration: _buildCardDecoration(),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.add_circle_outline, color: FintechColors.accent, size: 20),
                SizedBox(width: 8),
                Text(
                  "Nouvelle Transaction",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: FintechColors.textPrimary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            // Appliquer un thème sombre pour le formulaire
            Theme(
              data: ThemeData.dark().copyWith(
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: FintechColors.fieldBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: FintechColors.textSecondary.withOpacity(0.2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: FintechColors.accent),
                  ),
                  labelStyle: TextStyle(color: FintechColors.textSecondary),
                  hintStyle: TextStyle(color: FintechColors.textSecondary.withOpacity(0.5)),
                ),
                textTheme: TextTheme(
                  bodyMedium: TextStyle(color: FintechColors.textPrimary),
                ),
              ),
              child: TransactionForm(onSuccess: () {}),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SECTION HISTORIQUE
  // ============================================================
  Widget _buildHistorySection(DataService service,
                              List<Transaction> filteredTransactions, Function(int) formatMoney) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Historique des transactions",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: FintechColors.textPrimary,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => setState(() => _showHistory = !_showHistory),
              icon: Icon(
                _showHistory ? Icons.visibility_off : Icons.visibility,
                size: 22,
                color: FintechColors.accent,
              ),
              label: Text(
                _showHistory ? "Masquer" : "Voir tout",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: FintechColors.accent,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: FintechColors.fieldBackground,
                foregroundColor: FintechColors.accent,
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  minimumSize: Size(130, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: FintechColors.accent.withOpacity(0.3)),
                  ),
                  elevation: 2,
              ),
            ),
          ],
        ),
        if (_showHistory) ...[
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: FintechColors.fieldBackground,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                _buildModernFilterTab("Tout", 'all'),
                _buildModernFilterTab("Revenus", 'income'),
                _buildModernFilterTab("Dépenses", 'expense'),
              ],
            ),
          ),
          SizedBox(height: 12),
          Container(
            decoration: _buildCardDecoration(),
            child: filteredTransactions.isEmpty
            ? _buildEmptyState()
            : Column(
              children: filteredTransactions
              .map((t) => _buildModernTransactionTile(t, formatMoney))
              .toList(),
            ),
          ),
        ],
      ],
    );
                              }

                              // ============================================================
                              // FILTRES
                              // ============================================================
                              Widget _buildModernFilterTab(String label, String key) {
                                final isActive = _filter == key;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() => _filter = key),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isActive ? FintechColors.accent : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                        boxShadow: isActive
                                        ? [
                                          BoxShadow(
                                            color: FintechColors.accent.withOpacity(0.3),
                                            blurRadius: 4,
                                            offset: Offset(0, 1),
                                          ),
                                        ]
                                        : null,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        label,
                                        style: TextStyle(
                                          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                          color: isActive ? Colors.black : FintechColors.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }

                              // ============================================================
                              // ÉLÉMENT DE LA LISTE DES TRANSACTIONS
                              // ============================================================
                              Widget _buildModernTransactionTile(Transaction t, Function(int) fmt) {
                                return Container(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: FintechColors.textSecondary.withOpacity(0.1), width: 1),
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                    leading: Container(
                                      padding: EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: t.isIncome ? FintechColors.success.withOpacity(0.2) : FintechColors.error.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        t.isIncome ? Icons.arrow_upward : Icons.arrow_downward,
                                        color: t.isIncome ? FintechColors.success : FintechColors.error,
                                        size: 20,
                                      ),
                                    ),
                                    title: Text(
                                      t.displayCategory,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: FintechColors.textPrimary,
                                        fontSize: 14,
                                      ),
                                    ),
                                    subtitle: Text(
                                      "${t.date} • ${t.time}${t.desc != null ? ' • ${t.desc}' : ''}",
                                      style: TextStyle(fontSize: 11, color: FintechColors.textSecondary),
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          "${t.isIncome ? '+' : '-'} ${fmt(t.amount)} FCFA",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: t.isIncome ? FintechColors.success : FintechColors.error,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Container(
                                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: FintechColors.fieldBackground,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            t.method,
                                            style: TextStyle(fontSize: 9, color: FintechColors.textSecondary),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }

                              Widget _buildEmptyState() {
                                return Container(
                                  padding: EdgeInsets.symmetric(vertical: 40),
                                  child: Column(
                                    children: [
                                      Icon(Icons.inbox, color: FintechColors.textSecondary.withOpacity(0.3), size: 48),
                                      SizedBox(height: 8),
                                      Text(
                                        "Aucune transaction",
                                        style: TextStyle(color: FintechColors.textSecondary, fontSize: 14),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              // ============================================================
                              // DÉCORATION DES CARTES
                              // ============================================================
                              BoxDecoration _buildCardDecoration() {
                                return BoxDecoration(
                                  color: FintechColors.fieldBackground,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                );
                              }

                              // ============================================================
                              // GÉNÉRATION DU RAPPORT PDF
                              // ============================================================
                              void _generatePDF(DataService service) async {
                                final pdf = pw.Document();
                                final kpis = service.calculateKPIs();
                                final formatMoney = (int amount) =>
                                NumberFormat("#,##0", "fr_FR").format(amount).replaceAll(',', ' ');

                                pdf.addPage(
                                  pw.Page(
                                    build: (pw.Context context) {
                                      return pw.Column(
                                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                                        children: [
                                          pw.Text("PME Ouaga-Distribution",
                                                  style: pw.TextStyle(
                                                    fontSize: 24,
                                                    fontWeight: pw.FontWeight.bold,
                                                    color: PdfColors.blue)),
                                                    pw.SizedBox(height: 10),
                                                    pw.Text("Rapport Bancaire & Transactions",
                                                            style: pw.TextStyle(fontSize: 16)),
                                                            pw.Text(
                                                              "Date: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}"),
                                                              pw.Divider(),
                                                              pw.SizedBox(height: 10),
                                                              pw.Text("Solde Actuel: ${formatMoney(kpis['balance']!)} FCFA",
                                                              style: pw.TextStyle(
                                                                fontSize: 18, fontWeight: pw.FontWeight.bold)),
                                                       pw.SizedBox(height: 20),
                                                       pw.Table(
                                                         border: pw.TableBorder.all(),
                                                         children: [
                                                           pw.TableRow(
                                                             decoration: pw.BoxDecoration(color: PdfColors.blue),
                                                             children: [
                                                               'Date',
                                                               'Heure',
                                                               'Type',
                                                               'Catégorie',
                                                               'Moyen',
                                                               'Montant'
                                                             ].map((e) => pw.Padding(
                                                               padding: const pw.EdgeInsets.all(4),
                                                               child: pw.Text(e,
                                                                              style: pw.TextStyle(
                                                                                color: PdfColors.white,
                                                                                fontWeight: pw.FontWeight.bold)),
                                                             )).toList(),
                                                           ),
                                                           ...service.transactions.map((t) => pw.TableRow(
                                                             children: [
                                                               pw.Padding(padding: const pw.EdgeInsets.all(4),
                                                               child: pw.Text(t.date)),
                                                               pw.Padding(padding: const pw.EdgeInsets.all(4),
                                                               child: pw.Text(t.time)),
                                                               pw.Padding(padding: const pw.EdgeInsets.all(4),
                                                               child: pw.Text(t.isIncome ? 'ENTREE' : 'SORTIE')),
                                                               pw.Padding(padding: const pw.EdgeInsets.all(4),
                                                               child: pw.Text(t.displayCategory)),
                                                               pw.Padding(padding: const pw.EdgeInsets.all(4),
                                                               child: pw.Text(t.method)),
                                                               pw.Padding(
                                                                 padding: const pw.EdgeInsets.all(4),
                                                                 child: pw.Text(
                                                                   "${t.isIncome ? '+' : '-'} ${formatMoney(t.amount)} FCFA",
                                                                   style: pw.TextStyle(
                                                                     color: t.isIncome
                                                                     ? PdfColors.green
                                                                     : PdfColors.red,
                                                                     fontWeight: pw.FontWeight.bold,
                                                                   ),
                                                                 ),
                                                               ),
                                                             ],
                                                           )),
                                                         ],
                                                       )
                                        ],
                                      );
                                    },
                                  ),
                                );

                                await Printing.layoutPdf(
                                  onLayout: (PdfPageFormat format) async => pdf.save());
                              }
}
