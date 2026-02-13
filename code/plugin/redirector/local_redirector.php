<?php
require '../../config.php';
require_once __DIR__ . '/classes/api_client.php';

if (!defined('DEBUG_DEVELOPER')) {
    define('DEBUG_DEVELOPER', 0);
}

$return = required_param('return', PARAM_URL);
$flutter_base_url = 'https://groups-6627d.web.app' . '/#/';
$flutter_base_url_alt = 'https://groups-6627d.firebaseapp.com' . '/#/';
$allowed = [
    'http://localhost:' . $flutter_port . '/callback',
    'http://localhost:' . $flutter_port . '/#/academia',
    'http://localhost:' . $flutter_port . '/#/user/setup/academic',
    $flutter_base_url . 'academia',
    $flutter_base_url . 'user/setup/academic',
    $flutter_base_url_alt . 'academia',
    $flutter_base_url_alt . 'user/setup/academic',
];

if (!in_array($return, $allowed, true)) {
    debugging('Return URL: ' . $return, DEBUG_DEVELOPER);
    debugging('Allowed URLs: ' . print_r($allowed, true), DEBUG_DEVELOPER);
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