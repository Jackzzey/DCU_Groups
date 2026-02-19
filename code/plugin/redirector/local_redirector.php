<?php
require '../../config.php';
require_once __DIR__ . '/classes/api_client.php';

if (!defined('DEBUG_DEVELOPER')) {
    define('DEBUG_DEVELOPER', 0);
}

$return = required_param('return', PARAM_URL);
$flutter_port = 5243;

$allowed_hosts = [
    'localhost',
    'groups-6627d.web.app',
    'groups-6627d.firebaseapp.com',
];

$allowed_routes = [
    '/academia',
    '/user/setup/academic',
    '/academia/teacher-setup',
];

$parsed = parse_url($return);

if (!$parsed || empty($parsed['host'])) {
    throw new moodle_exception('invalidreturnurl', 'error');
}

$host_valid = in_array($parsed['host'], $allowed_hosts, true);

if ($parsed['host'] === 'localhost') {
    $host_valid = $host_valid && isset($parsed['port']) && (int)$parsed['port'] === $flutter_port;
}

$route_valid = false;

if (!empty($parsed['fragment'])) {

    $fragment_route = strtok($parsed['fragment'], '?');

    foreach ($allowed_routes as $route) {
        if (strpos($fragment_route, $route) === 0) {
            $route_valid = true;
            break;
        }
    }
}


if (!$host_valid || !$route_valid) {
    debugging('Return URL: ' . $return, DEBUG_DEVELOPER);
    throw new moodle_exception('invalidreturnurl', 'error');
}



require_login();
global $USER, $DB;

$token = bin2hex(random_bytes(32));

$cache = cache::make('local_redirector', 'login_tokens');
$cache->set($token, $USER->id);

$connector = (strpos($return, '?') === false) ? '?' : '&';
$redirect_url = $return . $connector . 'auth_ticket=' . $token;

redirect($redirect_url);