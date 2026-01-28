<?php
require_once __DIR__ . '/../serverfarmer/db.php';

class AppointmentDAO {

    private $conn;

    public function __construct() {
        global $pdo; // استخدم PDO من db.php
        $this->conn = $pdo;
    }

    // 🔄 تحديث تلقائي للمواعيد الغائبة
    private function autoUpdateAbsentAppointments() {
        $sql = "
            UPDATE appointment a
            INNER JOIN farmer f ON a.idFarmer = f.idFarmer
            SET 
                a.status = 'ABSENT',
                f.absentCounter = f.absentCounter + 1
            WHERE 
                a.status = 'SCHEDULED'
                AND a.appointmentDateTime < NOW()
        ";
        $stmt = $this->conn->prepare($sql);
        $stmt->execute();
    }

    // جلب كل المواعيد المجدولة (مع فلترة اختيارية للمستودع)
    public function getAllScheduledAppointments($rcNumber = null) {
        $this->autoUpdateAbsentAppointments();

        $sql = "SELECT
            a.idAppointment,
            a.grainType,
            a.quantity,
            a.status,
            a.appointmentDateTime,
            f.idFarmer,
            f.firstName,
            f.lastName,
            f.farmerCard,
            w.name AS warehouseName
        FROM appointment a
        INNER JOIN farmer f ON a.idFarmer = f.idFarmer
        INNER JOIN warehouse w ON a.idWarehouse = w.rc_number
        WHERE a.status = 'SCHEDULED'";
        
        if ($rcNumber) {
            $sql .= " AND a.idWarehouse = ?";
        }
        
        $sql .= " ORDER BY a.appointmentDateTime ASC";

        $stmt = $this->conn->prepare($sql);
        if ($rcNumber) {
            $stmt->execute([$rcNumber]);
        } else {
            $stmt->execute();
        }
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    // جلب كل المواعيد بدون فلترة (مع فلترة اختيارية للمستودع)
    public function getAllAppointments($rcNumber = null) {
        $this->autoUpdateAbsentAppointments();

        $sql = "SELECT
            a.idAppointment,
            a.grainType,
            a.quantity,
            a.status,
            a.appointmentDateTime,
            f.idFarmer,
            f.firstName,
            f.lastName,
            f.farmerCard,
            w.name AS warehouseName
        FROM appointment a
        INNER JOIN farmer f ON a.idFarmer = f.idFarmer
        INNER JOIN warehouse w ON a.idWarehouse = w.rc_number";

        if ($rcNumber) {
            $sql .= " WHERE a.idWarehouse = ?";
        }

        $sql .= " ORDER BY a.appointmentDateTime DESC";

        $stmt = $this->conn->prepare($sql);
        if ($rcNumber) {
            $stmt->execute([$rcNumber]);
        } else {
            $stmt->execute();
        }
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    // جلب موعد حسب ID
    public function findById($idAppointment) {
        $stmt = $this->conn->prepare(
            "SELECT * FROM appointment WHERE idAppointment = ?"
        );
        $stmt->execute([$idAppointment]);
        return $stmt->fetch(PDO::FETCH_ASSOC);
    }

    // تحديث حالة الموعد (COMPLETED / CANCELLED / ABSENT)
    public function updateStatus($idAppointment, $status) {
        try {
            $this->conn->beginTransaction();

            // 1. Get current appointment info
            $stmt = $this->conn->prepare("SELECT idFarmer, status as oldStatus FROM appointment WHERE idAppointment = ?");
            $stmt->execute([$idAppointment]);
            $appointment = $stmt->fetch(PDO::FETCH_ASSOC);

            if (!$appointment) {
                $this->conn->rollBack();
                return false;
            }

            // 2. Update appointment status
            $stmt = $this->conn->prepare("UPDATE appointment SET status = ? WHERE idAppointment = ?");
            $stmt->execute([$status, $idAppointment]);

            // 3. Handle Absence Logic (Directly Integrated)
            if ($status === 'ABSENT' && $appointment['oldStatus'] !== 'ABSENT') {
                $idFarmer = $appointment['idFarmer'];

                // Increment absentCounter
                $stmt = $this->conn->prepare("UPDATE farmer SET absentCounter = absentCounter + 1 WHERE idFarmer = ?");
                $stmt->execute([$idFarmer]);

                // Check if limit reached
                $stmt = $this->conn->prepare("SELECT absentCounter, idUser FROM farmer WHERE idFarmer = ?");
                $stmt->execute([$idFarmer]);
                $farmer = $stmt->fetch(PDO::FETCH_ASSOC);

                if ($farmer && $farmer['absentCounter'] >= 3) {
                    $idUser = $farmer['idUser'];
                    // Suspend in users table
                    $stmt = $this->conn->prepare("UPDATE users SET status = 'SUSPENDED' WHERE idUser = ?");
                    $stmt->execute([$idUser]);
                    // Suspend in farmer table
                    $stmt = $this->conn->prepare("UPDATE farmer SET accountStatus = 'suspended' WHERE idFarmer = ?");
                    $stmt->execute([$idFarmer]);
                }
            }

            $this->conn->commit();
            return true;
        } catch (Exception $e) {
            if ($this->conn->inTransaction()) {
                $this->conn->rollBack();
            }
            return false;
        }
    }

    // جلب تفاصيل موعد واحد
    public function getAppointmentDetails($idAppointment) {
        $sql = "SELECT
            a.idAppointment,
            a.grainType,
            a.quantity,
            a.status,
            a.appointmentDateTime,
            f.idFarmer,
            f.firstName,
            f.lastName,
            f.phone,
            f.email,
            f.farmerCard,
            f.accountStatus,
            w.name AS warehouseName,
            w.location AS warehouseLocation
        FROM appointment a
        INNER JOIN farmer f ON a.idFarmer = f.idFarmer
        INNER JOIN warehouse w ON a.idWarehouse = w.rc_number
        WHERE a.idAppointment = ?";

        $stmt = $this->conn->prepare($sql);
        $stmt->execute([$idAppointment]);
        return $stmt->fetch(PDO::FETCH_ASSOC);
    }
}
