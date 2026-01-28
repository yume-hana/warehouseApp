<?php
// appointment_update_status.php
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
$newStatus     = $input['status'] ?? null;

if (!$idAppointment || !$newStatus) {
    echo json_encode(["state"=>"fail","message"=>"idAppointment and status are required"]);
    exit;
}

// تحديث status في appointment
$stmt = $pdo->prepare("UPDATE appointment SET status = ? WHERE idAppointment = ?");
$stmt->execute([$newStatus, $idAppointment]);

if ($stmt->rowCount() == 0) {
    echo json_encode(["state"=>"fail","message"=>"Appointment not found"]);
    exit;
}

// لو الوضعية جديدة ABSENT، زد absentCounter
if ($newStatus === 'ABSENT') {
    // جلب idFarmer
    $farmerStmt = $pdo->prepare("SELECT idFarmer, absentCounter FROM appointment JOIN farmer USING(idFarmer) WHERE idAppointment = ?");
    $farmerStmt->execute([$idAppointment]);
    $farmer = $farmerStmt->fetch();

    if ($farmer) {
        $newCounter = $farmer['absentCounter'] + 1;

        // تحديث counter
        $updateFarmer = $pdo->prepare("UPDATE farmer SET absentCounter = ? WHERE idFarmer = ?");
        $updateFarmer->execute([$newCounter, $farmer['idFarmer']]);

        // إذا وصل 3 مرات، أرسل طلب re_access
        if ($newCounter >= 3) {
            $pdo->prepare("INSERT INTO re_access_request (reason, idFarmer) VALUES (?, ?)")->execute([
                "Exceeded 3 absents",
                $farmer['idFarmer']
            ]);

            // نغيّر accountStatus للفارمر
            $pdo->prepare("UPDATE farmer SET accountStatus = 'REJECTED' WHERE idFarmer = ?")->execute([$farmer['idFarmer']]);
        }
    }
}

echo json_encode(["state"=>"success","message"=>"Status updated"]);
