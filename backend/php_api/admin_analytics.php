<?php
require_once __DIR__ . '/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
  respond(false, 'Method not allowed', null, 405);
}

// Get period filter (today, week, month, year, all)
$period = isset($_GET['period']) ? strtolower(trim($_GET['period'])) : 'all';

// Build date filter based on period (with table alias 'o.')
$dateFilter = '';
// Build date filter without table alias for queries without alias
$dateFilterSimple = '';
switch ($period) {
  case 'today':
    $dateFilter = 'DATE(o.created_at) = CURDATE()';
    $dateFilterSimple = 'DATE(created_at) = CURDATE()';
    break;
  case 'week':
    $dateFilter = 'YEARWEEK(o.created_at, 1) = YEARWEEK(CURDATE(), 1)';
    $dateFilterSimple = 'YEARWEEK(created_at, 1) = YEARWEEK(CURDATE(), 1)';
    break;
  case 'month':
    $dateFilter = 'YEAR(o.created_at) = YEAR(CURDATE()) AND MONTH(o.created_at) = MONTH(CURDATE())';
    $dateFilterSimple = 'YEAR(created_at) = YEAR(CURDATE()) AND MONTH(created_at) = MONTH(CURDATE())';
    break;
  case 'year':
    $dateFilter = 'YEAR(o.created_at) = YEAR(CURDATE())';
    $dateFilterSimple = 'YEAR(created_at) = YEAR(CURDATE())';
    break;
  default:
    $dateFilter = '1=1'; // all time
    $dateFilterSimple = '1=1';
}

// 1. Revenue Metrics
$revenueQuery = "
  SELECT 
    COUNT(*) as total_orders,
    COALESCE(SUM(o.total), 0) as total_revenue,
    COALESCE(AVG(o.total), 0) as avg_order_value,
    COALESCE(SUM(o.subtotal), 0) as products_revenue,
    COALESCE(SUM(o.delivery_fee), 0) as delivery_revenue
  FROM orders o
  WHERE $dateFilter
";
$result = $mysqli->query($revenueQuery);
$revenue = $result->fetch_assoc();

// 2. Sales by Day (last 7 days or period-specific)
$salesByDayQuery = "
  SELECT 
    DATE(created_at) as date,
    COUNT(*) as orders,
    COALESCE(SUM(total), 0) as revenue
  FROM orders
  WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
  GROUP BY DATE(created_at)
  ORDER BY date ASC
";
$result = $mysqli->query($salesByDayQuery);
$salesByDay = [];
while ($row = $result->fetch_assoc()) {
  $salesByDay[] = [
    'date' => $row['date'],
    'orders' => (int)$row['orders'],
    'revenue' => (float)$row['revenue'],
  ];
}

// 3. Top Selling Products (from order items)
$result = $mysqli->query("SELECT items_json FROM orders WHERE $dateFilterSimple");
$productCounts = [];
while ($row = $result->fetch_assoc()) {
  $items = json_decode($row['items_json'], true);
  if (is_array($items)) {
    foreach ($items as $item) {
      $prodId = $item['productId'] ?? '';
      if ($prodId) {
        if (!isset($productCounts[$prodId])) {
          $productCounts[$prodId] = [
            'name' => $item['name'] ?? 'Unknown',
            'image' => $item['image'] ?? '',
            'price' => (float)($item['price'] ?? 0),
            'qty' => 0,
            'orders' => 0,
          ];
        }
        $productCounts[$prodId]['qty'] += (int)($item['qty'] ?? 0);
        $productCounts[$prodId]['orders']++;
      }
    }
  }
}
// Sort by quantity sold
usort($productCounts, function($a, $b) {
  return $b['qty'] - $a['qty'];
});
$topProducts = array_slice($productCounts, 0, 10);

// 4. Category Performance (from order items)
$categoryCounts = [];
$result = $mysqli->query("SELECT items_json FROM orders WHERE $dateFilterSimple");
while ($row = $result->fetch_assoc()) {
  $items = json_decode($row['items_json'], true);
  if (is_array($items)) {
    foreach ($items as $item) {
      $category = 'General'; // Default category
      if (!isset($categoryCounts[$category])) {
        $categoryCounts[$category] = ['order_count' => 0, 'revenue' => 0];
      }
      $categoryCounts[$category]['order_count']++;
      $categoryCounts[$category]['revenue'] += (float)($item['price'] ?? 0) * (int)($item['qty'] ?? 0);
    }
  }
}
$categories = [];
foreach ($categoryCounts as $name => $data) {
  $categories[] = [
    'name' => $name,
    'order_count' => $data['order_count'],
    'revenue' => $data['revenue'],
  ];
}

