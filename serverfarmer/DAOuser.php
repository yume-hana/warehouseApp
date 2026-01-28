<?php
//DAOuser.php
include "db.php"; // PDO connection

function insertUser($email, $password, $role, $firstName = null, $lastName = null, $farmerCard = null, $rc_number = null ) {
    global $pdo;
    try {
        $pdo->beginTransaction();

        // Check if email exists
        $stmt = $pdo->prepare("SELECT * FROM users WHERE email = ?");
        $stmt->execute([$email]);
        if ($stmt->fetch()) return "fail_email_exists";

        // Hash the password
        $hashedPassword = password_hash($password, PASSWORD_DEFAULT);

        $stmt = $pdo->prepare("INSERT INTO users (email, password, role, status) VALUES (?, ?, ?, 'PENDING')");
        $stmt->execute([$email, $hashedPassword, $role]);

        $idUser = $pdo->lastInsertId();

        if ($role === 'FARMER') {
            $stmt = $pdo->prepare("INSERT INTO farmer (firstName, lastName, email, farmerCard, idUser, accountStatus) VALUES (?, ?, ?, ?, ?, 'pending')");
            $stmt->execute([$firstName, $lastName, $email, $farmerCard, $idUser]);
        } elseif ($role === 'ADMIN_WAREHOUSE') {
            // Check if rc_number exists in warehouse
            $stmtCheck = $pdo->prepare("SELECT * FROM warehouse WHERE rc_number = ?");
            $stmtCheck->execute([$rc_number]);
            if (!$stmtCheck->fetch()) {
                $pdo->rollBack();
                return "fail_invalid_rc";
            }

            $stmt = $pdo->prepare("INSERT INTO admin_warehouse (idUser, rc_number, accountStatus) VALUES (?, ?, 'pending')");
            $stmt->execute([$idUser, $rc_number]);
        }


        $pdo->commit();
        return "success";
    } catch (Exception $e) {
        $pdo->rollBack();
        return "fail";
    }
}

function authenticateUser($email, $password) {
    global $pdo;
    $stmt = $pdo->prepare("SELECT * FROM users WHERE email = ?");
    $stmt->execute([$email]);
    $user = $stmt->fetch();

    if (!$user || !password_verify($password, $user['password'])) {
        return ["state" => "fail", "message" => "البريد أو كلمة المرور غير صحيحة"];
    }

    if ($user['role'] === 'FARMER') {
        $stmtFarmer = $pdo->prepare("SELECT idFarmer, accountStatus FROM farmer WHERE idUser = ?");
        $stmtFarmer->execute([$user['idUser']]);
        $farmerData = $stmtFarmer->fetch();

        if ($farmerData) {
            $idFarmer = $farmerData['idFarmer'];
            $accountStatus = strtoupper($farmerData['accountStatus']);

            if ($accountStatus === 'SUSPENDED') {
                // Check if there's a PENDING re-access request
                $stmtReq = $pdo->prepare("SELECT status FROM re_access_requests WHERE idFarmer = ? AND status = 'PENDING'");
                $stmtReq->execute([$idFarmer]);
                $request = $stmtReq->fetch();

                if ($request) {
                    return ["state" => "fail", "message" => "RE_ACCESS_PENDING"];
                }
                return ["state" => "fail", "message" => "SUSPENDED", "idUser" => $user['idUser']];
            }

            if ($accountStatus === 'REJECTED') {
                return ["state" => "fail", "message" => "REJECTED"];
            }

            if ($accountStatus === 'PENDING') {
                return ["state" => "fail", "message" => "الحساب لم يتم الموافقة عليه بعد"];
            }
        }
    } else {
        // For non-farmers, check users table status
        if ($user['status'] !== 'ACTIVE') {
            return ["state" => "fail", "message" => "الحساب لم يتم الموافقة عليه بعد"];
        }
    }

    $responseData = ["state" => "success", "role" => $user['role'], "idUser" => $user['idUser']];

    if ($user['role'] === 'FARMER') {
        $stmtFarmer = $pdo->prepare("SELECT idFarmer, firstName, lastName FROM farmer WHERE idUser = ?");
        $stmtFarmer->execute([$user['idUser']]);
        $farmer = $stmtFarmer->fetch();
        if ($farmer) {
            $responseData['idFarmer'] = $farmer['idFarmer'];
            $responseData['firstName'] = $farmer['firstName'];
            $responseData['lastName'] = $farmer['lastName'];
        }
    } elseif ($user['role'] === 'ADMIN_WAREHOUSE') {
        $stmtAW = $pdo->prepare("SELECT rc_number FROM admin_warehouse WHERE idUser = ?");
        $stmtAW->execute([$user['idUser']]);
        $aw = $stmtAW->fetch();
        if ($aw) {
            $responseData['rc_number'] = $aw['rc_number'];
        }
    }

    return $responseData;
}

