<?php
// Test order listing for user_id 5
$ch = curl_init('http://localhost/agrilink_api/php_api/orders_list.php?user_id=5');
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);

$response = curl_exec($ch);
$httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
curl_close($ch);

echo "HTTP Code: $httpCode\n";
echo "Response:\n";
print_r(json_decode($response, true));
?>
