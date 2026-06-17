<?php
// ============================================================
// CONFIGURATION DE L'API POUR L'APPLICATION FLUTTER
// ============================================================
// Ce fichier est inclus par tous les points d'entrée de l'API.
// Il gère les en-têtes CORS, la connexion à la base de données,
// et fournit une fonction utilitaire pour les réponses JSON.
// ============================================================

// ============================================================
// 1. EN-TÊTES CORS (Cross-Origin Resource Sharing)
// ============================================================
// Permet à l'application Flutter (ou tout autre client web) d'accéder à l'API
// depuis un domaine différent. À restreindre en production !
header("Access-Control-Allow-Origin: *");                      // * = autoriser tous les domaines (à modifier pour la production)
header("Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS, PUT, DELETE");
header("Content-Type: application/json; charset=UTF-8");

// ============================================================
// 2. GESTION DES REQUÊTES OPTIONS (préflight CORS)
// ============================================================
// Les navigateurs envoient une requête OPTIONS avant chaque requête complexe
// (ex: avec des en-têtes personnalisés). On répond simplement avec un statut 200.
if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    http_response_code(200);
    exit();
}

// ============================================================
// 3. CONFIGURATION DE LA BASE DE DONNÉES
// ============================================================
// Variables à adapter selon votre environnement (hôte, base, utilisateur, mot de passe)
// Idéalement, ces valeurs devraient être définies dans des variables d'environnement
// pour éviter de les hardcoder dans le code source.
$host = 'localhost';
$db   = 'pme_ouaga_db';    // Nom de la base de données
$user = 'root';            // Utilisateur MySQL (à modifier en production)
$pass = '';                // Mot de passe MySQL (à définir)
$charset = 'utf8mb4';      // Jeu de caractères compatible UTF-8 (prend en charge les émojis)

// Chaîne de connexion DSN (Data Source Name)
$dsn = "mysql:host=$host;dbname=$db;charset=$charset";

// Options PDO pour une base de données robuste et sécurisée
$options = [
    PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,      // Lève des exceptions en cas d'erreur
PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,            // Retourne les résultats sous forme de tableaux associatifs
PDO::ATTR_EMULATE_PREPARES   => false,                       // Utilise les vraies requêtes préparées (plus sécurisé)
PDO::MYSQL_ATTR_INIT_COMMAND => "SET NAMES utf8mb4",         // Forcer l'encodage
];

// ============================================================
// 4. CONNEXION À LA BASE DE DONNÉES
// ============================================================
try {
    $pdo = new PDO($dsn, $user, $pass, $options);
} catch (\PDOException $e) {
    // En cas d'échec, on arrête le script en retournant une erreur 500
    http_response_code(500);
    echo json_encode(['error' => 'Erreur de connexion à la base de données']);
    exit;
}

// ============================================================
// 5. FONCTION UTILITAIRE POUR LES RÉPONSES JSON
// ============================================================
// Cette fonction normalise toutes les réponses de l'API :
// - Définit le code de statut HTTP
// - Retourne les données encodées en JSON
// - Termine l'exécution du script
function jsonResponse($data, $status = 200) {
    http_response_code($status);
    echo json_encode($data);
    exit;
}

// ============================================================
//  FONCTIONS DE SÉCURITÉ SUPPLÉMENTAIRES
// ============================================================

//
// Exemple : validation d'un UUID v4
// function isValidUuid($uuid) {
//     return preg_match('/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i', $uuid);
// }
//
// Exemple : journalisation des erreurs
// function logError($message) {
//     error_log(date('Y-m-d H:i:s') . " - $message\n", 3, __DIR__ . '/../logs/error.log');
// }

// ============================================================
// FIN DE CONFIG.PHP
// ============================================================
?>
