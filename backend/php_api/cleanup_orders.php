<?php
require_once __DIR__ . '/db.php';

echo "=== Cleaning up broken orders ===\n\n";

// Delete orders with invalid items_json (stored as 0)
$result = $mysqli->query("DELETE FROM orders WHERE items_json = '0' OR items_json = '' OR items_json IS NULL");

if ($result) {
    echo "Deleted " . $mysqli->affected_rows . " broken order(s) with invalid items data.\n";
    echo "\nThese orders had no item information and couldn't be fixed.\n";
    echo "Please place a new order to test the fix.\n\n";
} else {
    echo "Error cleaning up: " . $mysqli->error . "\n";
}

echo "=== Current Orders Status ===\n";
$result = $mysqli->query("SELECT COUNT(*) as count FROM orders");
$row = $result->fetch_assoc();
echo "Total valid orders remaining: " . $row['count'] . "\n\n";

echo "Backend fix applied! The bind_param types are now correct:\n";
echo "- items_json is now treated as string ('s') instead of double ('d')\n";
echo "\nNew orders will now properly save item details.\n";
?>
