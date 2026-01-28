<?php
//appointment_select_admin.php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

include "db.php";


$input = json_decode(file_get_contents("php://input"), true);
$idFarmer = $input['idFarmer'] ?? null;

if (!$idFarmer) {
    echo json_encode(["state"=>"fail","message"=>"idFarmer required"]);
    exit;
}

$stmt = $pdo->prepare("
    SELECT *
    FROM appointment
    WHERE idFarmer = ?
    ORDER BY appointmentDateTime DESC
");
$stmt->execute([$idFarmer]);

echo json_encode([
    "state" => "success",
    "data" => $stmt->fetchAll()
]);
