<?php
// Lightweight Categories API backed by a local SQLite file.
// This is optional and independent from the MySQL users API.
// Endpoints:
// - GET    /php_api/categories.php              -> list categories
// - POST   /php_api/categories.php              -> create { name, icon }
// - PUT    /php_api/categories.php?id=ID        -> update { name, icon }
// - DELETE /php_api/categories.php?id=ID        -> delete

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');
header('Content-Type: application/json');
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') { http_response_code(200); exit(); }

// SQLite DB file path (relative to this script directory)
$DB_FILE = __DIR__ . '/agrilink.sqlite';

function respond($ok, $message, $data = null, $code = 200) {
  http_response_code($code);
  echo json_encode([ 'ok' => $ok, 'message' => $message, 'data' => $data ]);
  exit();
}

function read_json_body() {
  $raw = file_get_contents('php://input');
  $data = json_decode($raw, true);
  if (!is_array($data)) $data = [];
  return $data;
}

// Ensure database exists and open connection (SQLite3 or PDO fallback)
$db = null;
if (class_exists('SQLite3')) {
  try { $db = new SQLite3($DB_FILE); } catch (Exception $e) { respond(false, 'Failed to open SQLite3: ' . $e->getMessage(), null, 500); }
  $driver = 'sqlite3';
} elseif (extension_loaded('pdo_sqlite')) {
  try { $db = new PDO('sqlite:' . $DB_FILE); $db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION); } catch (Exception $e) { respond(false, 'Failed to open PDO SQLite: ' . $e->getMessage(), null, 500); }
  $driver = 'pdo';
} else {
  respond(false, 'SQLite extension not enabled. Enable sqlite3 or pdo_sqlite in php.ini.', null, 500);
}

// Create categories table if not exists
if ($driver === 'sqlite3') {
  $db->exec('CREATE TABLE IF NOT EXISTS categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    icon TEXT
  )');
} else {
  $db->exec('CREATE TABLE IF NOT EXISTS categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    icon TEXT
  )');
}

$method = $_SERVER['REQUEST_METHOD'];
$id = isset($_GET['id']) ? intval($_GET['id']) : null;

if ($method === 'GET') {
  $rows = [];
  if ($driver === 'sqlite3') {
    $result = $db->query('SELECT id, name, icon FROM categories ORDER BY name ASC');
    if ($result) { while ($row = $result->fetchArray(SQLITE3_ASSOC)) { $rows[] = $row; } }
  } else {
    $stmt = $db->query('SELECT id, name, icon FROM categories ORDER BY name ASC');
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
  }
  respond(true, 'OK', $rows);
}

if ($method === 'POST') {
  $body = read_json_body();
  $name = trim($body['name'] ?? '');
  $icon = trim($body['icon'] ?? 'category');
  if ($name === '') respond(false, 'Name is required', null, 400);
  // Duplicate check
  if ($driver === 'sqlite3') {
    $stmt = $db->prepare('SELECT id FROM categories WHERE LOWER(name)=LOWER(:name) LIMIT 1');
    $stmt->bindValue(':name', $name, SQLITE3_TEXT);
    $dup = $stmt->execute();
    $exists = $dup && $dup->fetchArray(SQLITE3_ASSOC);
  } else {
    $stmt = $db->prepare('SELECT id FROM categories WHERE LOWER(name)=LOWER(:name) LIMIT 1');
    $stmt->bindValue(':name', $name, PDO::PARAM_STR);
    $stmt->execute();
    $exists = $stmt->fetch(PDO::FETCH_ASSOC);
  }
  if ($exists) respond(false, 'Duplicate category name', null, 409);

  if ($driver === 'sqlite3') {
    $stmt = $db->prepare('INSERT INTO categories(name, icon) VALUES(:name, :icon)');
    $stmt->bindValue(':name', $name, SQLITE3_TEXT);
    $stmt->bindValue(':icon', $icon, SQLITE3_TEXT);
    $ok = $stmt->execute();
    if (!$ok) respond(false, 'Insert failed', null, 500);
    $newId = $db->lastInsertRowID();
  } else {
    $stmt = $db->prepare('INSERT INTO categories(name, icon) VALUES(:name, :icon)');
    $stmt->bindValue(':name', $name, PDO::PARAM_STR);
    $stmt->bindValue(':icon', $icon, PDO::PARAM_STR);
    $stmt->execute();
    $newId = (int)$db->lastInsertId();
  }
  respond(true, 'Created', [ 'id' => $newId, 'name' => $name, 'icon' => $icon ], 201);
}

