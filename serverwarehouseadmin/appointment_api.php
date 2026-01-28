<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json; charset=UTF-8");

require_once __DIR__ . '/AppointmentDAO.php';

$dao = new AppointmentDAO();
$method = $_SERVER['REQUEST_METHOD'];

switch ($method) {
    case 'GET':
        $rcNumber = $_GET['warehouse'] ?? null;
        $appointments = $dao->getAllScheduledAppointments($rcNumber);
        echo json_encode([
            "success" => true,
            "data" => $appointments
        ]);
        break;

    case 'POST':
        $input = json_decode(file_get_contents("php://input"), true);
        $idAppointment = $_POST['idAppointment'] ?? $input['idAppointment'] ?? null;
        $action = $_POST['action'] ?? $input['action'] ?? null;

        if (!$idAppointment || !$action) {
            echo json_encode(["success" => false, "message" => "Missing parameters"]);
            exit;
        }

        $appointment = $dao->findById($idAppointment);
        if (!$appointment) {
            echo json_encode(["success" => false, "message" => "Appointment not found"]);
            exit;
        }

        if ($appointment['status'] !== 'SCHEDULED') {
            echo json_encode(["success" => false, "message" => "Appointment status cannot be changed"]);
            exit;
        }

        $validActions = ['completed'=>'COMPLETED','cancelled'=>'CANCELLED','absent'=>'ABSENT'];
        if (!array_key_exists($action, $validActions)) {
            echo json_encode(["success" => false, "message" => "Invalid action"]);
            exit;
        }

        $dao->updateStatus($idAppointment, $validActions[$action]);

        $messages = [
            'COMPLETED'=>"Appointment marked as completed",
            'CANCELLED'=>"Appointment cancelled",
            'ABSENT'=>"Farmer marked as absent"
        ];

        echo json_encode([
            "success"=>true,
            "message"=>$messages[$validActions[$action]]
        ]);
        break;
}
