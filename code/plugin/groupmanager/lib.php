<?php
defined('MOODLE_INTERNAL') || die();

require_once(__DIR__ . '/classes/api_client.php');
require_once(__DIR__ . '/renderer.php');

function block_groupmanager_get_default_api_url() {
    return getenv('MOODLE_DJANGO_API') ?: 'http://server:8082/api/test';
}

function block_groupmanager_get_test_urls() {
    return [
        'Django Container (server:8082)' => 'http://server:8082/api/test',
        'Django Container by Name (django-server:8082)' => 'http://django-server:8082/api/test',
    ];
}

function block_groupmanager_get_batch_endpoints() {
    $base = 'http://server:8082/';
    return [
        'api/test' => 'Test endpoint',
        'api/debug' => 'Debug endpoint',
        'api/health' => 'Health check',
        'admin/' => 'Django admin',
    ];
}

function block_groupmanager_process_form_submission($default_url) {
    if (!isset($_POST['test_default']) && !isset($_POST['test_connection'])) {
        return null;
    }
    
    if (isset($_POST['test_default'])) {
        return $default_url;
    }
    
    if (isset($_POST['test_connection']) && !empty($_POST['api_url'])) {
        return trim($_POST['api_url']);
    }
    
    return $default_url;
}