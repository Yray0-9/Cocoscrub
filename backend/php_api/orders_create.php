<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
  respond(false, 'Method not allowed', null, 405);
}

$body = read_json_body();
$userId = intval($body['user_id'] ?? 0);
$customerName = trim($body['customer_name'] ?? '');
$phone = trim($body['phone'] ?? '');
$deliveryAddress = trim($body['delivery_address'] ?? '');
$notes = trim($body['notes'] ?? '');
$paymentMethod = trim($body['payment_method'] ?? 'cod');
$items = $body['items'] ?? [];
$subtotal = isset($body['subtotal']) ? floatval($body['subtotal']) : 0.0;
$deliveryFee = isset($body['delivery_fee']) ? floatval($body['delivery_fee']) : 0.0;
$total = $subtotal + $deliveryFee;

if ($userId <= 0 || $customerName === '' || $phone === '' || $deliveryAddress === '' || !is_array($items) || empty($items)) {
  respond(false, 'Missing required fields', null, 400);
}

$itemsJson = json_encode($items);
$stmt = $mysqli->prepare('INSERT INTO orders (user_id, customer_name, phone, delivery_address, notes, payment_method, status, items_json, subtotal, delivery_fee, total) VALUES (?, ?, ?, ?, ?, ?, "pending", ?, ?, ?, ?)');
if (!$stmt) {
  respond(false, 'Failed to prepare statement', null, 500);
}
$stmt->bind_param('issssssddd', $userId, $customerName, $phone, $deliveryAddress, $notes, $paymentMethod, $itemsJson, $subtotal, $deliveryFee, $total);
if (!$stmt->execute()) {
  $err = $stmt->error;
  $stmt->close();
  respond(false, 'Failed to create order: ' . $err, null, 500);
}
$orderId = $stmt->insert_id;
$stmt->close();

respond(true, 'Order created', ['order_id' => $orderId, 'status' => 'pending']);
