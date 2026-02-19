<?php
namespace local_redirector;

defined('MOODLE_INTERNAL') || die();

class api_client
{
    public static function build_payload($user, $courses): array
    {
        $coursedata = [];

        foreach ($courses as $course) {
            $context = \context_course::instance($course->id);
            self::require_course_view_capabilities($context);

            $participants = self::participants_in_course($context);
            $coursedata[] = [
                'course' => [self::course_data($course)],
                'students' => $participants['students'],
                'teachers' => $participants['teachers'],
            ];
        }

        return [
            'user' => self::user_data($user),
            'courses' => $coursedata,
            'ts' => time(),
        ];
    }

    public static function get_course($courseid): array
    {
        global $USER;
        $course = get_course($courseid);
        $context = \context_course::instance($course->id);

        self::require_course_view_capabilities($context);

        return [
            'course' => [self::course_data($course)],
            'participants' => self::participants_in_course($context),
            'ts' => time(),
        ];
    }

    public static function get_courses($userid = 0): array
    {
        global $USER;

        if ($userid) {
            $user = \core_user::get_user($userid, '*', MUST_EXIST);
        } else {
            $user = $USER;
        }

        $courses = enrol_get_users_courses($user->id, true);
        return self::build_payload($user, $courses);
    }

    public static function get_user($userid = 0): array
    {
        global $USER;

        if ($userid) {
            $user = \core_user::get_user($userid, '*', MUST_EXIST);
        } else {
            $user = $USER;
        }

        return self::user_data($user);
    }

    private static function require_course_view_capabilities($context)
    {
        require_capability('moodle/course:view', $context);
        require_capability('moodle/course:viewparticipants', $context);
    }

    private static function participants_in_course($context): array
    {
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

        return ['students' => $students, 'teachers' => $teachers];
    }

    private static function is_teacher($roles): bool
    {
        foreach ($roles as $role) {
            if (in_array($role->shortname, ['editingteacher', 'teacher'], true)) {
                return true;
            }
        }
        return false;
    }

    private static function user_data($user): array
    {
        return [
            'id' => $user->id,
            'username' => $user->username,
            'email' => $user->email,
            'firstname' => $user->firstname,
            'lastname' => $user->lastname,
        ];
    }

    private static function course_data($course): array
    {
        return [
            'id' => $course->id,
            'fullname' => $course->fullname,
            'shortname' => $course->shortname,
        ];
    }

    public static function sign_payload(array &$payload)
    {
        $secret = getenv('MOODLE_REDIRECT_SECRET') ?: 'dev-secret';
        $payload['sig'] = hash_hmac(
            'sha256',
            json_encode($payload, JSON_UNESCAPED_SLASHES),
            $secret
        );
    }

    public static function send_to_json(array $payload, int $status = 200)
    {
        http_response_code($status);
        self::sign_payload($payload);
        header('Content-Type: application/json');
        echo json_encode($payload, JSON_UNESCAPED_SLASHES);
        exit();
    }
}
