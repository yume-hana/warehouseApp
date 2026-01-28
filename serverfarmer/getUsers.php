<?php
//getUsers.php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=UTF-8");

include "DAOuser.php";

$users = getAllUsers();

if ($users !== false) {
    echo json_encode(["state" => "success", "data" => $users]);
} else {
    echo json_encode(["state" => "fail", "message" => "Could not fetch users"]);
}
exit();
