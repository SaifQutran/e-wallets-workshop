<?php
$baseUrl = 'https://wallets-workshop.dev-options.com/api';
$response = file_get_contents("$baseUrl/login", false, stream_context_create([
    'http' => [
        'method' => 'POST',
        'header' => "Content-Type: application/json\r\nAccept: application/json\r\n",
        'content' => json_encode(['email' => 'mokhtar@gmail.com', 'password' => '123456'])
    ]
]));
$token = json_decode($response)->data->token;

$purchase = file_get_contents("$baseUrl/purchase", false, stream_context_create([
    'http' => [
        'method' => 'POST',
        'header' => "Content-Type: application/json\r\nAccept: application/json\r\nAuthorization: Bearer $token\r\n",
        'content' => json_encode(['wallet' => 'floosak', 'amount' => 10, 'items' => json_encode([['id'=>1, 'name'=>'test', 'quantity'=>1, 'price'=>10]])])
    ]
]));
echo $purchase;
