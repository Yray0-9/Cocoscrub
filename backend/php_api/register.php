<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
  respond(false, 'Method not allowed', null, 405);
}

$body = read_json_body();
$name = trim($body['name'] ?? '');
$email = trim($body['email'] ?? '');
$phone = trim($body['phone'] ?? '');
$password = (string)($body['password'] ?? '');
$address = trim($body['address'] ?? '');

if ($name === '' || $email === '' || $phone === '' || $password === '') {
  respond(false, 'Missing required fields', null, 400);
}
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
  respond(false, 'Invalid email format', null, 400);
}

// Check if email already exists
$stmt = $mysqli->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
$stmt->bind_param('s', $email);
$stmt->execute();
$stmt->store_result();
if ($stmt->num_rows > 0) {
  $stmt->close();
  respond(false, 'Email is already registered');
}
$stmt->close();

$hash = password_hash($password, PASSWORD_BCRYPT);

$stmt = $mysqli->prepare('INSERT INTO users (name, email, phone, password_hash, address, user_type) VALUES (?, ?, ?, ?, ?, "customer")');
$stmt->bind_param('sssss', $name, $email, $phone, $hash, $address);
if (!$stmt->execute()) {
  $err = $stmt->error;
  $stmt->close();
  respond(false, 'Failed to create account: ' . $err, null, 500);
}
$newId = $stmt->insert_id;
$stmt->close();

respond(true, 'Account created', [
  'id' => $newId,
  'name' => $name,
  'email' => $email,
  'phone' => $phone,
  'address' => $address,
  'user_type' => 'customer'
]);
