<?php
require '../../config.php';
require_once __DIR__ . '/classes/api_client.php';

if (!defined('DEBUG_DEVELOPER')) {
    define('DEBUG_DEVELOPER', 0);
}

$return = required_param('return', PARAM_URL);
$flutter_port = '5243';
$flutter_base_url =
    'http://revtrov-pc.tailcdc80.ts.net:' . $flutter_port . '/#/';
$allowed = [
    'http://localhost:' . $flutter_port . '/callback',
    'http://localhost:' . $flutter_port . '/#/academia',
    'http://localhost:' . $flutter_port . '/#/user/setup/academic',
    $flutter_base_url . 'academia',
    $flutter_base_url . 'user/setup/academic',
];

if (!in_array($return, $allowed, true)) {
    debugging('Return URL: ' . $return, DEBUG_DEVELOPER);
    debugging('Allowed URLs: ' . print_r($allowed, true), DEBUG_DEVELOPER);
    throw new moodle_exception('invalidreturnurl', 'error');
}

require_login();

redirect($return);
