<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
  respond(false, 'Method not allowed', null, 405);
}

$body = read_json_body();
$orderId = intval($body['order_id'] ?? 0);
$newStatus = trim($body['status'] ?? '');

// Validate inputs
if ($orderId <= 0) {
  respond(false, 'Invalid order ID', null, 400);
}

$allowedStatuses = ['pending', 'confirmed', 'delivering', 'completed', 'cancelled'];
if (!in_array(strtolower($newStatus), $allowedStatuses)) {
  respond(false, 'Invalid status. Allowed: pending, confirmed, delivering, completed, cancelled', null, 400);
}

// Update the order status
$stmt = $mysqli->prepare('UPDATE orders SET status = ? WHERE id = ?');
if (!$stmt) {
  respond(false, 'Failed to prepare statement', null, 500);
}

$statusLower = strtolower($newStatus);
$stmt->bind_param('si', $statusLower, $orderId);

if (!$stmt->execute()) {
  $err = $stmt->error;
  $stmt->close();
  respond(false, 'Failed to update order: ' . $err, null, 500);
}

$affected = $stmt->affected_rows;
$stmt->close();

if ($affected === 0) {
  respond(false, 'Order not found or status unchanged', null, 404);
}

respond(true, 'Order status updated successfully', [
  'order_id' => $orderId,
  'new_status' => $statusLower
]);
?>
