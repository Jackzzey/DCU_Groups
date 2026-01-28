<?php
require '../../config.php';

// 1. Get and validate return URL
$return = required_param('return', PARAM_URL);

$flutter_base_url = "http://revtrov-pc.tailcdc80.ts.net:52432/#/";
$allowed = [
    'http://localhost:52432/callback',
    $flutter_base_url . "academia",
    $flutter_base_url . "user/setup/academic",
];

if (!in_array($return, $allowed, true)) {
    throw new moodle_exception('invalidreturnurl', 'error');
}

require_login();

global $USER;

$payload = [
    'userid' => $USER->id,
    'email' => $USER->email,
    'ts' => time(),
];

$secret = getenv('MOODLE_REDIRECT_SECRET') ?: 'add-from-env-in-compose-later';
$payload['sig'] = hash_hmac('sha256', json_encode($payload), $secret);

$redirecturl = $return . '?' . http_build_query($payload);
redirect($redirecturl);
