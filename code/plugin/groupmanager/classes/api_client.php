<?php
namespace block_groupmanager;
defined('MOODLE_INTERNAL') || die();

// ryans original api tester (legacy i think)
class block_groupmanager_api_client_test {
    public function fetch($url) {
        $context = stream_context_create([
            'http' => [
                'method' => 'GET',
                'header' => "Accept: application/json\r\nUser-Agent: Moodle-Django-Connector/1.0\r\n",
                'timeout' => 10,
                'ignore_errors' => true,
            ],
            'ssl' => [
                'verify_peer' => false,
                'verify_peer_name' => false,
            ],
        ]);

        $response = @file_get_contents($url, false, $context);

        if ($response === false) {
            $last_error = error_get_last();
            return [
                'success' => false,
                'http_code' => null,
                'response' => null,
                'error' => $last_error['message'] ?? 'Unknown error',
            ];
        }

        $http_code = $this->extract_http_code($http_response_header ?? []);
        
        return [
            'success' => true,
            'http_code' => $http_code,
            'response' => $response,
            'error' => null,
        ];
    }
    
    public function fetch_multiple(array $urls) {
        $results = [];
        foreach ($urls as $url) {
            $results[$url] = $this->fetch($url);
        }
        return $results;
    }
    
    private function extract_http_code(array $headers) {
        if (empty($headers[0])) {
            return null;
        }
        
        preg_match('/HTTP\/[0-9\.]+\s+([0-9]+)/', $headers[0], $matches);
        return $matches[1] ?? null;
    }
    
    public function fetch_curl($url) {
        if (!function_exists('curl_init')) {
            return [
                'success' => false,
                'http_code' => null,
                'response' => null,
                'error' => 'cURL not available',
            ];
        }

        $ch = curl_init();
        curl_setopt_array($ch, [
            CURLOPT_URL => $url,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HEADER => false,
            CURLOPT_TIMEOUT => 10,
            CURLOPT_HTTPHEADER => ['Accept: application/json', 'User-Agent: Moodle-Django-Connector/1.0'],
            CURLOPT_SSL_VERIFYPEER => false,
            CURLOPT_SSL_VERIFYHOST => false,
        ]);

        $response = curl_exec($ch);
        $http_code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $error = curl_error($ch);
        curl_close($ch);

        if ($response === false) {
            return [
                'success' => false,
                'http_code' => $http_code,
                'response' => null,
                'error' => $error,
            ];
        }

        return [
            'success' => true,
            'http_code' => $http_code,
            'response' => $response,
            'error' => null,
        ];
    }
}

use context_course;
class api_client {
    public static function build_payload($user, $course = null) {
        
        if (!$course || $course->id == SITEID) {
            return ["not a course page"];
        }
        $students = self::students_in_course($course->id)['students'];
        $teachers = self::students_in_course($course->id)['teachers'];
        $data = [
            'user'      => self::user_data($user),
            'course'    => [self::course_data($course)],
            'students'  => $students,
            'teachers'  => $teachers,
        ];

        return $data;
    }

    private static function is_teacher($roles) {
        foreach ($roles as $role) {
            if (in_array($role->shortname, ['editingteacher', 'teacher'])) {
                return true;
            }
        }
        return false;
    }

    private static function students_in_course($id) {
        $context = context_course::instance($id);
        require_capability('moodle/course:viewparticipants', $context);
        $users = get_enrolled_users($context);
        $students = [];
        $teachers = [];
        foreach ($users as $user) {
            $roles = get_user_roles($context, $user->id, false);
            if (self::is_teacher($roles)) {
                $teachers[] = $user;
            } else {
                $students[] = $user;
            }
        }

        

        $student_array = array_map([self::class, 'user_data'], $students);
        $teacher_array = array_map([self::class, 'user_data'], $teachers);

        return [
            'students' => $student_array,
            'teachers' => $teacher_array,
        ];

    }

    private static function user_data($u) {
        return [
            'id'        => $u->id,
            'username'  => $u->username,
            'email'     => $u->email,
            'firstname' => $u->firstname,
            'lastname'  => $u->lastname,
        ];
    }
    
    private static function course_data($c) {
        return [
            'id'        => $c->id,
            'fullname'  => $c->fullname,
            'shortname' => $c->shortname,
        ];
    }

    public static function send_to_django($payload) {
        global $CFG;

        $url = block_groupmanager_get_default_api_url();
        if (!$url) {
            return; // Sync URL not set 
        }

        $curl = new \curl([
            'timeout' => 10,
        ]);

        $curl->setHeader([
            'Content-Type: application/json',
            'Authorization: Bearer ' . get_config('block_groupmanager', 'api_token'),
        ]);
        $curl->post($url, json_encode($payload));
    }
    // js doc
    /**
     * Create or patch grouping settings on the Django server for a given
     * course + assignment.  Calls the internal Moodle API endpoint which is
     * protected by network-level trust (MOODLE_INTERNAL_ONLY=True in Django).
     *
     * @param int   $course_id      Moodle course ID.
     * @param int   $assignment_id  Moodle assignment (module) ID.
     * @param array $settings       Associative array of GroupingSettings fields.
     * @param int|null $grouping_id Existing grouping ID to patch (null = auto-create).
     * @return array Decoded JSON response from Django.
     * @throws Exception When the server URL is not configured or the request fails.
     */
    public static function save_grouping_settings(
        int $course_id,
        int $assignment_id,
        array $settings,
        ?int $grouping_id = null
    ): array {
        $server_url = get_config('block_groupmanager', 'server_url');
        if (!$server_url) {
            throw new \Exception(get_string('error_no_server_url', 'block_groupmanager'));
        }

        $url = rtrim($server_url, '/') . '/api/block/groupings/settings/';

        $body = [
            'course_id'     => $course_id,
            'assignment_id' => $assignment_id,
            'settings'      => $settings,
        ];
        if ($grouping_id !== null) {
            $body['grouping_id'] = $grouping_id;
        }

        $json_body = json_encode($body);
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => $json_body,
            CURLOPT_HTTPHEADER     => [
                'Content-Type: application/json',
                'Content-Length: ' . strlen($json_body),
                'Authorization: Bearer ' . get_config('block_groupmanager', 'api_token'),
            ],
            CURLOPT_TIMEOUT        => 15,
            CURLOPT_SSL_VERIFYPEER => false,
            CURLOPT_SSL_VERIFYHOST => false,
        ]);

        $raw        = curl_exec($ch);
        $http_code  = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $curl_error = curl_error($ch);
        curl_close($ch);

        if ($raw === false) {
            throw new \Exception('Could not reach the server: ' . $curl_error);
        }

        $data = json_decode($raw, true);
        if ($data === null) {
            throw new \Exception(
                'Invalid JSON response from server (HTTP ' . $http_code . '): ' . substr($raw, 0, 200)
            );
        }

        if ($http_code >= 400) {
            $error = isset($data['error']) ? $data['error'] : 'Server error (HTTP ' . $http_code . ')';
            throw new \Exception($error);
        }

        return $data;
    }
}