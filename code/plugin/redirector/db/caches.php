<?php
defined('MOODLE_INTERNAL') || die();

$definitions = [
    'login_tokens' => [
        'mode' => cache_store::MODE_APPLICATION,
        'simplekeys' => true,
        'simpledata' => true,
        'ttl' => 60, // 60 seconds
        'canstoreloadlocally' => true,
    ],
];