if ($method === 'PUT') {
  if ($id === null) respond(false, 'Missing id', null, 400);
  $body = read_json_body();
  $name = trim($body['name'] ?? '');
  $icon = isset($body['icon']) ? trim($body['icon']) : null;
  if ($name === '') respond(false, 'Name is required', null, 400);
  // Duplicate check excluding current id
  if ($driver === 'sqlite3') {
    $stmt = $db->prepare('SELECT id FROM categories WHERE LOWER(name)=LOWER(:name) AND id != :id LIMIT 1');
    $stmt->bindValue(':name', $name, SQLITE3_TEXT);
    $stmt->bindValue(':id', $id, SQLITE3_INTEGER);
    $dup = $stmt->execute();
    $exists = $dup && $dup->fetchArray(SQLITE3_ASSOC);
  } else {
    $stmt = $db->prepare('SELECT id FROM categories WHERE LOWER(name)=LOWER(:name) AND id != :id LIMIT 1');
    $stmt->bindValue(':name', $name, PDO::PARAM_STR);
    $stmt->bindValue(':id', $id, PDO::PARAM_INT);
    $stmt->execute();
    $exists = $stmt->fetch(PDO::FETCH_ASSOC);
  }
  if ($exists) respond(false, 'Duplicate category name', null, 409);

  if ($driver === 'sqlite3') {
    $stmt = $db->prepare('UPDATE categories SET name = :name, icon = :icon WHERE id = :id');
    $stmt->bindValue(':name', $name, SQLITE3_TEXT);
    $stmt->bindValue(':icon', $icon ?? 'category', SQLITE3_TEXT);
    $stmt->bindValue(':id', $id, SQLITE3_INTEGER);
    $res = $stmt->execute();
    if (!$res || $db->changes() === 0) respond(false, 'Update failed', null, 404);
  } else {
    $stmt = $db->prepare('UPDATE categories SET name = :name, icon = :icon WHERE id = :id');
    $stmt->bindValue(':name', $name, PDO::PARAM_STR);
    $stmt->bindValue(':icon', ($icon ?? 'category'), PDO::PARAM_STR);
    $stmt->bindValue(':id', $id, PDO::PARAM_INT);
    $stmt->execute();
    if ($stmt->rowCount() === 0) respond(false, 'Update failed', null, 404);
  }
  respond(true, 'Updated', [ 'id' => $id, 'name' => $name, 'icon' => $icon ?? 'category' ]);
}

if ($method === 'DELETE') {
  if ($id === null) respond(false, 'Missing id', null, 400);
  if ($driver === 'sqlite3') {
    $stmt = $db->prepare('DELETE FROM categories WHERE id = :id');
    $stmt->bindValue(':id', $id, SQLITE3_INTEGER);
    $res = $stmt->execute();
    if (!$res || $db->changes() === 0) respond(false, 'Delete failed', null, 404);
  } else {
    $stmt = $db->prepare('DELETE FROM categories WHERE id = :id');
    $stmt->bindValue(':id', $id, PDO::PARAM_INT);
    $stmt->execute();
    if ($stmt->rowCount() === 0) respond(false, 'Delete failed', null, 404);
  }
  respond(true, 'Deleted');
}

respond(false, 'Method not allowed', null, 405);

?>
