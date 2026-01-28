<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit;

require_once "DAOuser.php";

$requests = getAllReAccessRequests();

if ($requests !== false) {
    echo json_encode(["state" => "success", "data" => $requests]);
} else {
    echo json_encode(["state" => "fail", "message" => "Failed to fetch re-access requests"]);
}
?>