function approveUser($idUser) {
    global $pdo;
    try {
        $pdo->beginTransaction();

        // Get user role
        $stmt = $pdo->prepare("SELECT role FROM users WHERE idUser = ?");
        $stmt->execute([$idUser]);
        $user = $stmt->fetch();
        
        if (!$user) {
            $pdo->rollBack();
            return "fail";
        }

        // Update main users table
        $stmt = $pdo->prepare("UPDATE users SET status = 'ACTIVE' WHERE idUser = ?");
        $stmt->execute([$idUser]);

        // Synchronize with role-specific tables
        if ($user['role'] === 'FARMER') {
            $stmt = $pdo->prepare("UPDATE farmer SET accountStatus = 'active' WHERE idUser = ?");
            $stmt->execute([$idUser]);
        } elseif ($user['role'] === 'ADMIN_WAREHOUSE') {
            $stmt = $pdo->prepare("UPDATE admin_warehouse SET accountStatus = 'active' WHERE idUser = ?");
            $stmt->execute([$idUser]);
        }

        $pdo->commit();
        return "success";
    } catch (Exception $e) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    return ["status" => "fail", "error" => $e->getMessage()];
}

}

function getPendingUsers() {
    global $pdo;
    $stmt = $pdo->query("
        SELECT u.idUser, u.email, u.role, u.status,
               f.firstName, f.lastName, f.farmerCard,
               aw.rc_number
        FROM users u
        LEFT JOIN farmer f ON u.idUser = f.idUser
        LEFT JOIN admin_warehouse aw ON u.idUser = aw.idUser
        WHERE u.status = 'PENDING'
    ");
    return $stmt->fetchAll(PDO::FETCH_ASSOC);
}

function getAllUsers() {
    global $pdo;
    $stmt = $pdo->query("
        SELECT u.idUser, u.email, u.role, u.status, 
               f.firstName, f.lastName, f.farmerCard, f.accountStatus as farmerStatus,
               aw.rc_number, aw.accountStatus as adminStatus
        FROM users u
        LEFT JOIN farmer f ON u.idUser = f.idUser
        LEFT JOIN admin_warehouse aw ON u.idUser = aw.idUser
    ");
    return $stmt->fetchAll(PDO::FETCH_ASSOC);
}

function submitReAccessRequest($idUser, $reason, $justificationPath) {
    global $pdo;
    try {
        // Get idFarmer first
        $stmtFarmer = $pdo->prepare("SELECT idFarmer FROM farmer WHERE idUser = ?");
        $stmtFarmer->execute([$idUser]);
        $farmer = $stmtFarmer->fetch();
        
        if (!$farmer) return "fail_no_farmer";
        $idFarmer = $farmer['idFarmer'];

        $stmt = $pdo->prepare("INSERT INTO re_access_requests (idFarmer, reason, justificationPath, status) VALUES (?, ?, ?, 'PENDING')");
        $stmt->execute([$idFarmer, $reason, $justificationPath]);
        return "success";
    } catch (Exception $e) {
        return "fail";
    }
}

function getAllReAccessRequests() {
    global $pdo;
    try {
        $stmt = $pdo->query("
            SELECT 
                r.idRequest,
                r.idFarmer,
                r.reason,
                r.justificationPath,
                r.status,
                r.status,
                f.firstName,
                f.lastName,
                f.email,
                f.farmerCard,
                u.idUser
            FROM re_access_requests r
            INNER JOIN farmer f ON r.idFarmer = f.idFarmer
            INNER JOIN users u ON f.idUser = u.idUser
            ORDER BY r.idRequest DESC
        ");
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    } catch (Exception $e) {
        return [];
    }
}

function updateReAccessStatus($idRequest, $status) {
    global $pdo;
    try {
        $pdo->beginTransaction();
        
        // Get the request details first
        $stmt = $pdo->prepare("SELECT idFarmer FROM re_access_requests WHERE idRequest = ?");
        $stmt->execute([$idRequest]);
        $request = $stmt->fetch();
        
        if (!$request) {
            $pdo->rollBack();
            return "fail_not_found";
        }
        
        $idFarmer = $request['idFarmer'];
        
        // Update request status
        $stmt = $pdo->prepare("UPDATE re_access_requests SET status = ? WHERE idRequest = ?");
        $stmt->execute([$status, $idRequest]);
        
        if ($status === 'APPROVED') {
            // Reactivate the farmer account
            $stmt = $pdo->prepare("UPDATE farmer SET accountStatus = 'active', absenceCount = 0 WHERE idFarmer = ?");
            $stmt->execute([$idFarmer]);
            
            // Also update users table
            $stmt = $pdo->prepare("UPDATE users u INNER JOIN farmer f ON u.idUser = f.idUser SET u.status = 'ACTIVE' WHERE f.idFarmer = ?");
            $stmt->execute([$idFarmer]);
        } elseif ($status === 'REJECTED') {
            // Delete the user account
            $stmt = $pdo->prepare("SELECT idUser FROM farmer WHERE idFarmer = ?");
            $stmt->execute([$idFarmer]);
            $farmer = $stmt->fetch();
            
            if ($farmer) {
                $idUser = $farmer['idUser'];
                
                // Delete from farmer table
                $stmt = $pdo->prepare("DELETE FROM farmer WHERE idFarmer = ?");
                $stmt->execute([$idFarmer]);
                
                // Delete from users table
                $stmt = $pdo->prepare("DELETE FROM users WHERE idUser = ?");
                $stmt->execute([$idUser]);
            }
        }
        
        $pdo->commit();
        return "success";
    } catch (Exception $e) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        return "fail";
    }
}
?>
