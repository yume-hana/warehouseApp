<?php
//signin.php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=UTF-8");
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit(0);

include "DAOuser.php";

$data = json_decode(file_get_contents('php://input'), true);
$email = $data['email'] ?? '';
$password = $data['password'] ?? '';

if (empty($email) || empty($password)) {
    echo json_encode(["state" => "fail", "message" => "يرجى إدخال البريد وكلمة المرور"]);
    exit;
}

$response = authenticateUser($email, $password);
echo json_encode($response);
exit();

$data = json_decode(file_get_contents('php://input'), true);
var_dump($data);
exit;
