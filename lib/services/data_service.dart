// ============================================================
// SERVICE DE DONNÉES PRINCIPAL (DATA SERVICE)
// ============================================================
// Ce fichier gère le stockage local (Hive), la synchronisation
// avec le serveur via ApiService, et les KPIs.
// ============================================================

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;
import '../models/transaction.dart';
import '../services/api_service.dart'; // Import du service API

// ============================================================
// 1. CLASSE DATA SERVICE
// ============================================================
class DataService extends ChangeNotifier {
  // --- Noms des boîtes Hive ---
  static const String _boxName = 'transactions_box';        // Stockage des transactions
  static const String _userBoxName = 'user_box';            // Stockage des informations utilisateur
  static const String _queueBoxName = 'offline_queue_box';  // File d'attente des transactions hors ligne

  // --- Références aux boîtes Hive ---
  late Box<Transaction> _transactionBox;
  late Box<dynamic> _userBox;
  late Box<String> _offlineQueueBox;

  // --- Service API pour les communications réseau ---
  final ApiService _apiService = ApiService();

  // --- État de la connexion réseau ---
  bool _isOnline = true;
  bool get isOnline => _isOnline;

  // --- Getters pour les informations utilisateur ---
  String? get userUuid => _userBox.get('uuid');
  String? get affiliationKey => _userBox.get('affiliationKey');
  String? get role => _userBox.get('role');
  String? get company => _userBox.get('company'); // ✅ Ajout du getter company

  // ============================================================
  // 2. INITIALISATION
  // ============================================================
  /// Ouvre les boîtes Hive, vérifie la connexion et charge les données initiales.
  Future<void> init() async {
    // Ouverture des boîtes
    _transactionBox = await Hive.openBox<Transaction>(_boxName);
    _userBox = await Hive.openBox(_userBoxName);
    _offlineQueueBox = await Hive.openBox<String>(_queueBoxName);

    // Vérification initiale de la connexion
    await updateConnectionStatus();

    // Si la boîte est vide, on injecte des données de démonstration
    if (_transactionBox.isEmpty) {
      await _seedData();
    }

    // Notifie les écouteurs que les données sont prêtes
    notifyListeners();
  }

  /// Met à jour l'état de la connexion et notifie l'UI en cas de changement.
  Future<void> updateConnectionStatus() async {
    bool status = await _hasInternetAccess();
    if (_isOnline != status) {
      _isOnline = status;
      notifyListeners(); // Rafraîchit l'UI (ex: indicateur de statut)
    }
  }

  // ============================================================
  // 3. DONNÉES DE DÉMONSTRATION (SEED)
  // ============================================================
  /// Ajoute quelques transactions factices pour la démonstration.
  Future<void> _seedData() async {
    final demos = [
      Transaction(
        id: Uuid().v4(),
        type: 'income',
        category: 'Vente Marchandises',
        amount: 150000,
        method: 'Mobile Money',
        date: '2026-06-08',
        time: '10:30',
        desc: 'Vente gros stock',
      ),
      Transaction(
        id: Uuid().v4(),
        type: 'expense',
        category: 'Facture SONABEL',
        amount: 25000,
        method: 'Orange Money',
        date: '2026-06-07',
        time: '14:15',
        desc: 'Facture électricité',
      ),
    ];
    for (var t in demos) {
      await _transactionBox.put(t.id, t);
    }
  }

  // ============================================================
  // 4. GESTION DES TRANSACTIONS (GETTERS & ADD)
  // ============================================================
  /// Retourne la liste de toutes les transactions, triées par date (plus récentes en premier).
  List<Transaction> get transactions => _transactionBox.values.toList()
  ..sort((a, b) => b.date.compareTo(a.date));

  /// Ajoute une transaction localement, puis tente de la synchroniser avec le serveur.
  Future<void> addTransaction(Transaction t) async {
    // Sauvegarde locale
    await _transactionBox.put(t.id, t);

    // Mise à jour du statut de connexion
    await updateConnectionStatus();

    // Si l'utilisateur est connecté et qu'on a son UUID
    final uuid = userUuid;
    if (_isOnline && uuid != null) {
      // Tentative d'envoi immédiat au serveur via ApiService
      bool success = await _apiService.syncTransactions(uuid, [t]);
      if (!success) {
        // En cas d'échec, on ajoute l'ID à la file d'attente hors ligne
        await _offlineQueueBox.put(t.id, t.id);
      }
    } else {
      // Hors ligne ou pas d'utilisateur : on met directement dans la file d'attente
      await _offlineQueueBox.put(t.id, t.id);
    }

    // Notifie l'UI du changement
    notifyListeners();
  }