// 5. Order Status Breakdown
$statusQuery = "
  SELECT
    status,
    COUNT(*) as count,
    COALESCE(SUM(total), 0) as revenue
  FROM orders
  WHERE $dateFilterSimple
  GROUP BY status
";
$result = $mysqli->query($statusQuery);
$orderStatus = [];
while ($row = $result->fetch_assoc()) {
  $orderStatus[$row['status']] = [
    'count' => (int)$row['count'],
    'revenue' => (float)$row['revenue'],
  ];
}

// 6. Customer Statistics
$customerQuery = "
  SELECT
    COUNT(DISTINCT user_id) as unique_customers,
    COUNT(*) / COUNT(DISTINCT user_id) as avg_orders_per_customer
  FROM orders
  WHERE $dateFilterSimple
";
$result = $mysqli->query($customerQuery);
$customerStats = $result->fetch_assoc();

// 7. Payment Method Distribution
$paymentQuery = "
  SELECT
    payment_method,
    COUNT(*) as count,
    COALESCE(SUM(total), 0) as revenue
  FROM orders
  WHERE $dateFilterSimple
  GROUP BY payment_method
";
$result = $mysqli->query($paymentQuery);
$paymentMethods = [];
while ($row = $result->fetch_assoc()) {
  $paymentMethods[] = [
    'method' => $row['payment_method'],
    'count' => (int)$row['count'],
    'revenue' => (float)$row['revenue'],
  ];
}

// 8. Growth Comparison (current vs previous period)
$previousPeriodFilter = '';
switch ($period) {
  case 'today':
    $previousPeriodFilter = 'DATE(created_at) = DATE_SUB(CURDATE(), INTERVAL 1 DAY)';
    break;
  case 'week':
    $previousPeriodFilter = 'YEARWEEK(created_at, 1) = YEARWEEK(DATE_SUB(CURDATE(), INTERVAL 1 WEEK), 1)';
    break;
  case 'month':
    $previousPeriodFilter = 'YEAR(created_at) = YEAR(DATE_SUB(CURDATE(), INTERVAL 1 MONTH)) AND MONTH(created_at) = MONTH(DATE_SUB(CURDATE(), INTERVAL 1 MONTH))';
    break;
  case 'year':
    $previousPeriodFilter = 'YEAR(created_at) = YEAR(DATE_SUB(CURDATE(), INTERVAL 1 YEAR))';
    break;
}

$growth = ['revenue' => 0, 'orders' => 0];
if ($previousPeriodFilter !== '') {
  $previousQuery = "
    SELECT 
      COUNT(*) as orders,
      COALESCE(SUM(total), 0) as revenue
    FROM orders
    WHERE $previousPeriodFilter
  ";
  $result = $mysqli->query($previousQuery);
  $previous = $result->fetch_assoc();
  
  if ($previous['revenue'] > 0) {
    $growth['revenue'] = (($revenue['total_revenue'] - $previous['revenue']) / $previous['revenue']) * 100;
  }
  if ($previous['orders'] > 0) {
    $growth['orders'] = (($revenue['total_orders'] - $previous['orders']) / $previous['orders']) * 100;
  }
}

respond(true, 'Analytics data fetched', [
  'period' => $period,
  'revenue' => [
    'total_orders' => (int)$revenue['total_orders'],
    'total_revenue' => (float)$revenue['total_revenue'],
    'avg_order_value' => (float)$revenue['avg_order_value'],
    'products_revenue' => (float)$revenue['products_revenue'],
    'delivery_revenue' => (float)$revenue['delivery_revenue'],
  ],
  'sales_by_day' => $salesByDay,
  'top_products' => $topProducts,
  'categories' => $categories,
  'order_status' => $orderStatus,
  'customer_stats' => [
    'unique_customers' => (int)$customerStats['unique_customers'],
    'avg_orders_per_customer' => (float)$customerStats['avg_orders_per_customer'],
  ],
  'payment_methods' => $paymentMethods,
  'growth' => $growth,
]);
?>
