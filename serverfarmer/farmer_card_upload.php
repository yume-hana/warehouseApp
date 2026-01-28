<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once "db.php"; // اتصالك بالـ DB

$idFarmer = $_POST['idFarmer'] ?? null;

if (!$idFarmer || !isset($_FILES['farmerCard'])) {
    echo json_encode([
        "success" => false,
        "message" => "idFarmer and farmerCard file are required"
    ]);
    exit;
}

$file = $_FILES['farmerCard'];

// التحقق من نوع الملف وحجمه
$allowedTypes = ['image/jpeg', 'image/png', 'application/pdf'];
if (!in_array($file['type'], $allowedTypes)) {
    echo json_encode([
        "success" => false,
        "message" => "Invalid file type. Allowed: JPG, PNG, PDF"
    ]);
    exit;
}

$uploadDir = __DIR__ . '/uploads/farmer_cards/';
if (!is_dir($uploadDir)) mkdir($uploadDir, 0777, true);

// اسم الملف النهائي (لتجنب التكرار)
$filename = $idFarmer . '_' . time() . '_' . basename($file['name']);
$filepath = $uploadDir . $filename;

if (!move_uploaded_file($file['tmp_name'], $filepath)) {
    echo json_encode([
        "success" => false,
        "message" => "Failed to upload file"
    ]);
    exit;
}

// تحديث قاعدة البيانات
$stmt = $pdo->prepare("UPDATE farmer SET farmerCard = ? WHERE idFarmer = ?");
$stmt->execute([$filename, $idFarmer]);

echo json_encode([
    "success" => true,
    "message" => "Farmer card uploaded successfully",
    "fileName" => $filename
]);
?>
