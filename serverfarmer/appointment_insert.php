<?php
// appointment_insert.php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once "db.php"; // ملف الاتصال بالداتا بيز

$input = json_decode(file_get_contents("php://input"), true);

$grainType = $input['grainType'] ?? null;
$quantity  = $input['quantity'] ?? null;
$idFarmer  = $input['idFarmer'] ?? null;

if (!$grainType || !$quantity || !$idFarmer) {
    echo json_encode([
        "state" => "fail",
        "message" => "grainType, quantity and idFarmer are required"
    ]);
    exit;
}

/* 1️⃣ جلب وقت المعالجة من grain_processing_time */
$stmt = $pdo->prepare("
    SELECT baseTime, ratePerQintal
    FROM grain_processing_time
    WHERE grainType = ?
");
$stmt->execute([$grainType]);
$grain = $stmt->fetch();

if (!$grain) {
    echo json_encode([
        "state" => "fail",
        "message" => "Invalid grain type"
    ]);
    exit;
}

$processingTime = $grain['baseTime'] + ($quantity * $grain['ratePerQintal']);

/* 2️⃣ اختيار warehouse المناسب (المثال يختار أول واحد) */
$w = $pdo->query("SELECT rc_number FROM warehouse LIMIT 1")->fetch();
if (!$w) {
    echo json_encode([
        "state" => "fail",
        "message" => "No warehouse found"
    ]);
    exit;
}

/* 3️⃣ جلب ساعات العمل للـ warehouse */
$hoursStmt = $pdo->prepare("
    SELECT openTime, closeTime
    FROM warehouse_hours
    WHERE idWarehouse = ?
");
$hoursStmt->execute([$w['rc_number']]);
$hours = $hoursStmt->fetch();

if (!$hours) {
    echo json_encode([
        "state" => "fail",
        "message" => "Warehouse hours not defined"
    ]);
    exit;
}

$openTime  = $hours['openTime'];
$closeTime = $hours['closeTime'];

/* 4️⃣ حساب وقت الموعد الجديد مع مراعاة ساعات العمل والموعد السابق */
$startDateTime = new DateTime("today $openTime");

do {
    $lastStmt = $pdo->prepare("
        SELECT appointmentDateTime, processingTime
        FROM appointment
        WHERE idWarehouse = ?
        ORDER BY appointmentDateTime DESC
        LIMIT 1
    ");
    $lastStmt->execute([$w['rc_number']]);
    $lastAppt = $lastStmt->fetch();

    if ($lastAppt) {
        $lastEnd = new DateTime($lastAppt['appointmentDateTime']);
        $lastEnd->modify("+{$lastAppt['processingTime']} minutes");

        if ($lastEnd > $startDateTime) {
            $startDateTime = $lastEnd;
        }
    }

    $dayOpen  = new DateTime($startDateTime->format('Y-m-d') . " $openTime");
    $dayClose = new DateTime($startDateTime->format('Y-m-d') . " $closeTime");

    if ($startDateTime < $dayOpen) {
        $startDateTime = $dayOpen;
    }

    $endDateTime = clone $startDateTime;
    $endDateTime->modify("+{$processingTime} minutes");

    if ($endDateTime > $dayClose) {
        $startDateTime = new DateTime("tomorrow $openTime");
    } else {
        break;
    }

} while (true);

$appointmentDateTime = $startDateTime->format("Y-m-d H:i:s");

/* 5️⃣ إدخال الموعد */
$insert = $pdo->prepare("
    INSERT INTO appointment
    (grainType, quantity, idFarmer, idWarehouse, appointmentDateTime, processingTime, status)
    VALUES (?, ?, ?, ?, ?, ?, 'SCHEDULED')
");
$insert->execute([
    $grainType,
    $quantity,
    $idFarmer,
    $w['rc_number'],
    $appointmentDateTime,
    $processingTime
]);

echo json_encode([
    "state" => "success",
    "message" => "Appointment created",
    "appointmentDateTime" => $appointmentDateTime,
    "processingTime" => $processingTime
]);
?>
