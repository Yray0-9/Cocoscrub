<?php
// CORS headers (allow from emulator/device during development)
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');
header('Content-Type: application/json');
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
  http_response_code(200);
  exit();
}

// ---- Database configuration ----
// If you changed your MySQL password/port in XAMPP, update these values.
$DB_HOST = getenv('AGRILINK_DB_HOST') ?: '127.0.0.1'; // force TCP to avoid socket/named-pipe issues
$DB_PORT = intval(getenv('AGRILINK_DB_PORT') ?: '3306');
$DB_NAME = getenv('AGRILINK_DB_NAME') ?: 'agrilink_db';
$DB_USER = getenv('AGRILINK_DB_USER') ?: 'root';
$DB_PASS = getenv('AGRILINK_DB_PASS') ?: '';

// Establish connection (with a small fallback strategy)
$mysqli = @new mysqli($DB_HOST, $DB_USER, $DB_PASS, '', $DB_PORT);
if ($mysqli->connect_errno) {
  // Fallback to localhost if 127.0.0.1 failed
  $mysqli = @new mysqli('localhost', $DB_USER, $DB_PASS, '', $DB_PORT);
}

if ($mysqli->connect_errno) {
  http_response_code(500);
  echo json_encode([
    'ok' => false,
    'message' => 'DB connection failed: ' . $mysqli->connect_error . ' (host=' . ($DB_HOST) . ', port=' . $DB_PORT . ')'
  ]);
  exit();
}

// Ensure database exists then select it
$mysqli->query("CREATE DATABASE IF NOT EXISTS `" . $mysqli->real_escape_string($DB_NAME) . "` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
if (!$mysqli->select_db($DB_NAME)) {
  http_response_code(500);
  echo json_encode(['ok' => false, 'message' => 'Unable to select database: ' . $DB_NAME]);
  exit();
}

// Minimal bootstrap: ensure `users` table exists
$mysqli->query("CREATE TABLE IF NOT EXISTS `users` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(120) NOT NULL,
  `email` VARCHAR(160) NOT NULL UNIQUE,
  `phone` VARCHAR(40) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `address` TEXT,
  `profile_image` LONGTEXT NULL,
  `user_type` ENUM('customer','admin') NOT NULL DEFAULT 'customer',
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;");

// Orders table
$mysqli->query("CREATE TABLE IF NOT EXISTS `orders` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT NOT NULL,
  `customer_name` VARCHAR(160) NOT NULL,
  `phone` VARCHAR(40) NOT NULL,
  `delivery_address` TEXT NOT NULL,
  `notes` TEXT,
  `payment_method` VARCHAR(40) NOT NULL DEFAULT 'cod',
  `status` ENUM('pending','confirmed','delivering','completed','cancelled') NOT NULL DEFAULT 'pending',
  `items_json` LONGTEXT NOT NULL,
  `subtotal` DECIMAL(10,2) NOT NULL DEFAULT 0,
  `delivery_fee` DECIMAL(10,2) NOT NULL DEFAULT 0,
  `total` DECIMAL(10,2) NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;");

function read_json_body() {
  $raw = file_get_contents('php://input');
  $data = json_decode($raw, true);
  if (!is_array($data)) $data = [];
  return $data;
}

function respond($ok, $message, $data = null, $code = 200) {
  http_response_code($code);
  echo json_encode([ 'ok' => $ok, 'message' => $message, 'data' => $data ]);
  exit();
}
?>
