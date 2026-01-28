<?php
//getPenddimgUsers.php
header("Content-Type: application/json; charset=UTF-8");
include "DAOuser.php";

$users = getPendingUsers();
echo json_encode($users);
exit();
