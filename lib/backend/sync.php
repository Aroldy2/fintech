<?php
// ============================================================
// API DE SYNCHRONISATION DES TRANSACTIONS
// ============================================================
// Ce fichier permet à l'application Flutter de synchroniser
// les transactions locales avec le serveur central.
// Actions disponibles : push (envoyer) et pull (récupérer).
// ============================================================

require 'config.php'; // Inclut la connexion PDO, les CORS et la fonction jsonResponse()

// ============================================================
// 1. LECTURE DES PARAMÈTRES D'ENTRÉE
// ============================================================
// Récupération des données JSON (pour la requête POST) et des paramètres GET
$data = json_decode(file_get_contents("php://input"), true);
$user_uuid = $_GET['uuid'] ?? '';   // Identifiant unique de l'utilisateur
$action = $_GET['action'] ?? '';    // Action demandée : 'push' ou 'pull'

// ============================================================
// 2. VALIDATION DE L'UTILISATEUR
// ============================================================
// L'UUID est obligatoire pour toutes les actions
if (empty($user_uuid)) {
    jsonResponse(['error' => 'UUID utilisateur manquant'], 400);
}

// Vérification que l'utilisateur existe dans la base (optionnel mais recommandé)
$checkUser = $pdo->prepare("SELECT id FROM users WHERE uuid = ?");
$checkUser->execute([$user_uuid]);
if ($checkUser->rowCount() === 0) {
    jsonResponse(['error' => 'Utilisateur introuvable'], 404);
}

// ============================================================
// 3. VÉRIFICATION DE L'ACTION
// ============================================================
if (empty($action) || !in_array($action, ['push', 'pull'])) {
    jsonResponse(['error' => 'Action invalide. Utilisez "push" ou "pull".'], 400);
}

// ============================================================
// 4. ACTION PUSH : ENVOI DES TRANSACTIONS LOCALES VERS LE SERVEUR
// ============================================================
if ($action === 'push') {

    // Récupération du tableau de transactions envoyé par Flutter
    $transactions = $data['transactions'] ?? [];

    // Si aucune transaction, on répond simplement avec succès
    if (empty($transactions)) {
        jsonResponse(['success' => true, 'message' => 'Rien à synchroniser', 'count' => 0]);
    }

    // Préparation de la requête d'insertion avec gestion des doublons
    // ON DUPLICATE KEY UPDATE permet de mettre à jour la transaction
    // si elle existe déjà (basé sur user_uuid + local_id)
    $stmt = $pdo->prepare("
    INSERT INTO transactions (
        user_uuid,
        local_id,
        type,
        category,
        custom_category,
        amount,
        method,
        date,
        time,
        description,
        synced_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())
    ON DUPLICATE KEY UPDATE
    type = VALUES(type),
                          category = VALUES(category),
                          custom_category = VALUES(custom_category),
                          amount = VALUES(amount),
                          method = VALUES(method),
                          date = VALUES(date),
                          time = VALUES(time),
                          description = VALUES(description),
                          synced_at = NOW()
    ");

    // Début de la transaction pour garantir l'intégrité
    $pdo->beginTransaction();
    try {
        $insertedCount = 0;
        foreach ($transactions as $t) {
            // Validation des champs obligatoires pour chaque transaction
            $required = ['id', 'type', 'category', 'amount', 'method', 'date', 'time'];
            foreach ($required as $field) {
                if (!isset($t[$field]) || $t[$field] === '') {
                    throw new Exception("Champ '$field' manquant dans une transaction");
                }
            }

            // Exécution de l'insertion
            $stmt->execute([
                $user_uuid,
                $t['id'],                                   // local_id
                $t['type'],                                 // 'income' ou 'expense'
                $t['category'],                             // catégorie prédéfinie ou 'custom'
                $t['customCategory'] ?? null,               // catégorie personnalisée (si 'custom')
            (int) $t['amount'],                         // montant en FCFA
                           $t['method'],                               // moyen de paiement
                           $t['date'],                                 // date (format YYYY-MM-DD)
            $t['time'],                                 // heure (format HH:MM:SS)
            $t['desc'] ?? null                          // description optionnelle
            ]);
            $insertedCount++;
        }

        // Validation de la transaction
        $pdo->commit();

        // Réponse de succès
        jsonResponse([
            'success' => true,
            'message' => "$insertedCount transaction(s) synchronisée(s)",
                     'count' => $insertedCount
        ]);

    } catch (Exception $e) {
        // Annulation en cas d'erreur
        $pdo->rollBack();
        jsonResponse(['error' => 'Erreur de synchronisation : ' . $e->getMessage()], 500);
    }

    // ============================================================
    // 5. ACTION PULL : RÉCUPÉRATION DES TRANSACTIONS MODIFIÉES
    // ============================================================
} elseif ($action === 'pull') {

    // Date de dernière synchronisation (fournie par Flutter)
    $last_sync = $_GET['last_sync'] ?? '1970-01-01 00:00:00';

    // On vérifie que la date est valide
    if (!strtotime($last_sync)) {
        jsonResponse(['error' => 'Format de date invalide pour last_sync'], 400);
    }

    // Requête : récupère toutes les transactions de l'utilisateur
    // qui ont été modifiées sur le serveur après la dernière synchronisation
    // Cela permet de détecter les modifications faites sur un autre appareil
    $stmt = $pdo->prepare("
    SELECT
    local_id AS id,
    type,
    category,
    custom_category,
    amount,
    method,
    date,
    time,
    description AS `desc`,
    synced_at
    FROM transactions
    WHERE user_uuid = ?
    AND synced_at > ?
    ORDER BY synced_at ASC
    ");
    $stmt->execute([$user_uuid, $last_sync]);
    $transactions = $stmt->fetchAll();

    // Réponse avec la liste des transactions modifiées
    jsonResponse([
        'success' => true,
        'transactions' => $transactions,
        'count' => count($transactions)
    ]);

    // ============================================================
    // 6. ACTION NON GÉRÉE (ne devrait pas arriver)
    // ============================================================
} else {
    jsonResponse(['error' => 'Action non reconnue'], 400);
}

// ============================================================
// FIN DE SYNC.PHP
// ============================================================
?>
