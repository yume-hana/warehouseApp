<?php
// get_grain_types.php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit;
}

require_once __DIR__ . "/db.php";

try {
    $stmt = $pdo->query("SELECT DISTINCT grainType FROM grain_processing_time ORDER BY grainType ASC");
    $grains = $stmt->fetchAll(PDO::FETCH_COLUMN);

    echo json_encode([
        "state" => "success",
        "data" => $grains
    ]);
} catch (Exception $e) {
    echo json_encode([
        "state" => "fail",
        "message" => "Error fetching grain types: " . $e->getMessage()
    ]);
}
