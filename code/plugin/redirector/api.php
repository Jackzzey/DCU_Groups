<?php
require '../../config.php';
require_once __DIR__ . '/classes/api_client.php';

$allowed_hosts = [
    'http://localhost:5243',
    'http://revtrov-pc.tailcdc80.ts.net:5243',
    'http://revtrov-pc.tailcdc80.ts.net:8080',
];

$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
if (in_array($origin, $allowed_hosts, true)) {
    header("Access-Control-Allow-Origin: $origin");
    header('Access-Control-Allow-Credentials: true');
    header(
        'Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS'
    );
    header('Access-Control-Allow-Headers: Content-Type, Authorization');
}

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

header('Content-Type: application/json');

global $USER;

if (!isloggedin() || isguestuser()) {
    http_response_code(401);
    echo json_encode([
        'login_required' => true,
    ]);
    exit();
}

$courseid = optional_param('courseid', 0, PARAM_INT);
$userid = optional_param('userid', 0, PARAM_INT);

try {
    if ($courseid) {
        $payload = \local_redirector\api_client::get_course($courseid);
    } elseif ($userid) {
        $payload = \local_redirector\api_client::get_user($userid);
    } else {
        $payload = \local_redirector\api_client::get_courses($USER->id);
    }

    \local_redirector\api_client::send_to_json($payload);
} catch (\Exception $e) {
    http_response_code(400);
    echo json_encode(['error' => $e->getMessage()]);
    exit();
}
