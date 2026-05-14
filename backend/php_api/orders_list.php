<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
  respond(false, 'Method not allowed', null, 405);
}

$userId = intval($_GET['user_id'] ?? 0);

if ($userId > 0) {
  $stmt = $mysqli->prepare('SELECT id, customer_name, phone, delivery_address, notes, payment_method, status, items_json, subtotal, delivery_fee, total, created_at FROM orders WHERE user_id = ? ORDER BY id DESC');
  $stmt->bind_param('i', $userId);
  $stmt->execute();
  $result = $stmt->get_result();
} else {
  // Admin/all-orders view: fetch everything when user_id is missing or zero
  $result = $mysqli->query('SELECT id, customer_name, phone, delivery_address, notes, payment_method, status, items_json, subtotal, delivery_fee, total, created_at FROM orders ORDER BY id DESC');
}
$orders = [];
while ($row = $result->fetch_assoc()) {
  $items = json_decode($row['items_json'], true);
  if (!is_array($items)) $items = [];
  $orders[] = [
    'id' => (int)$row['id'],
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
if (isset($stmt)) {
  $stmt->close();
}

respond(true, 'Orders fetched', $orders);
