<?php
defined('MOODLE_INTERNAL') || die();

require_once(__DIR__ . '/classes/api_client.php');
require_once(__DIR__ . '/renderer.php');

function block_groupmanager_get_default_api_url() {
    $url = get_config('block_groupmanager', 'apiurl');
    debugging($url);
    return $url;
}

// function block_groupmanager_get_test_urls() {
//     $url = get_config('block_groupmanager', 'apiurl');
//     return [
//         'Django Container (django-server:8082)' => $url,
//         'Django Container by Name (django-django-server:8082)' => $url,
//     ];
// }

// function block_groupmanager_get_batch_endpoints() {
//     $base = 'http://django-server:8082/';
//     return [
//         'api/test' => 'Test endpoint',
//         'api/debug' => 'Debug endpoint',
//         'api/health' => 'Health check',
//         'admin/' => 'Django admin',
//     ];
// }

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