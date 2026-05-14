<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
  respond(false, 'Method not allowed', null, 405);
}

$body = read_json_body();
$email = trim($body['email'] ?? '');
$password = (string)($body['password'] ?? '');

if ($email === '' || $password === '') {
  respond(false, 'Missing email or password', null, 400);
}

$stmt = $mysqli->prepare('SELECT id, name, email, phone, password_hash, address, user_type FROM users WHERE email = ? LIMIT 1');
$stmt->bind_param('s', $email);
$stmt->execute();
$result = $stmt->get_result();
$user = $result->fetch_assoc();
$stmt->close();

if (!$user) {
  respond(false, 'Invalid email or password', null, 401);
}

if (!password_verify($password, $user['password_hash'])) {
  respond(false, 'Invalid email or password', null, 401);
}

respond(true, 'Login successful', [
  'id' => (int)$user['id'],
  'name' => $user['name'],
  'email' => $user['email'],
  'phone' => $user['phone'],
  'address' => $user['address'] ?? '',
  'user_type' => $user['user_type']
]);
