<?php
require '../../config.php';
require_once __DIR__ . '/classes/api_client.php';

$allowed_hosts = [
    'http://localhost:5243',
    'http://revtrov-pc.tailcdc80.ts.net:5243',
    'http://lenny.tailcd756f.ts.net:5243',
    'https://groups-6627d.web.app',
    'https://groups-6627d.firebaseapp.com',
];

$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
if ($origin === '' || in_array($origin, $allowed_hosts, true)) {
    header("Access-Control-Allow-Origin: " . ($origin ?: '*'));
    header('Access-Control-Allow-Credentials: true');
    header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type, Authorization');
}

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

header('Content-Type: application/json');

$ping = optional_param('check', '', PARAM_TEXT);

$response = [
    'status' => 'ok',
    'ping' => $ping ?: 'pong',
];

http_response_code(200);
echo json_encode($response);
exit();
