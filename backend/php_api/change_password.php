<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
  respond(false, 'Method not allowed', null, 405);
}

$body = read_json_body();
$id = intval($body['id'] ?? 0);
$currentPassword = (string)($body['current_password'] ?? '');
$newPassword = (string)($body['new_password'] ?? '');

if ($id <= 0 || $currentPassword === '' || $newPassword === '') {
  respond(false, 'Missing required fields', null, 400);
}
if (strlen($newPassword) < 8) {
  respond(false, 'New password must be at least 8 characters', null, 400);
}

$stmt = $mysqli->prepare('SELECT password_hash FROM users WHERE id = ? LIMIT 1');
$stmt->bind_param('i', $id);
$stmt->execute();
$result = $stmt->get_result();
$user = $result ? $result->fetch_assoc() : null;
$stmt->close();

if (!$user) {
  respond(false, 'User not found', null, 404);
}

if (!password_verify($currentPassword, $user['password_hash'])) {
  respond(false, 'Current password is incorrect', null, 401);
}

if (password_verify($newPassword, $user['password_hash'])) {
  respond(false, 'New password must be different from the current password', null, 400);
}

$newHash = password_hash($newPassword, PASSWORD_BCRYPT);
$stmt = $mysqli->prepare('UPDATE users SET password_hash = ? WHERE id = ?');
if (!$stmt) {
  respond(false, 'Failed to prepare update statement', null, 500);
}
$stmt->bind_param('si', $newHash, $id);
if (!$stmt->execute()) {
  $err = $stmt->error;
  $stmt->close();
  respond(false, 'Failed to update password: ' . $err, null, 500);
}
$stmt->close();

respond(true, 'Password updated successfully', null);
