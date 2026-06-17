// ============================================================
// SERVICE API POUR L'APPLICATION FLUTTER
// ============================================================
// Ce fichier gère toutes les communications avec le backend PHP.
// Il inclut l'inscription, la connexion et la synchronisation
// des transactions (push et pull).
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/transaction.dart';

class ApiService {
  // URL de base du backend (à adapter selon l'environnement)
  // - Pour le web (navigateur) : localhost
  // - Pour l'émulateur Android : 10.0.2.2
  // - Pour un appareil physique : utiliser l'IP locale du serveur
  static const String _baseUrlWeb = "http://localhost/flutter_application_2/lib/backend";
  static const String _baseUrlAndroid = "http://10.0.2.2/flutter_application_2/lib/backend";
  // static const String _baseUrlPhysical = "http://192.168.1.42/flutter_application_2/lib/backend";

  static String get baseUrl {
    if (kIsWeb) {
      return _baseUrlWeb;
    } else {
      // Pour Android, on peut utiliser l'émulateur ; pour iOS ou autre, on peut utiliser une IP.
      // Pour l'instant on utilise l'émulateur. On pourrait ajouter une détection Platform.
      return _baseUrlAndroid;
    }
  }

  // Délai d'attente maximal pour les requêtes réseau (15 secondes)
  static const Duration _timeoutDuration = Duration(seconds: 15);

  // ============================================================
  // 1. INSCRIPTION (REGISTER)
  // ============================================================
  /// Envoie les données d'inscription au serveur.
  /// [data] : Map contenant les champs requis (nom, dob, phone, company, password, role, affiliationKey)
  /// Retourne une Map avec 'success' (bool) et un message.
  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth.php?action=register'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json',
        },
        body: jsonEncode(data),
      ).timeout(_timeoutDuration);

      // Si le statut est 200 ou 201, on décode la réponse JSON
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      } else {
        // Essayons de décoder l'erreur renvoyée par le serveur
        try {
          final errorBody = jsonDecode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'message': errorBody['error'] ?? 'Erreur serveur (Code: ${response.statusCode})',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Erreur serveur distant (Code: ${response.statusCode})',
          };
        }
      }
    } on SocketException {
      return {
        'success': false,
        'message': 'Aucune connexion Internet détectée.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Délai d\'attente dépassé. Réseau trop lent.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Une erreur inattendue est survenue : $e',
      };
    }
  }

  // ============================================================
  // 2. CONNEXION (LOGIN)
  // ============================================================
  /// Authentifie un utilisateur avec son numéro de téléphone et son mot de passe.
  /// [phone] : numéro de téléphone (String)
  /// [password] : mot de passe (String)
  /// Retourne une Map avec 'success' (bool), 'user' (Map) et un message.
  Future<Map<String, dynamic>> login(String phone, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth.php?action=login'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phone, 'password': password}),
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      } else {
        // Essayer de décoder l'erreur
        try {
          final errorBody = jsonDecode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'message': errorBody['error'] ?? 'Erreur serveur (Code: ${response.statusCode})',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Erreur serveur distant (Code: ${response.statusCode})',
          };
        }
      }
    } on SocketException {
      // Retourne 'offline' pour indiquer à l'interface qu'elle doit utiliser Hive
      return {'success': false, 'message': 'offline'};
    } on TimeoutException {
      return {'success': false, 'message': 'offline'};
    } catch (e) {
      return {
        'success': false,
        'message': 'Une erreur inattendue est survenue : $e',
      };
    }
  }

  // ============================================================
  // 3. SYNCHRONISATION PUSH (ENVOI DES TRANSACTIONS LOCALES)
  // ============================================================
  /// Envoie la liste des transactions locales vers le serveur.
  /// [userUuid] : UUID de l'utilisateur connecté.
  /// [transactions] : Liste des objets Transaction à synchroniser.
  /// Retourne true si la synchronisation a réussi, false sinon.
  Future<bool> syncTransactions(String userUuid, List<Transaction> transactions) async {
    if (transactions.isEmpty) return true; // Rien à synchroniser

    try {
      // Transformation de la liste d'objets en tableau JSON
      final payload = transactions.map((t) => {
        'id': t.id,
        'type': t.type,
        'category': t.category,
        'customCategory': t.customCategory, // Propriété conservée
        'amount': t.amount,
        'method': t.method,
        'date': t.date,
        'time': t.time,
        'desc': t.desc,
      }).toList();

      final response = await http.post(
        Uri.parse('$baseUrl/sync.php?action=push&uuid=$userUuid'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json',
        },
        body: jsonEncode({'transactions': payload}),
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final result = jsonDecode(utf8.decode(response.bodyBytes));
        return result['success'] == true;
      }

      print("[ApiService] Échec Sync Push. Code HTTP: ${response.statusCode}");
      // Essayer de lire le message d'erreur
      try {
        final errorBody = jsonDecode(utf8.decode(response.bodyBytes));
        print("[ApiService] Erreur: ${errorBody['error']}");
      } catch (_) {}
      return false;
    } catch (e) {
      print("[ApiService] Erreur réseau ou décodage lors du Push: $e");
      return false; // Échec contrôlé : les données restent en sécurité dans Hive
    }
  }

  // ============================================================
  // 4. SYNCHRONISATION PULL (RÉCUPÉRATION DES TRANSACTIONS DISTANTES)
  // ============================================================
  /// Récupère les transactions modifiées sur le serveur depuis la dernière synchronisation.
  /// [userUuid] : UUID de l'utilisateur connecté.
  /// [lastSync] : Date/heure de la dernière synchronisation (format ISO 8601).
  /// Retourne une Map avec 'success' (bool), 'transactions' (List) et 'count' (int).
  Future<Map<String, dynamic>> pullTransactions(String userUuid, String lastSync) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sync.php?action=pull&uuid=$userUuid&last_sync=$lastSync'),
        headers: {
          'Accept': 'application/json',
        },
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      } else {
        try {
          final errorBody = jsonDecode(utf8.decode(response.bodyBytes));
          return {
            'success': false,
            'message': errorBody['error'] ?? 'Erreur serveur (Code: ${response.statusCode})',
            'transactions': [],
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Erreur serveur (Code: ${response.statusCode})',
            'transactions': [],
          };
        }
      }
    } on SocketException {
      return {
        'success': false,
        'message': 'Aucune connexion Internet détectée.',
        'transactions': [],
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Délai d\'attente dépassé.',
        'transactions': [],
      };
    } catch (e) {
      print("[ApiService] Erreur Pull: $e");
      return {
        'success': false,
        'message': 'Erreur inattendue : $e',
        'transactions': [],
      };
    }
  }

  // ============================================================
  // 5. (OPTIONNEL) VÉRIFICATION DE LA CONNEXION SERVEUR
  // ============================================================
  /// Vérifie si le serveur est accessible.
  /// Retourne true si le serveur répond, false sinon.
  Future<bool> checkServerStatus() async {
    try {
      final response = await http.head(
        Uri.parse('$baseUrl/auth.php'),
      ).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
