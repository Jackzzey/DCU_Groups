<?php
require '../../config.php';

if (!defined('DEBUG_DEVELOPER')) {
    define('DEBUG_DEVELOPER', 0);
}


$return = required_param('return', PARAM_URL);

$flutter_base_url = "http://revtrov-pc.tailcdc80.ts.net:52432/#/"; //"http://lenny.tailcd756f.ts.net:52432/#/";
$allowed = [
    'http://localhost:52432/callback',
    'http://localhost:52432/#/academia',
    'http://localhost:52432/#/user/setup/academic',
    $flutter_base_url . "academia",
    $flutter_base_url . "user/setup/academic",
];

if (!in_array($return, $allowed, true)) {
    debugging('Return URL: ' . $return, DEBUG_DEVELOPER);
    debugging('Allowed URLs: ' . print_r($allowed, true), DEBUG_DEVELOPER);
    throw new moodle_exception('invalidreturnurl', 'error');
}

require_login();

global $USER;

$courseid = optional_param('courseid', 0, PARAM_INT);

if ($courseid) {
    $courses = [get_course($courseid)];
} else {
    $courses = enrol_get_users_courses($USER->id, true);
}



class api_client {
    public static function build_payload($user, $courses) {
        $coursedata = [];    

        foreach ($courses as $course) {
            $context = context_course::instance($course->id);

            require_capability('moodle/course:view', $context);
            require_capability('moodle/course:viewparticipants', $context);


            $participants = self::participants_in_course($context);
            $coursedata[] = [
                'course'    => [self::course_data($course)],
                'students'  => $participants['students'],
                'teachers'  => $participants['teachers'],
            ];
        }

        return [
            'user'      => self::user_data($user),
            'courses'   => $coursedata,
            'ts'        => time(),
        ];
        
    }
    private static function is_teacher($roles) {
        foreach ($roles as $role) {
            if (in_array($role->shortname, ['editingteacher', 'teacher'], true)) {
                return true;
            }
        }
        return false;
    }
    private static function participants_in_course($context) {
        $users = get_enrolled_users($context);
        
        $students = [];
        $teachers = [];
        
        foreach ($users as $user) {
            $roles = get_user_roles($context, $user->id, false);
            if (self::is_teacher($roles)) {
                $teachers[] = self::user_data($user);
            } else {
                $students[] = self::user_data($user);
            }
        }
        return [
            'students' => $students,
            'teachers' => $teachers,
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
    
    public static function send_to_json($payload) {
        $secret = getenv('MOODLE_REDIRECT_SECRET') ?: 'add-from-env-in-compose-later';
        $payload['sig'] = hash_hmac(
            'sha256',
            json_encode($payload, JSON_UNESCAPED_SLASHES),
            $secret
        );
        

        header('Content-Type: application/json');
        echo json_encode($payload);
        exit;
    }
}

$payload = api_client::build_payload($USER, $courses);

api_client::send_to_json($payload);