  // ============================================================
  // 5. SYNCHRONISATION HORS LIGNE (TIMER 30s)
  // ============================================================
  /// Appelé périodiquement (ex: toutes les 30 secondes) pour envoyer
  /// les transactions en attente vers le serveur.
  Future<void> syncOfflineDataToServer() async {
    // Vérification de la connexion avant de commencer
    await updateConnectionStatus();

    // Si hors ligne ou pas de transactions en attente, on sort
    if (!_isOnline || _offlineQueueBox.isEmpty) return;

    final uuid = userUuid;
    if (uuid == null) return; // Pas d'utilisateur connecté

    // Récupère la liste des IDs en attente
    final unsyncedIds = List<String>.from(_offlineQueueBox.keys);
    bool hasChanged = false;

    // On prépare la liste des transactions à envoyer en une seule fois
    final transactionsToSync = <Transaction>[];
    for (String id in unsyncedIds) {
      final transaction = _transactionBox.get(id);
      if (transaction == null) {
        // Si la transaction a été supprimée localement, on nettoie la file
        await _offlineQueueBox.delete(id);
        continue;
      }
      transactionsToSync.add(transaction);
    }

    if (transactionsToSync.isEmpty) return;

    // Envoi groupé via ApiService
    bool success = await _apiService.syncTransactions(uuid, transactionsToSync);
    if (success) {
      // Si tout s'est bien passé, on vide la file d'attente
      for (String id in unsyncedIds) {
        await _offlineQueueBox.delete(id);
      }
      hasChanged = true;
      print("[Fintech Sync] Toutes les transactions en attente ont été synchronisées.");
    } else {
      // En cas d'échec partiel ou total, on garde les transactions dans la file
      // pour une prochaine tentative
      print("[Fintech Sync] Échec de la synchronisation des transactions en attente.");
    }

    if (hasChanged) notifyListeners();
  }

  // ============================================================
  // 6. RÉCUPÉRATION DES TRANSACTIONS DISTANTES (PULL)
  // ============================================================
  /// Récupère les transactions modifiées sur le serveur depuis la dernière synchronisation.
  /// La date de dernière synchro est stockée dans _userBox sous la clé 'last_sync'.
  Future<void> pullRemoteTransactions() async {
    final uuid = userUuid;
    if (uuid == null) return;

    await updateConnectionStatus();
    if (!_isOnline) return;

    // Récupère la date de dernière synchro (par défaut '1970-01-01 00:00:00')
    String lastSync = _userBox.get('last_sync') ?? '1970-01-01 00:00:00';

    final result = await _apiService.pullTransactions(uuid, lastSync);
    if (result['success'] == true) {
      final remoteTransactions = result['transactions'] as List<dynamic>?;
      if (remoteTransactions != null && remoteTransactions.isNotEmpty) {
        // Convertir les données en objets Transaction
        final List<Transaction> newTransactions = [];
        for (var json in remoteTransactions) {
          // Les données retournées par le serveur ont les champs correspondants
          // On les mappe vers notre modèle
          final t = Transaction(
            id: json['id'] ?? Uuid().v4(),
            type: json['type'] ?? 'expense',
            category: json['category'] ?? 'Autre',
            customCategory: json['custom_category'],
            amount: json['amount'] ?? 0,
            method: json['method'] ?? 'Espèces',
            date: json['date'] ?? DateTime.now().toIso8601String().split('T').first,
            time: json['time'] ?? '00:00',
            desc: json['description'] ?? json['desc'],
          );
          // On les ajoute ou les met à jour localement
          await _transactionBox.put(t.id, t);
          newTransactions.add(t);
        }
        // Mise à jour de la date de dernière synchro
        await _userBox.put('last_sync', DateTime.now().toIso8601String());
        // Notifier l'UI
        notifyListeners();
        print("[Fintech Sync] ${newTransactions.length} transactions récupérées du serveur.");
      }
    } else {
      print("[Fintech Sync] Échec du pull : ${result['message']}");
    }
  }

  // ============================================================
  // 7. COMMUNICATION AVEC LE SERVEUR (obsolète, remplacé par ApiService)
  // ============================================================
  // La méthode _sendTransactionToServer a été supprimée car nous utilisons désormais
  // ApiService pour toutes les communications réseau.

  // ============================================================
  // 8. VÉRIFICATION DE LA CONNEXION INTERNET
  // ============================================================
  /// Vérifie l'accès Internet en tentant de résoudre 'google.com'.
  Future<bool> _hasInternetAccess() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ============================================================
  // 9. GESTION DE L'UTILISATEUR (avec company)
  // ============================================================
  /// Sauvegarde les informations de l'utilisateur (uuid, rôle, clé d'affiliation, entreprise).
  Future<void> saveUser({
    required String uuid,
    required String role,
    String? affiliationKey,
    String? company, // ✅ Ajout du paramètre company
  }) async {
    await _userBox.put('uuid', uuid);
    await _userBox.put('role', role);
    if (affiliationKey != null) {
      await _userBox.put('affiliationKey', affiliationKey);
    }
    if (company != null) {
      await _userBox.put('company', company); // ✅ Sauvegarde de l'entreprise
    }
    // Initialisation de la date de dernière synchro
    await _userBox.put('last_sync', DateTime.now().toIso8601String());
    notifyListeners();
  }

  /// Efface les données utilisateur (déconnexion)
  Future<void> clearUserData() async {
    await _userBox.clear();
    notifyListeners();
  }

  // ============================================================
  // 10. CALCUL DES INDICATEURS CLÉS (KPIs)
  // ============================================================
  /// Calcule les revenus, dépenses et solde du mois en cours.
  Map<String, int> calculateKPIs() {
    int income = 0;
    int expense = 0;
    final now = DateTime.now();

    for (var t in transactions) {
      // On ne prend en compte que les transactions du mois en cours
      final tDate = DateTime.tryParse(t.date) ?? DateTime.now();
      if (tDate.month == now.month && tDate.year == now.year) {
        if (t.type == 'income') {
          income += t.amount;
        } else {
          expense += t.amount;
        }
      }
    }
    return {
      'balance': income - expense,
      'income': income,
      'expense': expense,
    };
  }

  // ============================================================
  // 11. NETTOYAGE (RESET)
  // ============================================================
  /// Supprime toutes les transactions locales et la file d'attente.
  Future<void> clearData() async {
    await _transactionBox.clear();
    await _offlineQueueBox.clear();
    notifyListeners();
  }
}
