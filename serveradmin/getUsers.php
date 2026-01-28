<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once "db.php";

try {

    $sql = "
        SELECT 
            u.idUser,
            u.email,
            u.role,
            u.status,

            f.firstName,
            f.lastName,
            f.farmerCard,

            aw.rc_number

        FROM users u
        LEFT JOIN farmer f ON u.idUser = f.idUser
        LEFT JOIN admin_warehouse aw ON u.idUser = aw.idUser
        ORDER BY u.idUser DESC
    ";

    $stmt = $pdo->prepare($sql);
    $stmt->execute();
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

    $users = [];

    foreach ($rows as $row) {

        $user = [
            "idUser" => (int)$row["idUser"],
            "email"  => $row["email"],
            "role"   => $row["role"],
            "status" => $row["status"],
        ];

        if ($row["role"] === "FARMER") {
            $user["firstName"]  = $row["firstName"];
            $user["lastName"]   = $row["lastName"];
            $user["farmerCard"] = $row["farmerCard"];
        }

        if ($row["role"] === "ADMIN_WAREHOUSE") {
            $user["rc_number"] = $row["rc_number"];
        }

        $users[] = $user;
    }

    echo json_encode([
        "state" => "success",
        "users" => $users
    ], JSON_UNESCAPED_UNICODE);

} catch (Exception $e) {
    echo json_encode([
        "state" => "fail",
        "message" => $e->getMessage()
    ]);
}
