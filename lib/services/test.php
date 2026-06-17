<?php
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Origin: *"); // Évite les blocages CORS

echo json_encode([
    "status" => "success",
    "message" => "Connexion etablie avec succes entre Flutter et PHP !",
    "server_time" => date("Y-m-d H:i:s")
]);
?>
