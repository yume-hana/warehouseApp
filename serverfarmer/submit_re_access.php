<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') exit;

require_once "DAOuser.php";

// Re-access logic usually involves multipart form data if uploading a file
$idUser = $_POST['idUser'] ?? null;
$reason = $_POST['reason'] ?? null;

if (!$idUser || !$reason) {
    echo json_encode(["state" => "fail", "message" => "idUser and reason are required"]);
    exit;
}

$justificationPath = "";
if (isset($_FILES['justification']) && $_FILES['justification']['error'] == 0) {
    if (!is_dir("uploads/re_access")) {
        mkdir("uploads/re_access", 0777, true);
    }
    
    $ext = pathinfo($_FILES['justification']['name'], PATHINFO_EXTENSION);
    $filename = "reaccess_" . $idUser . "_" . time() . "." . $ext;
    $target = "uploads/re_access/" . $filename;
    
    if (move_uploaded_file($_FILES['justification']['tmp_name'], $target)) {
        $justificationPath = $target;
    } else {
        echo json_encode(["state" => "fail", "message" => "Failed to upload justification file"]);
        exit;
    }
} else {
    echo json_encode(["state" => "fail", "message" => "Justification file is required"]);
    exit;
}

$res = submitReAccessRequest($idUser, $reason, $justificationPath);

if ($res === "success") {
    echo json_encode(["state" => "success", "message" => "Re-access request submitted successfully"]);
} else {
    echo json_encode(["state" => "fail", "message" => "Database error"]);
}
?>
