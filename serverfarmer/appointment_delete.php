<?php
// appointment_delete.php => الآن يصبح CANCELLED
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

include "db.php";

$input = json_decode(file_get_contents("php://input"), true);
$idAppointment = $input['idAppointment'] ?? null;

if (!$idAppointment) {
    echo json_encode(["state"=>"fail","message"=>"idAppointment required"]);
    exit;
}

// بدل الحذف، نغيّر status لـ CANCELLED
$stmt = $pdo->prepare("UPDATE appointment SET status = 'CANCELLED' WHERE idAppointment = ?");
$stmt->execute([$idAppointment]);

echo json_encode([
    "state" => $stmt->rowCount() ? "success" : "fail",
    "message" => $stmt->rowCount() ? "Appointment cancelled" : "Appointment not found"
]);
