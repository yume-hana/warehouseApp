<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit;

require_once "DAOuser.php";

$data = json_decode(file_get_contents('php://input'), true);

$idRequest = $data['idRequest'] ?? null;
$status = $data['status'] ?? null;

if (!$idRequest || !$status) {
    echo json_encode(["state" => "fail", "message" => "idRequest and status are required"]);
    exit;
}

// Validate status
if (!in_array($status, ['APPROVED', 'REJECTED'])) {
    echo json_encode(["state" => "fail", "message" => "Invalid status. Must be APPROVED or REJECTED"]);
    exit;
}

$result = updateReAccessStatus($idRequest, $status);

if ($result === "success") {
    echo json_encode(["state" => "success", "message" => "Re-access request updated successfully"]);
} else {
    echo json_encode(["state" => "fail", "message" => "Failed to update re-access request"]);
}
?>
