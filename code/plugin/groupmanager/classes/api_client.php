<?php
namespace block_groupmanager;
defined('MOODLE_INTERNAL') || die();

// ryans original api tester just rename to block_groupmanager_api_client and change the code back in block_groupmanager to get this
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
            debugging("error no url for django");
            return;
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
}