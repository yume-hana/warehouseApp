<?php
// appointment_select_farmer.php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit;
}

require_once __DIR__ . "/db.php";

$input = json_decode(file_get_contents("php://input"), true);
$idFarmer = $input['idFarmer'] ?? null;

if (!$idFarmer) {
    echo json_encode([
        "state" => "fail",
        "message" => "idFarmer is required"
    ]);
    exit;
}

$stmt = $pdo->prepare("
    SELECT a.*, w.name as warehouseName
    FROM appointment a
    LEFT JOIN warehouse w ON a.idWarehouse = w.rc_number
    WHERE a.idFarmer = ?
    ORDER BY a.appointmentDateTime DESC
");
$stmt->execute([$idFarmer]);

echo json_encode([
    "state" => "success",
    "data" => $stmt->fetchAll()
]);
