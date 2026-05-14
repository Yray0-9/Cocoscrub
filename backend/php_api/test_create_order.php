<?php
// Test order creation
$testData = [
    'user_id' => 5,
    'customer_name' => 'Test User',
    'phone' => '09123456789',
    'delivery_address' => '123 Test Street, Test City',
    'notes' => 'Test order',
    'payment_method' => 'cod',
    'items' => [
        [
            'productId' => '1',
            'name' => 'Fresh Tomatoes',
            'qty' => 2,
            'price' => 80.0,
            'unit' => 'kg',
            'image' => 'test.jpg'
        ],
        [
            'productId' => '2',
            'name' => 'Organic Lettuce',
            'qty' => 1,
            'price' => 45.0,
            'unit' => 'pcs',
            'image' => 'test2.jpg'
        ]
    ],
    'subtotal' => 205.0,
    'deliveryFee' => 50.0
];

$ch = curl_init('http://localhost/agrilink_api/php_api/orders_create.php');
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/json']);
curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($testData));

$response = curl_exec($ch);
$httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
curl_close($ch);

echo "HTTP Code: $httpCode\n";
echo "Response: $response\n\n";

$result = json_decode($response, true);
if ($result && isset($result['ok']) && $result['ok'] === true) {
    echo "✓ Order created successfully!\n";
    echo "Order ID: " . ($result['data']['order_id'] ?? 'N/A') . "\n";
} else {
    echo "✗ Order creation failed!\n";
    echo "Error: " . ($result['message'] ?? 'Unknown error') . "\n";
}
?>
