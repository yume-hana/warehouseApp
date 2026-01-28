<?php
// admin_reaccess.php
require_once "db.php"; // PDO connection

// جلب كل الطلبات المعلقة
function getPendingRequests() {
    global $pdo;
    $sql = "
        SELECT r.idRequest, r.reason, r.justificationPath, r.status,
               f.idFarmer, u.email
        FROM re_access_request r
        JOIN farmer f ON r.idFarmer = f.idFarmer
        JOIN users u ON f.idUser = u.idUser
        WHERE r.status = 'PENDING'
    ";
    return $pdo->query($sql)->fetchAll(PDO::FETCH_ASSOC);
}

// قبول الطلب
function approveRequest($idRequest, $idFarmer) {
    global $pdo;
    try {
        $pdo->beginTransaction();

        $pdo->prepare(
            "UPDATE re_access_request SET status = 'APPROVED' WHERE idRequest = ?"
        )->execute([$idRequest]);

        $pdo->prepare(
            "UPDATE farmer SET accountStatus = 'ACTIVE' WHERE idFarmer = ?"
        )->execute([$idFarmer]);

        $pdo->commit();
        return "approved";
    } catch (Exception $e) {
        $pdo->rollBack();
        return "error";
    }
}

// رفض الطلب
function rejectRequest($idRequest, $idFarmer) {
    global $pdo;
    try {
        $pdo->beginTransaction();

        $pdo->prepare(
            "UPDATE re_access_request SET status = 'REJECTED' WHERE idRequest = ?"
        )->execute([$idRequest]);

        $pdo->prepare(
            "UPDATE farmer SET accountStatus = 'REJECTED' WHERE idFarmer = ?"
        )->execute([$idFarmer]);

        // حذف الحساب نهائياً
        $pdo->prepare("DELETE FROM farmer WHERE idFarmer = ?")
            ->execute([$idFarmer]);

        $pdo->prepare("DELETE FROM users WHERE idUser NOT IN (SELECT idUser FROM farmer)")
            ->execute();

        $pdo->commit();
        return "rejected";
    } catch (Exception $e) {
        $pdo->rollBack();
        return "error";
    }
}
