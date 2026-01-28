<?php
//signup.php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=UTF-8");
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit(0);

include "DAOuser.php";
$data = json_decode(file_get_contents('php://input'), true);

$email = $data['email'] ?? '';
$password = $data['password'] ?? '';
$role = $data['role'] ?? '';
$firstName = $data['firstName'] ?? '';
$lastName = $data['lastName'] ?? '';
$farmerCard = $data['farmerCard'] ?? '';
$rc_number = $data['rc_number'] ?? ''; // ✅ جديد

if (empty($email) || empty($password) || empty($role)) {
    echo json_encode(["state" => "fail", "message" => "يرجى ملء كل الحقول"]);
    exit;
}

if ($role === 'FARMER' && (empty($firstName) || empty($lastName) || empty($farmerCard))) {
    echo json_encode([
        "state" => "fail",
        "message" => "يرجى إدخال الاسم الأول، الاسم الأخير، Farmer Card"
    ]);
    exit;
}

if ($role === 'ADMIN_WAREHOUSE' && empty($rc_number)) {
    echo json_encode([
        "state" => "fail",
        "message" => "رقم السجل التجاري مطلوب"
    ]);
    exit;
}

$state = insertUser(
    $email,
    $password,
    $role,
    $firstName,
    $lastName,
    $farmerCard,
    $rc_number
);

echo json_encode([
    "state" => $state['status'] ?? $state,
    "error" => $state['error'] ?? null
]);
exit();
