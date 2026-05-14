<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
  respond(false, 'Method not allowed', null, 405);
}

// Ensure the optional profile_image column exists for existing databases.
function ensure_profile_image_column(mysqli $mysqli) {
  $col = $mysqli->query("SHOW COLUMNS FROM `users` LIKE 'profile_image'");
  if ($col && $col->num_rows === 0) {
    $mysqli->query("ALTER TABLE `users` ADD COLUMN `profile_image` LONGTEXT NULL AFTER `address`");
  }
  if ($col) {
    $col->close();
  }
}

ensure_profile_image_column($mysqli);

$body = read_json_body();
$id = intval($body['id'] ?? 0);
$name = trim($body['name'] ?? '');
$email = trim($body['email'] ?? '');
$phone = trim($body['phone'] ?? '');
$address = trim($body['address'] ?? '');
$profileImage = (string)($body['profile_image'] ?? '');

if ($id <= 0 || $name === '' || $email === '' || $phone === '') {
  respond(false, 'Missing required fields', null, 400);
}
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
  respond(false, 'Invalid email format', null, 400);
}

// Ensure user exists
$stmt = $mysqli->prepare('SELECT id FROM users WHERE id = ? LIMIT 1');
$stmt->bind_param('i', $id);
$stmt->execute();
$result = $stmt->get_result();
if (!$result || $result->num_rows === 0) {
  $stmt->close();
  respond(false, 'User not found', null, 404);
}
$stmt->close();

// Ensure email is unique (if changed)
$stmt = $mysqli->prepare('SELECT id FROM users WHERE email = ? AND id <> ? LIMIT 1');
$stmt->bind_param('si', $email, $id);
$stmt->execute();
$result = $stmt->get_result();
if ($result && $result->num_rows > 0) {
  $stmt->close();
  respond(false, 'Email is already used by another account', null, 409);
}
$stmt->close();

$stmt = $mysqli->prepare('UPDATE users SET name = ?, email = ?, phone = ?, address = ?, profile_image = ? WHERE id = ?');
if (!$stmt) {
  respond(false, 'Failed to prepare update statement', null, 500);
}
$stmt->bind_param('sssssi', $name, $email, $phone, $address, $profileImage, $id);
if (!$stmt->execute()) {
  $err = $stmt->error;
  $stmt->close();
  respond(false, 'Failed to update profile: ' . $err, null, 500);
}
$stmt->close();

$stmt = $mysqli->prepare('SELECT id, name, email, phone, address, profile_image, user_type FROM users WHERE id = ? LIMIT 1');
$stmt->bind_param('i', $id);
$stmt->execute();
$result = $stmt->get_result();
$user = $result ? $result->fetch_assoc() : null;
$stmt->close();

respond(true, 'Profile updated', $user);
