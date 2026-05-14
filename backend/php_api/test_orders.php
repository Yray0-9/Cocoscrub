<?php
require_once __DIR__ . '/db.php';

// Get all orders with their items
$result = $mysqli->query("SELECT id, user_id, customer_name, status, items_json, total, created_at FROM orders ORDER BY id DESC LIMIT 5");

echo "=== Last 5 Orders ===\n\n";
if ($result->num_rows > 0) {
    while ($row = $result->fetch_assoc()) {
        echo "Order ID: " . $row['id'] . "\n";
        echo "User ID: " . $row['user_id'] . "\n";
        echo "Customer: " . $row['customer_name'] . "\n";
        echo "Status: " . $row['status'] . "\n";
        echo "Total: ₱" . $row['total'] . "\n";
        echo "Created: " . $row['created_at'] . "\n";
        echo "Items JSON: " . $row['items_json'] . "\n";
        echo "Items Decoded:\n";
        $items = json_decode($row['items_json'], true);
        if (is_array($items)) {
            foreach ($items as $item) {
                echo "  - " . ($item['name'] ?? 'NO NAME') . " | Qty: " . ($item['qty'] ?? '0') . " | Price: ₱" . ($item['price'] ?? '0') . "\n";
                echo "    Image: " . (isset($item['image']) ? (strlen($item['image']) > 50 ? substr($item['image'], 0, 50) . '...' : $item['image']) : 'NO IMAGE') . "\n";
            }
        } else {
            echo "  ERROR: Items is not an array!\n";
        }
        echo "\n" . str_repeat("-", 60) . "\n\n";
    }
} else {
    echo "No orders found in database.\n";
}
?>
