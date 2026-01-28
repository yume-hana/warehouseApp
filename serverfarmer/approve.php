<?php
//approve.php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=UTF-8");
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit(0);

include "DAOuser.php";

$data = json_decode(file_get_contents('php://input'), true);
$idUser = $data['idUser'] ?? 0;

if (!$idUser) {
    echo json_encode(["state" => "fail", "message" => "Invalid user"]);
    exit;
}

$state = approveUser($idUser);
echo json_encode(["state" => $state]);
exit();
