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
if (in_array($origin, $allowed_hosts, true)) {
    header("Access-Control-Allow-Origin: $origin");
    header('Access-Control-Allow-Credentials: true');
    header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type, Authorization');
}

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

header('Content-Type: application/json');

$ticket = optional_param('ticket', '', PARAM_ALPHANUM);

if (!empty($ticket)) {
    $cache = cache::make('local_redirector', 'login_tokens');
    $moodle_userid = $cache->get($ticket);

    if ($moodle_userid) {
        $user = core_user::get_user($moodle_userid);
        complete_user_login($user);
        $cache->delete($ticket);
        
        echo json_encode([
            'status' => 'success',
            'user' => [
                'id' => $user->id,
                'username' => $user->username,
                'email' => $user->email,
                'fullname' => fullname($user)
            ]
        ]);
        exit();
    } else {
        http_response_code(403);
        echo json_encode(['error' => 'Invalid or expired auth ticket']);
        exit();
    }
}

global $USER;

if (isloggedin() && !isguestuser()) {
    echo json_encode([
        'status' => 'success',
        'user' => [
            'id' => $USER->id,
            'username' => $USER->username,
            'email' => $USER->email,
            'fullname' => fullname($USER)
        ]
    ]);
    exit();
}
http_response_code(401);
echo json_encode(['login_required' => true]);
exit();