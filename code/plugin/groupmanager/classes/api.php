<?php
namespace local_groupmanager;

defined('MOODLE_INTERNAL') || die();

class api {
    public static function send_students_to_django($students) {
        global $CFG;

        $curl = new \curl();
        $url = 'http://localhost:8000/api/create_groups/';

        $options = [
            'body' => json_encode(['students' => $students]),
            'header' => ['Content-Type: application/json'],
            'timeout' => 30
        ];

        $response = $curl->post($url, $options);
        return json_decode($response, true);
    }
}
