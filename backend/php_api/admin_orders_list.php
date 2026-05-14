<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
  respond(false, 'Method not allowed', null, 405);
}

// Admin endpoint - fetches ALL orders across all users
// Optionally filter by status
$status = isset($_GET['status']) ? trim($_GET['status']) : '';

if ($status !== '') {
  $stmt = $mysqli->prepare('SELECT id, user_id, customer_name, phone, delivery_address, notes, payment_method, status, items_json, subtotal, delivery_fee, total, created_at FROM orders WHERE status = ? ORDER BY id DESC');
  $stmt->bind_param('s', $status);
} else {
  $stmt = $mysqli->prepare('SELECT id, user_id, customer_name, phone, delivery_address, notes, payment_method, status, items_json, subtotal, delivery_fee, total, created_at FROM orders ORDER BY id DESC');
}

$stmt->execute();
$result = $stmt->get_result();
$orders = [];

while ($row = $result->fetch_assoc()) {
  $items = json_decode($row['items_json'], true);
  if (!is_array($items)) $items = [];
  
  $orders[] = [
    'id' => (int)$row['id'],
    'user_id' => (int)$row['user_id'],
    'customer_name' => $row['customer_name'],
    'phone' => $row['phone'],
    'delivery_address' => $row['delivery_address'],
    'notes' => $row['notes'],
    'payment_method' => $row['payment_method'],
    'status' => $row['status'],
    'items' => $items,
    'subtotal' => (float)$row['subtotal'],
    'delivery_fee' => (float)$row['delivery_fee'],
    'total' => (float)$row['total'],
    'created_at' => $row['created_at'],
  ];
}

$stmt->close();
respond(true, 'Orders fetched', $orders);
?>
