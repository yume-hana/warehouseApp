<?php
// search_warehouses.php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit;
}

require_once __DIR__ . "/db.php";

$input = json_decode(file_get_contents("php://input"), true);
$grainType = $input['grainType'] ?? null;
$quantity = $input['quantity'] ?? null;

if (!$grainType || !$quantity) {
    echo json_encode([
        "state" => "fail",
        "message" => "grainType and quantity are required"
    ]);
    exit;
}

try {
    // Filter warehouses by grainType and available capacity
    $stmt = $pdo->prepare("
        SELECT w.* 
        FROM warehouse w
        JOIN zone_storage z ON w.rc_number = z.idWarehouse
        WHERE z.grainType = ? 
        AND (z.maxCapacity - z.occupiedCapacity) >= ?
    ");
    $stmt->execute([$grainType, $quantity]);
    $warehouses = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo json_encode([
        "state" => "success",
        "data" => $warehouses
    ]);

} catch (Exception $e) {
    echo json_encode([
        "state" => "fail",
        "message" => "Error searching warehouses: " . $e->getMessage()
    ]);
}
