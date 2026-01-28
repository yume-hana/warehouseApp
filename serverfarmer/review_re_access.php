<?php
//review_re_access.php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=UTF-8");
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit(0);

include "db.php";

$data = json_decode(file_get_contents('php://input'), true);
$idRequest = $data['idRequest'] ?? null;
$action = $data['action'] ?? ''; // 'APPROVE' or 'REJECT'

if (!$idRequest || !in_array($action, ['APPROVE', 'REJECT'])) {
    echo json_encode(["state" => "fail", "message" => "بيانات غير صالحة"]);
    exit;
}

try {
    $pdo->beginTransaction();

    // Get the request details
    $stmt = $pdo->prepare("SELECT idFarmer FROM re_access_requests WHERE idRequest = ?");
    $stmt->execute([$idRequest]);
    $request = $stmt->fetch();

    if (!$request) {
        throw new Exception("الطلب غير موجود");
    }

    $idFarmer = $request['idFarmer'];

    if ($action === 'APPROVE') {
        // Update request status
        $stmt = $pdo->prepare("UPDATE re_access_requests SET status = 'APPROVED' WHERE idRequest = ?");
        $stmt->execute([$idRequest]);

        // Update farmer status to ACTIVE
        $stmt = $pdo->prepare("UPDATE farmer SET accountStatus = 'ACTIVE', absentCounter = 0 WHERE idFarmer = ?");
        $stmt->execute([$idFarmer]);

        // Update user status
        $stmt = $pdo->prepare("SELECT idUser FROM farmer WHERE idFarmer = ?");
        $stmt->execute([$idFarmer]);
        $idUser = $stmt->fetchColumn();
        
        $stmt = $pdo->prepare("UPDATE users SET status = 'ACTIVE' WHERE idUser = ?");
        $stmt->execute([$idUser]);

    } else if ($action === 'REJECT') {
        // Update request status
        $stmt = $pdo->prepare("UPDATE re_access_requests SET status = 'REJECTED' WHERE idRequest = ?");
        $stmt->execute([$idRequest]);

        // Update farmer status to REJECTED
        $stmt = $pdo->prepare("UPDATE farmer SET accountStatus = 'REJECTED' WHERE idFarmer = ?");
        $stmt->execute([$idFarmer]);

        // Get idUser to delete
        $stmt = $pdo->prepare("SELECT idUser FROM farmer WHERE idFarmer = ?");
        $stmt->execute([$idFarmer]);
        $idUser = $stmt->fetchColumn();

        // Delete the user record (which should cascade if foreign keys are set, 
        // but we'll do it explicitly if needed. The request says "permanently deleted")
        
        // Caution: Deleting user might orphan appointments or other records.
        // But the requirement is explicit: "the farmer’s account is permanently deleted"
        
        // Delete from users (cascade should handle farmer/admin_warehouse if set)
        $stmt = $pdo->prepare("DELETE FROM users WHERE idUser = ?");
        $stmt->execute([$idUser]);
    }

    $pdo->commit();
    echo json_encode(["state" => "success", "message" => "تم تنفيذ العملية بنجاح"]);

} catch (Exception $e) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    echo json_encode(["state" => "fail", "message" => $e->getMessage()]);
}
