<?php
include "db.php";
$stmt = $pdo->query("SHOW TABLES"); $tables = $stmt->fetchAll(PDO::FETCH_COLUMN);
foreach ($tables as $table) { echo "--- $table ---\n"; $s = $pdo->query("DESCRIBE $table"); foreach($s->fetchAll() as $c) { echo $c['Field']." (".$c['Type'].")\n"; } echo "\n"; }
