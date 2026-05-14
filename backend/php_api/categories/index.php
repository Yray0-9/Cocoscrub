<?php
// Router wrapper to expose REST-like endpoints under /php_api/categories and /php_api/categories/{id}
// Delegates to categories.php in parent folder.

// Allow both /categories and /categories/{id}
$path = $_SERVER['PATH_INFO'] ?? '';
if ($path) {
  // Extract last segment as id if numeric
  $segments = explode('/', trim($path, '/'));
  $last = end($segments);
  if (is_numeric($last)) {
    $_GET['id'] = intval($last);
  }
}

require_once __DIR__ . '/../categories.php';
?>
