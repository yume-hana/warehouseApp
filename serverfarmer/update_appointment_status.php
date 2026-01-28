<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit;

require_once "db.php";

$input = json_decode(file_get_contents("php://input"), true);
$idAppointment = $input['idAppointment'] ?? null;
$status = $input['status'] ?? null; // e.g., 'ABSENT', 'COMPLETED', 'SCHEDULED'

if (!$idAppointment || !$status) {
    echo json_encode(["state" => "fail", "message" => "idAppointment and status are required"]);
    exit;
}

try {
    $pdo->beginTransaction();

    // 1. Get current appointment info
    $stmt = $pdo->prepare("SELECT idFarmer, status as oldStatus FROM appointment WHERE idAppointment = ?");
    $stmt->execute([$idAppointment]);
    $appointment = $stmt->fetch();

    if (!$appointment) {
        $pdo->rollBack();
        echo json_encode(["state" => "fail", "message" => "Appointment not found"]);
        exit;
    }

    // 2. Update appointment status
    $stmt = $pdo->prepare("UPDATE appointment SET status = ? WHERE idAppointment = ?");
    $stmt->execute([$status, $idAppointment]);

    // 3. Handle Absence Logic
    if ($status === 'ABSENT' && $appointment['oldStatus'] !== 'ABSENT') {
        $idFarmer = $appointment['idFarmer'];

        // Increment absentCounter
        $stmt = $pdo->prepare("UPDATE farmer SET absentCounter = absentCounter + 1 WHERE idFarmer = ?");
        $stmt->execute([$idFarmer]);

        // Check if limit reached
        $stmt = $pdo->prepare("SELECT absentCounter, idUser FROM farmer WHERE idFarmer = ?");
        $stmt->execute([$idFarmer]);
        $farmer = $stmt->fetch();

        if ($farmer && $farmer['absentCounter'] >= 3) {
            // Suspend user
            $idUser = $farmer['idUser'];
            $stmt = $pdo->prepare("UPDATE users SET status = 'SUSPENDED' WHERE idUser = ?");
            $stmt->execute([$idUser]);

            $stmt = $pdo->prepare("UPDATE farmer SET accountStatus = 'suspended' WHERE idFarmer = ?");
            $stmt->execute([$idFarmer]);
            
            $suspended = true;
        }
    }

    $pdo->commit();
    echo json_encode([
        "state" => "success", 
        "message" => "Status updated", 
        "suspended" => isset($suspended) ? true : false
    ]);
} catch (Exception $e) {
    $pdo->rollBack();
    echo json_encode(["state" => "fail", "message" => "Error: " . $e->getMessage()]);
}
?>
