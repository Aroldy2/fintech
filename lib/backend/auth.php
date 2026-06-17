<?php
// ============================================================
// API D'AUTHENTIFICATION (INSCRIPTION / CONNEXION)
// ============================================================
// Ce fichier gère les actions 'register' et 'login' pour
// l'application Flutter. Il utilise la base de données via config.php.
// ============================================================

// Active l'affichage des erreurs pour le débogage
error_reporting(E_ALL);
ini_set('display_errors', 1);

require 'config.php'; // Inclut la connexion PDO, les CORS et la fonction jsonResponse()

// ============================================================
// 1. LECTURE DES PARAMÈTRES D'ENTRÉE
// ============================================================
$data = json_decode(file_get_contents("php://input"), true);
$action = $_GET['action'] ?? '';

if (empty($action) || !in_array($action, ['register', 'login'])) {
    jsonResponse(['error' => 'Action requise : "register" ou "login"'], 400);
}

// ============================================================
// 2. TRAITEMENT DE L'INSCRIPTION
// ============================================================
if ($action === 'register') {
    // Vérification des champs obligatoires
    $required = ['nom', 'dob', 'phone', 'company', 'password', 'role', 'affiliationKey'];
    foreach ($required as $field) {
        if (empty($data[$field])) {
            jsonResponse(['error' => "Le champ '$field' est obligatoire"], 400);
        }
    }

    $role = ($data['role'] === 'Administrateur') ? 'admin' : 'affiliate';
    if (!in_array($role, ['admin', 'affiliate'])) {
        jsonResponse(['error' => 'Rôle invalide'], 400);
    }

    $phone = trim($data['phone']);
    $uuid = sprintf('%04x%04x-%04x-%04x-%04x-%04x%04x%04x',
                    mt_rand(0, 0xffff), mt_rand(0, 0xffff),
                    mt_rand(0, 0xffff),
                    mt_rand(0, 0x0fff) | 0x4000,
                    mt_rand(0, 0x3fff) | 0x8000,
                    mt_rand(0, 0xffff), mt_rand(0, 0xffff), mt_rand(0, 0xffff)
    );

    $affiliation_key = null;
    $parent_key = null;
    $clientKey = trim($data['affiliationKey']);

    if ($role === 'admin') {
        $key = $clientKey;
        $checkKey = $pdo->prepare("SELECT id FROM users WHERE affiliation_key = ?");
        $checkKey->execute([$key]);
        if ($checkKey->rowCount() > 0) {
            do {
                $key = strtoupper(substr(bin2hex(random_bytes(4)), 0, 8));
                $checkKey->execute([$key]);
            } while ($checkKey->rowCount() > 0);
        }
        $affiliation_key = $key;
    } else {
        $parent_key = $clientKey;
        if (empty($parent_key)) {
            jsonResponse(['error' => 'Clé d\'affiliation requise pour les affiliés'], 400);
        }
        $checkParent = $pdo->prepare("SELECT id FROM users WHERE affiliation_key = ? AND role = 'admin'");
        $checkParent->execute([$parent_key]);
        if ($checkParent->rowCount() === 0) {
            jsonResponse(['error' => 'Clé d\'affiliation invalide'], 404);
        }
    }

    $password_hash = password_hash($data['password'], PASSWORD_DEFAULT);

    try {
        // Vérifiez les noms de colonnes : adaptez à votre table !
        // Exemple : fullname, phone, company, password_hash, role, affiliation_key, parent_key
        $stmt = $pdo->prepare("
        INSERT INTO users (uuid, fullname, dob, phone, company, password_hash, role, affiliation_key, parent_key)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ");
        $stmt->execute([
            $uuid,
            trim($data['nom']),
                       trim($data['dob']),
                       $phone,
                       trim($data['company']),
                       $password_hash,
                       $role,
                       $affiliation_key,
                       $parent_key
        ]);

        jsonResponse([
            'success' => true,
            'user' => [
                'uuid' => $uuid,
                'fullname' => trim($data['nom']),
                     'phone' => $phone,
                     'company' => trim($data['company']),
                     'role' => $role,
                     'affiliation_key' => $affiliation_key,
            ],
            'message' => 'Compte créé avec succès',
            'affiliation_key' => $affiliation_key
        ]);
    } catch (PDOException $e) {
        jsonResponse(['error' => 'Erreur SQL : ' . $e->getMessage()], 500);
    }

    // ============================================================
    // 3. TRAITEMENT DE LA CONNEXION
    // ============================================================
} elseif ($action === 'login') {
    if (empty($data['phone']) || empty($data['password'])) {
        jsonResponse(['error' => 'Téléphone et mot de passe requis'], 400);
    }

    $phone = trim($data['phone']);
    $password = $data['password'];

    try {
        $stmt = $pdo->prepare("SELECT * FROM users WHERE phone = ?");
        $stmt->execute([$phone]);
        $user = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$user) {
            jsonResponse(['error' => 'Utilisateur non trouvé'], 404);
        }

        if (!password_verify($password, $user['password_hash'])) {
            jsonResponse(['error' => 'Mot de passe incorrect'], 401);
        }

        unset($user['password_hash']);
        jsonResponse([
            'success' => true,
            'user' => $user,
            'message' => 'Connexion réussie'
        ]);
    } catch (PDOException $e) {
        jsonResponse(['error' => 'Erreur SQL : ' . $e->getMessage()], 500);
    }
} else {
    jsonResponse(['error' => 'Action non valide'], 400);
}
?>
