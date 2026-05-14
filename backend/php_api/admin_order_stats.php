<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
  respond(false, 'Method not allowed', null, 405);
}

// Get overall statistics
$totalOrders = 0;
$totalRevenue = 0.0;
$statusCounts = [
  'pending' => 0,
  'confirmed' => 0,
  'delivering' => 0,
  'completed' => 0,
  'cancelled' => 0,
];

// Count total orders and revenue
$result = $mysqli->query('SELECT COUNT(*) as count, SUM(total) as revenue FROM orders');
if ($row = $result->fetch_assoc()) {
  $totalOrders = (int)$row['count'];
  $totalRevenue = (float)($row['revenue'] ?? 0);
}

// Count by status
$result = $mysqli->query('SELECT status, COUNT(*) as count FROM orders GROUP BY status');
while ($row = $result->fetch_assoc()) {
  $status = strtolower($row['status']);
  if (isset($statusCounts[$status])) {
    $statusCounts[$status] = (int)$row['count'];
  }
}

// Get today's orders
$result = $mysqli->query('SELECT COUNT(*) as count, SUM(total) as revenue FROM orders WHERE DATE(created_at) = CURDATE()');
$todayOrders = 0;
$todayRevenue = 0.0;
if ($row = $result->fetch_assoc()) {
  $todayOrders = (int)$row['count'];
  $todayRevenue = (float)($row['revenue'] ?? 0);
}

// Get this month's orders
$result = $mysqli->query('SELECT COUNT(*) as count, SUM(total) as revenue FROM orders WHERE YEAR(created_at) = YEAR(CURDATE()) AND MONTH(created_at) = MONTH(CURDATE())');
$monthOrders = 0;
$monthRevenue = 0.0;
if ($row = $result->fetch_assoc()) {
  $monthOrders = (int)$row['count'];
  $monthRevenue = (float)($row['revenue'] ?? 0);
}

respond(true, 'Statistics fetched', [
  'total_orders' => $totalOrders,
  'total_revenue' => $totalRevenue,
  'status_counts' => $statusCounts,
  'today' => [
    'orders' => $todayOrders,
    'revenue' => $todayRevenue,
  ],
  'month' => [
    'orders' => $monthOrders,
    'revenue' => $monthRevenue,
  ],
]);
?>
